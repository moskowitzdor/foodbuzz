import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app.dart';
import '../models.dart';
import 'components.dart';

class RestaurantDashboard extends ConsumerStatefulWidget {
  const RestaurantDashboard({required this.restaurant, super.key});

  final Restaurant restaurant;

  @override
  ConsumerState<RestaurantDashboard> createState() =>
      _RestaurantDashboardState();
}

class _RestaurantDashboardState extends ConsumerState<RestaurantDashboard> {
  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;
    final boostsAsync = ref.watch(restaurantBoostsProvider(restaurant.id));
    final boosts = boostsAsync.valueOrNull ?? const <Boost>[];
    final activeBoostCount = boosts
        .where((boost) =>
            boost.status != BoostStatus.completed &&
            boost.status != BoostStatus.cancelled)
        .length;

    return AppScaffold(
      title: restaurant.name,
      actions: [
        IconButton(
          tooltip: 'Create boost',
          onPressed: () => context.go('/restaurant/boosts/new'),
          icon: const Icon(Icons.add_circle_outline),
        ),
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
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Growth overview',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Track traffic signals, launch boost drafts, and manage campaign progress for ${restaurant.name}.',
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => context.go('/restaurant/boosts/new'),
                  icon: const Icon(Icons.rocket_launch),
                  label: const Text('Create boost'),
                ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            const SizedBox(
              width: 340,
              child: MetricCard(
                label: 'Traffic signal',
                value: 'Connect Square',
                icon: Icons.trending_down,
                detail: 'Traffic insights will appear after POS sync.',
              ),
            ),
            SizedBox(
              width: 340,
              child: MetricCard(
                label: 'Square POS',
                value:
                    restaurant.squareConnected ? 'Connected' : 'Not connected',
                icon: Icons.point_of_sale,
                detail: 'Aggregated hourly orders only',
              ),
            ),
            SizedBox(
              width: 340,
              child: MetricCard(
                label: 'Active boosts',
                value: '$activeBoostCount',
                icon: Icons.campaign,
                detail: 'Draft, preparing, sent, and live boosts.',
              ),
            ),
          ],
        ),
        SectionHeader(
          'Boosts',
          trailing: TextButton.icon(
            onPressed: () => context.go('/restaurant/boosts'),
            icon: const Icon(Icons.list_alt),
            label: const Text('View all'),
          ),
        ),
        boostsAsync.when(
          data: (items) {
            final recent = items.take(3).toList();
            if (recent.isEmpty) {
              return _EmptyStateCard(
                icon: Icons.campaign,
                title: 'No boosts yet',
                message:
                    'Create your first boost draft to start building campaign history.',
                action: FilledButton.icon(
                  onPressed: () => context.go('/restaurant/boosts/new'),
                  icon: const Icon(Icons.add),
                  label: const Text('Create boost'),
                ),
              );
            }
            return Column(
              children: recent
                  .map((boost) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _BoostListItem(boost: boost),
                      ))
                  .toList(),
            );
          },
          loading: () => const _LoadingCard(),
          error: (error, _) => _EmptyStateCard(
            icon: Icons.error_outline,
            title: 'Could not load boosts',
            message: error.toString(),
          ),
        ),
        const SectionHeader('Recommended Creators'),
        const _EmptyStateCard(
          icon: Icons.person_search,
          title: 'No matched creators yet',
          message:
              'Creator recommendations will appear after creator profiles and boost persistence are connected.',
        ),
      ],
    );
  }
}

class _BoostListItem extends StatelessWidget {
  const _BoostListItem({required this.boost});

  final Boost boost;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.campaign),
        title: Text(boost.objective),
        subtitle: Text(
          '${currencyFormat.format(boost.budgetCents / 100)} budget | ${boost.estimatedReach} estimated reach',
        ),
        trailing: StatusChip(boostStatusLabel(boost.status)),
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(message),
                    ],
                  ),
                ),
              ],
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
