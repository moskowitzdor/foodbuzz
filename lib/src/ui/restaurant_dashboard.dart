import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  final _objectiveController =
      TextEditingController(text: 'Weekday lunch awareness');
  double _budget = 450;

  @override
  void dispose() {
    _objectiveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;

    return AppScaffold(
      title: restaurant.name,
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
            const SizedBox(
              width: 340,
              child: MetricCard(
                label: 'Active boosts',
                value: '0',
                icon: Icons.campaign,
                detail: 'Boost creation will save campaigns to Supabase next.',
              ),
            ),
          ],
        ),
        const SectionHeader('Create Boost'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _objectiveController,
                  decoration: const InputDecoration(
                    labelText: 'Campaign objective',
                    prefixIcon: Icon(Icons.flag),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Budget: ${currencyFormat.format(_budget)}'),
                Slider(
                  min: 150,
                  max: 1200,
                  divisions: 21,
                  value: _budget,
                  label: currencyFormat.format(_budget),
                  onChanged: (value) => setState(() => _budget = value),
                ),
                FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.rocket_launch),
                  label: const Text('Boost persistence coming next'),
                ),
              ],
            ),
          ),
        ),
        const SectionHeader('Recommended Creators'),
        const _EmptyStateCard(
          icon: Icons.person_search,
          title: 'No matched creators yet',
          message:
              'Creator recommendations will appear after creator profiles and boost persistence are connected.',
        ),
        const SectionHeader('Boosts'),
        const _EmptyStateCard(
          icon: Icons.campaign,
          title: 'No boosts yet',
          message:
              'The next build step is saving boost drafts to Supabase for this restaurant.',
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
