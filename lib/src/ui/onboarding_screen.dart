import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../models.dart';
import 'components.dart';
import 'creator_dashboard.dart';
import 'restaurant_dashboard.dart';

class RestaurantEntry extends ConsumerWidget {
  const RestaurantEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final service = ref.watch(profileServiceProvider);
    final profile = ref.watch(restaurantProfileProvider);

    if (session == null) {
      return const _LoadingScaffold(title: 'Loading restaurant');
    }
    if (!service.isConfigured) {
      return const _ConfigurationScaffold();
    }

    return profile.when(
      data: (restaurant) {
        if (restaurant == null) {
          return RestaurantOnboardingScreen(session: session);
        }
        return RestaurantDashboard(restaurant: restaurant);
      },
      loading: () => const _LoadingScaffold(title: 'Loading restaurant'),
      error: (error, _) => _ErrorScaffold(
        title: 'Restaurant setup',
        error: error,
        onRetry: () => ref.invalidate(restaurantProfileProvider),
      ),
    );
  }
}

class CreatorEntry extends ConsumerWidget {
  const CreatorEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final service = ref.watch(profileServiceProvider);
    final profile = ref.watch(creatorProfileProvider);

    if (session == null) {
      return const _LoadingScaffold(title: 'Loading creator profile');
    }
    if (!service.isConfigured) {
      return const _ConfigurationScaffold();
    }

    return profile.when(
      data: (creator) {
        if (creator == null) {
          return CreatorOnboardingScreen(session: session);
        }
        return CreatorDashboard(creator: creator);
      },
      loading: () => const _LoadingScaffold(title: 'Loading creator profile'),
      error: (error, _) => _ErrorScaffold(
        title: 'Creator setup',
        error: error,
        onRetry: () => ref.invalidate(creatorProfileProvider),
      ),
    );
  }
}

class RestaurantOnboardingScreen extends ConsumerStatefulWidget {
  const RestaurantOnboardingScreen({required this.session, super.key});

  final AppSession session;

  @override
  ConsumerState<RestaurantOnboardingScreen> createState() =>
      _RestaurantOnboardingScreenState();
}

class _RestaurantOnboardingScreenState
    extends ConsumerState<RestaurantOnboardingScreen> {
  final _nameController = TextEditingController();
  final _cuisineController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _socialController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _cuisineController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _socialController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Restaurant Onboarding',
      actions: [_SignOutButton(ref: ref)],
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Restaurant name',
                    prefixIcon: Icon(Icons.storefront),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _cuisineController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Cuisine type',
                    prefixIcon: Icon(Icons.restaurant_menu),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    prefixIcon: Icon(Icons.place),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _socialController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Primary social link',
                    prefixIcon: Icon(Icons.link),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: const Text('Save restaurant profile'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty ||
        _cuisineController.text.trim().isEmpty) {
      setState(() => _error = 'Restaurant name and cuisine are required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref.read(profileServiceProvider).createRestaurant(
            ownerId: widget.session.userId,
            input: RestaurantOnboardingInput(
              name: _nameController.text,
              cuisine: _cuisineController.text,
              description: _descriptionController.text,
              address: _addressController.text,
              socialLink: _socialController.text,
            ),
          );
      ref.invalidate(restaurantProfileProvider);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

class CreatorOnboardingScreen extends ConsumerStatefulWidget {
  const CreatorOnboardingScreen({required this.session, super.key});

  final AppSession session;

  @override
  ConsumerState<CreatorOnboardingScreen> createState() =>
      _CreatorOnboardingScreenState();
}

class _CreatorOnboardingScreenState
    extends ConsumerState<CreatorOnboardingScreen> {
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  final _locationController = TextEditingController();
  final _interestsController = TextEditingController();
  final _nichesController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _interestsController.dispose();
    _nichesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Creator Onboarding',
      actions: [_SignOutButton(ref: ref)],
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Display name',
                    prefixIcon: Icon(Icons.badge),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bioController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _locationController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Location',
                    prefixIcon: Icon(Icons.place),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _interestsController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Food interests',
                    hintText: 'brunch, coffee, tacos',
                    prefixIcon: Icon(Icons.local_dining),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nichesController,
                  decoration: const InputDecoration(
                    labelText: 'Content niches',
                    hintText: 'reels, reviews, family dining',
                    prefixIcon: Icon(Icons.interests),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: const Text('Save creator profile'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Display name is required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref.read(profileServiceProvider).createCreator(
            userId: widget.session.userId,
            input: CreatorOnboardingInput(
              displayName: _nameController.text,
              bio: _bioController.text,
              locationLabel: _locationController.text,
              foodInterests: _csv(_interestsController.text),
              contentNiches: _csv(_nichesController.text),
            ),
          );
      ref.invalidate(creatorProfileProvider);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  List<String> _csv(String value) {
    return value
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: title,
      children: const [
        Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        ),
      ],
    );
  }
}

class _ErrorScaffold extends StatelessWidget {
  const _ErrorScaffold({
    required this.title,
    required this.error,
    required this.onRetry,
  });

  final String title;
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: title,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(error.toString()),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfigurationScaffold extends StatelessWidget {
  const _ConfigurationScaffold();

  @override
  Widget build(BuildContext context) {
    return const AppScaffold(
      title: 'Supabase Required',
      children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Run the app with scripts/run_with_env.sh so SUPABASE_URL and SUPABASE_ANON_KEY are passed into Flutter.',
            ),
          ),
        ),
      ],
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Sign out',
      onPressed: () async {
        await ref.read(authServiceProvider).signOut();
        ref.read(sessionProvider.notifier).state = null;
      },
      icon: const Icon(Icons.logout),
    );
  }
}
