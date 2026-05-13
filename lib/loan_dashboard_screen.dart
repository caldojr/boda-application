import 'package:boda/ai_assistant_screen.dart';
import 'package:boda/loan_applications_screen.dart';
import 'package:boda/loan_dashboard_overview_screen.dart';
import 'package:boda/loan_officers_screen.dart';
import 'package:boda/services/loan_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoanDashboardScreen extends StatelessWidget {
  const LoanDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loanService = LoanService();
    final screenWidth = MediaQuery.of(context).size.width;
    final columns = screenWidth >= 1200 ? 3 : 2;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F9FF),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Loan Dashboard',
          style: TextStyle(
            color: Color(0xFF2F80ED),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: FutureBuilder<LoanAccessContext>(
          future: loanService.loadCurrentContext(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: _StateCard(
                      title: 'Loan access unavailable',
                      message: '${snapshot.error}',
                      icon: Icons.lock_outline,
                    ),
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: const _StateCard(
                      title: 'Loading loan workspace',
                      message: 'Preparing the dashboard arrangement for the loan team.',
                      icon: Icons.hourglass_top_rounded,
                    ),
                  ),
                ),
              );
            }

            final access = snapshot.data!;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: screenWidth >= 1400 ? 1200 : 980,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x142F80ED),
                          blurRadius: 28,
                          offset: Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(
                            access.providerName,
                            style: const TextStyle(
                              color: Color(0xFF2F80ED),
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        GridView.count(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 1.4,
                          children: [
                            _DashboardTile(
                              icon: Icons.dashboard_outlined,
                              label: 'Dashboard',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (context) =>
                                        const LoanDashboardOverviewScreen(),
                                  ),
                                );
                              },
                            ),
                            _DashboardTile(
                              icon: Icons.assignment_outlined,
                              label: 'Applications',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (context) =>
                                        const LoanApplicationsScreen(),
                                  ),
                                );
                              },
                            ),
                            _DashboardTile(
                              icon: Icons.badge_outlined,
                              label: 'Loan Officers',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (context) =>
                                        const LoanOfficersScreen(),
                                  ),
                                );
                              },
                            ),
                            _DashboardTile(
                              icon: Icons.auto_awesome_rounded,
                              label: 'AI Copilot',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (context) =>
                                        const AiAssistantScreen(),
                                  ),
                                );
                              },
                            ),
                            _DashboardTile(
                              icon: Icons.logout_outlined,
                              label: 'Log Out',
                              onTap: () async {
                                await FirebaseAuth.instance.signOut();
                                if (!context.mounted) {
                                  return;
                                }
                                Navigator.of(context).popUntil((route) => route.isFirst);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEEF6FF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCEBFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x4014B8A6)),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF2F80ED),
                  size: 28,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF14B8A6),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF1F2937),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: const Color(0xFF4DA8DA)),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF24516A),
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF5C8EAD),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
