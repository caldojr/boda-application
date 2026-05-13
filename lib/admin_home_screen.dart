import 'package:boda/ai_assistant_screen.dart';
import 'package:boda/admin_dashboard_screen.dart';
import 'package:boda/admin_payments_screen.dart';
import 'package:boda/admin_users_screen.dart';
import 'package:boda/admin_system_logs_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({
    super.key,
    required this.adminName,
    required this.adminEmail,
    required this.adminRole,
  });

  final String adminName;
  final String adminEmail;
  final String adminRole;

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
          adminName,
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
                    color: Color(0x1F5DADE2),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      '$adminName Admin',
                      style: const TextStyle(
                        color: Color(0xFF2F80ED),
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      'Manage the full platform from one place. Signed in as $adminEmail with role ${_roleLabel(adminRole)}.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF5C8EAD),
                        fontSize: 15,
                        height: 1.5,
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
                      _AdminTile(
                        icon: Icons.dashboard_outlined,
                        label: 'Dashboard',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => const AdminDashboardScreen(),
                            ),
                          );
                        },
                      ),
                      _AdminTile(
                        icon: Icons.group_outlined,
                        label: 'Users',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => const AdminUsersScreen(),
                            ),
                          );
                        },
                      ),
                      _AdminTile(
                        icon: Icons.payments_outlined,
                        label: 'Payments',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => const AdminPaymentsScreen(),
                            ),
                          );
                        },
                      ),
                      _AdminTile(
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
                      _AdminTile(
                        icon: Icons.history_toggle_off_outlined,
                        label: 'System Logs',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => const AdminSystemLogsScreen(),
                            ),
                          );
                        },
                      ),
                      _AdminTile(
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

class _AdminTile extends StatelessWidget {
  const _AdminTile({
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

String _roleLabel(String role) {
  switch (role) {
    case 'super_admin':
      return 'Super Admin';
    case 'finance_admin':
      return 'Finance Admin';
    case 'support_admin':
      return 'Support Admin';
    default:
      return role.isEmpty ? 'Admin' : role;
  }
}
