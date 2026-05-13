import 'package:boda/ai_assistant_screen.dart';
import 'package:boda/create_business_account_screen.dart';
import 'package:boda/dashboard_screen.dart';
import 'package:flutter/material.dart';

import 'services/business_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.businessName,
    required this.registeredIdentifier,
  });

  final String businessName;
  final String registeredIdentifier;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final BusinessService _businessService = BusinessService();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF6FF),
        elevation: 0,
        centerTitle: true,
        title: Text(
          widget.businessName,
          style: const TextStyle(
            color: Color(0xFF4DA8DA),
            fontWeight: FontWeight.w700,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: screenWidth >= 1400 ? 1240 : 1100,
            ),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF7CC8F3),
                    Color(0xFF4DA8DA),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x335DADE2),
                    blurRadius: 28,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 700;

                  final imageCard = SizedBox(
                    width: stacked ? double.infinity : null,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        'lib/assets/boda pic.jpg',
                        height: stacked ? 220 : 420,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  );

                  final contentCard = SizedBox(
                    width: stacked ? double.infinity : null,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Welcome, ${widget.registeredIdentifier}',
                            style: const TextStyle(
                              color: Color(0xFF4DA8DA),
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                            softWrap: true,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Choose an existing business account to continue to its dashboard, or create a new one.',
                            style: TextStyle(
                              color: Color(0xFF6EBBE5),
                              fontSize: 16,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              FilledButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (context) =>
                                          const CreateBusinessAccountScreen(),
                                    ),
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF4DA8DA),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                icon: const Icon(Icons.add),
                                label: const Text('Create Business Account'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (context) =>
                                          const AiAssistantScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.auto_awesome_rounded),
                                label: const Text('Open AI Copilot'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Available Accounts',
                            style: TextStyle(
                              color: Color(0xFF4DA8DA),
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          StreamBuilder<List<BusinessAccountRecord>>(
                            stream: _businessService.businessAccountStream(),
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return Text(
                                  'Could not load business accounts: ${snapshot.error}',
                                  style: const TextStyle(
                                    color: Color(0xFF6EBBE5),
                                    fontSize: 15,
                                  ),
                                );
                              }

                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 20),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }

                              final accounts =
                                  snapshot.data ?? const <BusinessAccountRecord>[];

                              if (accounts.isEmpty) {
                                return const Text(
                                  'No business accounts yet. Create your first account to get started.',
                                  style: TextStyle(
                                    color: Color(0xFF6EBBE5),
                                    fontSize: 15,
                                  ),
                                );
                              }

                              return Column(
                                children: accounts
                                    .map(
                                      (account) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 12),
                                        child: _BusinessAccountCard(
                                          account: account,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );

                  if (stacked) {
                    return Column(
                      children: [
                        imageCard,
                        const SizedBox(height: 16),
                        contentCard,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: imageCard,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 6,
                        child: contentCard,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BusinessAccountCard extends StatelessWidget {
  const _BusinessAccountCard({
    required this.account,
  });

  final BusinessAccountRecord account;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            account.businessName,
            style: const TextStyle(
              color: Color(0xFF4DA8DA),
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
            softWrap: true,
          ),
          const SizedBox(height: 8),
          Text(
            'Location: ${account.location}',
            style: const TextStyle(color: Color(0xFF6EBBE5)),
          ),
          Text(
            'Phone: ${account.businessPhone}',
            style: const TextStyle(color: Color(0xFF6EBBE5)),
          ),
          Text(
            'Registration date: ${account.registrationDate}',
            style: const TextStyle(color: Color(0xFF6EBBE5)),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => DashboardScreen(
                      businessAccount: account,
                    ),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF4DA8DA),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open Dashboard'),
            ),
          ),
        ],
      ),
    );
  }
}
