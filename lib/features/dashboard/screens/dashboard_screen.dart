import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_providers.dart';
import '../../members/screens/members_list_screen.dart';
import '../../membership_plans/screens/plans_list_screen.dart';
import '../providers/dashboard_providers.dart';
import '../../reminders/screens/reminders_screen.dart';
import '../../renewal/screens/renewal_list_screen.dart';
import '../../expenses/screens/expenses_list_screen.dart';
import '../../reports/screens/reports_hub_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final adminProfileAsync = ref.watch(adminProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: adminProfileAsync.when(
          data: (profile) => Text(profile?['gymName'] ?? 'Gym Manager'),
          loading: () => const Text('Gym Manager'),
          error: (_, __) => const Text('Gym Manager'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to logout?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Logout'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await ref.read(authServiceProvider).signOut();
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Overview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            statsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(child: Text('Error loading stats: $error')),
              ),
              data: (stats) => GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.3,
                children: [
                  _StatCard(
                    label: 'Total Members',
                    value: stats.totalMembers.toString(),
                    icon: Icons.groups_outlined,
                    color: Colors.deepPurple,
                  ),
                  _StatCard(
                    label: 'Active Members',
                    value: stats.activeMembers.toString(),
                    icon: Icons.check_circle_outline,
                    color: Colors.green,
                  ),
                  _StatCard(
                    label: 'Expired Members',
                    value: stats.expiredMembers.toString(),
                    icon: Icons.cancel_outlined,
                    color: Colors.red,
                  ),
                  _StatCard(
                    label: 'Expiring Soon',
                    value: stats.expiringSoon.toString(),
                    icon: Icons.warning_amber_outlined,
                    color: Colors.orange,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Quick Access',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            _QuickAccessTile(
              icon: Icons.people_outline,
              label: 'Members',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const MembersListScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            _QuickAccessTile(
              icon: Icons.card_membership_outlined,
              label: 'Membership Plans',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const PlansListScreen()),
                );
              },
            ),
          
           const SizedBox(height: 10),
            _QuickAccessTile(
              icon: Icons.notifications_active_outlined,
              label: 'Reminders',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const RemindersScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            _QuickAccessTile(
              icon: Icons.autorenew,
              label: 'Renewal',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const RenewalListScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            _QuickAccessTile(
              icon: Icons.money_off_outlined,
              label: 'Expenses',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const ExpensesListScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            _QuickAccessTile(
              icon: Icons.bar_chart_outlined,
              label: 'Reports',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const ReportsHubScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAccessTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAccessTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}