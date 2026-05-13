import 'package:boda/ai_assistant_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:boda/owner_dashboard_overview_screen.dart';
import 'package:boda/payments_screen.dart';
import 'package:boda/report_screen.dart';
import 'package:boda/users_screen.dart';

import 'services/business_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.businessAccount,
  });

  final BusinessAccountRecord businessAccount;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final columns = screenWidth >= 1200 ? 3 : 2;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F9FF),
        elevation: 0,
        centerTitle: true,
        title: Text(
          businessAccount.businessName,
          style: const TextStyle(
            color: Color(0xFF2F80ED),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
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
                      businessAccount.businessName,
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
                              builder: (context) => OwnerDashboardOverviewScreen(
                                businessAccount: businessAccount,
                              ),
                            ),
                          );
                        },
                      ),
                      _DashboardTile(
                        icon: Icons.group_outlined,
                        label: 'Users',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => const UsersScreen(),
                            ),
                          );
                        },
                      ),
                      _DashboardTile(
                        icon: Icons.payments_outlined,
                        label: 'Payments',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => const PaymentsScreen(),
                            ),
                          );
                        },
                      ),
                      _DashboardTile(
                        icon: Icons.assessment_outlined,
                        label: 'Report',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => ReportScreen(
                                businessAccount: businessAccount,
                              ),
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
                              builder: (context) => const AiAssistantScreen(),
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
