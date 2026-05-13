const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {defineSecret} = require("firebase-functions/params");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();
const geminiApiKey = defineSecret("GEMINI_API_KEY");

exports.aiCopilotChat = onCall(
  {
    region: "us-central1",
    timeoutSeconds: 60,
    memory: "512MiB",
    secrets: [geminiApiKey],
  },
  async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "You must be signed in.");
    }

    const history = Array.isArray(request.data?.history) ? request.data.history : [];
    const uid = request.auth.uid;
    const workspace = await loadWorkspaceContext(uid);

    const prompt = buildPrompt({
      workspace,
      history,
    });

    const response = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent",
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": geminiApiKey.value(),
        },
        body: JSON.stringify({
          contents: [
            {
              parts: [{text: prompt}],
            },
          ],
          generationConfig: {
            temperature: 0.4,
            topP: 0.9,
            maxOutputTokens: 900,
          },
        }),
      },
    );

    if (!response.ok) {
      const errorText = await response.text();
      throw new HttpsError(
        "internal",
        `Gemini request failed (${response.status}): ${errorText}`,
      );
    }

    const data = await response.json();
    const text =
      data?.candidates?.[0]?.content?.parts
        ?.map((part) => part.text || "")
        .join("\n")
        .trim() || "";

    if (!text) {
      throw new HttpsError("internal", "Gemini returned an empty answer.");
    }

    await db.collection("aiDecisionLogs").add({
      uid,
      accountType: workspace.accountType,
      promptCount: history.length,
      createdAt: FieldValue.serverTimestamp(),
    });

    return {text};
  },
);

function buildPrompt({workspace, history}) {
  const transcript = history
    .slice(-12)
    .map((message) => {
      const speaker = message.role === "model" ? "Assistant" : "User";
      return `${speaker}: ${String(message.text || "").trim()}`;
    })
    .join("\n\n");

  return `You are Boda AI Copilot inside a motorcycle finance and repayment management system.

Your job:
- Help users make better business and loan decisions
- Use only the provided system context
- Be practical, short, and action-oriented
- Never claim a decision is final; present it as a recommendation
- When money, risk, or approvals are involved, always include:
  1. Recommendation
  2. Why
  3. Risks
  4. Next action

Current user role: ${workspace.accountType}
Current user name: ${workspace.displayName}

Live workspace summary:
${workspace.summary}

Structured workspace data:
${JSON.stringify(workspace.data, null, 2)}

Conversation:
${transcript}`;
}

async function loadWorkspaceContext(uid) {
  const userSnapshot = await db.collection("users").doc(uid).get();
  const userData = userSnapshot.data() || {};
  const accountType = String(userData.accountType || "owner").trim().toLowerCase();
  const displayName = String(
    userData.displayName ||
      userData.businessName ||
      userData.name ||
      "User",
  ).trim();

  switch (accountType) {
    case "admin":
      return loadAdminContext(displayName);
    case "loan_provider":
    case "loan_officer":
      return loadLoanContext(uid, displayName, userData);
    case "rider":
      return loadRiderContext(uid, displayName, userData);
    default:
      return loadOwnerContext(uid, displayName);
  }
}

async function loadAdminContext(displayName) {
  const [usersSnapshot, repaymentsSnapshot, loanApplicationsSnapshot] =
    await Promise.all([
      db.collection("users").get(),
      db.collection("repayments").get(),
      db.collection("loanApplications").get(),
    ]);

  const users = usersSnapshot.docs.map((doc) => doc.data());
  const repayments = repaymentsSnapshot.docs.map((doc) => doc.data());
  const applications = loanApplicationsSnapshot.docs.map((doc) => doc.data());

  return {
    accountType: "admin",
    displayName,
    summary:
      "Platform-wide view with users, repayments, and loan applications for risk scanning and operational decisions.",
    data: {
      totalUsers: users.length,
      owners: users.filter((row) => row.accountType === "owner").length,
      riders: users.filter((row) => row.accountType === "rider").length,
      loanProviders: users.filter((row) => row.accountType === "loan_provider").length,
      pendingRepayments: repayments.filter((row) => row.status === "pending").length,
      confirmedRepayments: repayments.filter((row) => row.status === "confirmed").length,
      loanApplications: applications.length,
      pendingLoanApplications:
        applications.filter((row) => normalizeStatus(row.status) === "processing").length,
      confirmedRepaymentValue: sumAmount(repayments, "amountPaid"),
    },
  };
}

async function loadOwnerContext(uid, displayName) {
  const [ridersSnapshot, repaymentsSnapshot] = await Promise.all([
    db.collection("users").doc(uid).collection("riders").get(),
    db.collection("repayments").where("ownerId", "==", uid).get(),
  ]);

  const riders = ridersSnapshot.docs.map((doc) => doc.data());
  const repayments = repaymentsSnapshot.docs.map((doc) => doc.data());

  return {
    accountType: "owner",
    displayName,
    summary:
      "Owner view of riders, repayments, balances, and payment pressure for business decisions.",
    data: {
      totalRiders: riders.length,
      activeRiders: riders.filter((row) => (row.accountStatus || "active") === "active").length,
      disabledRiders: riders.filter((row) => row.accountStatus === "disabled").length,
      pendingRepayments: repayments.filter((row) => row.status === "pending").length,
      confirmedRepaymentValue: sumWhereAmount(repayments, "amountPaid", "status", "confirmed"),
      totalLoanValue: sumAmount(riders, "totalLoan"),
      averageConsistencyScore: averageAmount(riders, ["consistencyScore", "lifetimeConsistencyScore"]),
    },
  };
}

async function loadLoanContext(uid, displayName, userData) {
  const viewerRole = String(userData.accountType || "loan_provider").trim().toLowerCase();
  const providerId = viewerRole === "loan_officer" ? String(userData.providerId || "").trim() : uid;
  if (!providerId) {
    throw new HttpsError("failed-precondition", "Loan officer is not linked to a provider.");
  }

  const providerSnapshot = await db.collection("users").doc(providerId).get();
  const providerData = providerSnapshot.data() || {};
  const providerName = String(
    userData.providerName || providerData.displayName || providerData.businessName || "Loan Provider",
  ).trim();

  const [applicationsSnapshot, officersSnapshot] = await Promise.all([
    db.collection("loanApplications").where("providerId", "==", providerId).get(),
    db.collection("users")
      .where("accountType", "==", "loan_officer")
      .where("providerId", "==", providerId)
      .get(),
  ]);

  const applications = applicationsSnapshot.docs.map((doc) => doc.data());
  const officers = officersSnapshot.docs.map((doc) => doc.data());

  return {
    accountType: viewerRole,
    displayName,
    summary:
      "Loan operations view covering applications, officers, recovery, and disbursed balances.",
    data: {
      providerName,
      viewerRole,
      applications: applications.length,
      processingApplications:
        applications.filter((row) => normalizeStatus(row.status) === "processing").length,
      approvedApplications:
        applications.filter((row) => normalizeStatus(row.status) === "approved").length,
      rejectedApplications:
        applications.filter((row) => normalizeStatus(row.status) === "rejected").length,
      disbursedApplications:
        applications.filter((row) => normalizeStatus(row.status) === "disbursed").length,
      requestedValue: sumAmount(applications, "requestedAmount"),
      recoveredValue: sumAmount(applications, "totalLoanRepaid"),
      outstandingValue: sumAmount(applications, "remainingLoanBalance"),
      loanOfficers: officers.length,
    },
  };
}

async function loadRiderContext(uid, displayName, userData) {
  const [repaymentsSnapshot, loanApplicationsSnapshot, incomeSnapshot, expensesSnapshot] =
    await Promise.all([
      db.collection("repayments").where("riderUid", "==", uid).get(),
      db.collection("loanApplications").where("riderUid", "==", uid).get(),
      db.collection("users").doc(uid).collection("incomeRecords").get(),
      db.collection("users").doc(uid).collection("expenses").get(),
    ]);

  const repayments = repaymentsSnapshot.docs.map((doc) => doc.data());
  const applications = loanApplicationsSnapshot.docs.map((doc) => doc.data());
  const incomes = incomeSnapshot.docs.map((doc) => doc.data());
  const expenses = expensesSnapshot.docs.map((doc) => doc.data());

  return {
    accountType: "rider",
    displayName,
    summary:
      "Rider view with repayment, loan, income, and expense data for practical financial guidance.",
    data: {
      dailyRepayment: readAmount(userData.dailyRepayment) || 0,
      totalLoan: readAmount(userData.totalLoan) || 0,
      totalPaid: readAmount(userData.totalPaid) || 0,
      remainingLoanBalance: readAmount(userData.totalLoanBalance) || 0,
      consistencyScore:
        readAmount(userData.consistencyScore) ||
        readAmount(userData.lifetimeConsistencyScore) ||
        0,
      repaymentCount: repayments.length,
      confirmedRepaymentValue: sumWhereAmount(repayments, "amountPaid", "status", "confirmed"),
      pendingRepaymentValue: sumWhereAmount(repayments, "amountPaid", "status", "pending"),
      loanApplications: applications.length,
      incomeTotal: sumMultiAmount(incomes, ["amount", "incomeAmount"]),
      expenseTotal: sumMultiAmount(expenses, ["amount", "expenseAmount"]),
    },
  };
}

function normalizeStatus(value) {
  const raw = String(value || "").trim().toLowerCase();
  switch (raw) {
    case "pending":
      return "processing";
    case "confirmed":
      return "approved";
    default:
      return raw;
  }
}

function sumAmount(rows, key) {
  return rows.reduce((sum, row) => sum + (readAmount(row[key]) || 0), 0);
}

function sumMultiAmount(rows, keys) {
  return rows.reduce((sum, row) => {
    for (const key of keys) {
      const parsed = readAmount(row[key]);
      if (parsed !== null) {
        return sum + parsed;
      }
    }
    return sum;
  }, 0);
}

function sumWhereAmount(rows, key, filterKey, expectedValue) {
  return rows
    .filter((row) => String(row[filterKey] || "").trim().toLowerCase() === expectedValue)
    .reduce((sum, row) => sum + (readAmount(row[key]) || 0), 0);
}

function averageAmount(rows, keys) {
  const values = rows
    .map((row) => {
      for (const key of keys) {
        const parsed = readAmount(row[key]);
        if (parsed !== null) {
          return parsed;
        }
      }
      return null;
    })
    .filter((value) => value !== null);

  if (!values.length) {
    return 0;
  }
  return values.reduce((left, right) => left + right, 0) / values.length;
}

function readAmount(value) {
  if (value === null || value === undefined) {
    return null;
  }
  if (typeof value === "number") {
    return value;
  }
  if (typeof value === "string") {
    const cleaned = value.replace(/[^0-9.-]/g, "");
    if (!cleaned || cleaned === "-" || cleaned === ".") {
      return null;
    }
    const parsed = Number(cleaned);
    return Number.isFinite(parsed) ? parsed : null;
  }
  return null;
}
