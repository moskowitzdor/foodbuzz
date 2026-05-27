import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import 'components.dart';

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppScaffold(
      title: 'Admin Operations',
      actions: [
        IconButton(
          tooltip: 'Sign out',
          onPressed: () async {
            await ref.read(authServiceProvider).signOut();
            ref.read(sessionProvider.notifier).state = null;
          },
          icon: const Icon(Icons.logout),
        ),
      ],
      children: const [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 320,
              child: MetricCard(
                label: 'Pending creators',
                value: '0',
                icon: Icons.verified,
                detail: 'Supabase admin queries are next.',
              ),
            ),
            SizedBox(
              width: 320,
              child: MetricCard(
                label: 'Active boosts',
                value: '0',
                icon: Icons.campaign,
                detail: 'No live boost records yet.',
              ),
            ),
            SizedBox(
              width: 320,
              child: MetricCard(
                label: 'Unpaid payouts',
                value: '0',
                icon: Icons.payments,
                detail: 'Manual payout tracking will use Supabase records.',
              ),
            ),
          ],
        ),
        SectionHeader('Creator Operations'),
        _AdminEmptyState(
          icon: Icons.person_search,
          title: 'No creator review queue yet',
          message: 'Creator records will appear here from public.influencers.',
        ),
        SectionHeader('Boost Lifecycle'),
        _AdminEmptyState(
          icon: Icons.timeline,
          title: 'No boosts yet',
          message:
              'Boost lifecycle tools will activate once boosts are stored.',
        ),
        SectionHeader('Post Verification'),
        _AdminEmptyState(
          icon: Icons.fact_check,
          title: 'No submitted posts',
          message:
              'Creator post submissions will appear here for verification.',
        ),
        SectionHeader('Integration Sync Logs'),
        _AdminEmptyState(
          icon: Icons.sync,
          title: 'No sync logs yet',
          message:
              'Provider sync results will appear from integration_sync_logs.',
        ),
        _AdminEmptyState(
          icon: Icons.support_agent,
          title: 'No support tickets',
          message: 'Twilio support tickets will appear from support_tickets.',
        ),
      ],
    );
  }
}

class _AdminEmptyState extends StatelessWidget {
  const _AdminEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(message),
      ),
    );
  }
}
