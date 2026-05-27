import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../models.dart';
import 'components.dart';

class CreatorDashboard extends ConsumerStatefulWidget {
  const CreatorDashboard({required this.creator, super.key});

  final Creator creator;

  @override
  ConsumerState<CreatorDashboard> createState() => _CreatorDashboardState();
}

class _CreatorDashboardState extends ConsumerState<CreatorDashboard> {
  @override
  Widget build(BuildContext context) {
    final creator = widget.creator;

    return AppScaffold(
      title: 'Creator Feed',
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
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.verified_user)),
            title: Text(creator.name),
            subtitle: Text(
              '${creator.followers} followers | ${creator.foodInterests.join(', ')}',
            ),
            trailing:
                StatusChip(validationStatusLabel(creator.validationStatus)),
          ),
        ),
        const SectionHeader('Invites'),
        const _EmptyStateCard(
          icon: Icons.inbox,
          title: 'No invites yet',
          message:
              'Real boost invites will appear here after restaurant boosts are saved to Supabase.',
        ),
        const SectionHeader('Completed Collaborations'),
        const _EmptyStateCard(
          icon: Icons.done_all,
          title: 'No completed collaborations',
          message:
              'Verified post submissions and payout status will show up here.',
        ),
      ],
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(message),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
