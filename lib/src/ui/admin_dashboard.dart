import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../models.dart';
import 'components.dart';

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creatorsAsync = ref.watch(adminCreatorsProvider);
    final boostsAsync = ref.watch(adminBoostsProvider);
    final submittedInvitesAsync = ref.watch(adminSubmittedInvitesProvider);
    final creators = creatorsAsync.valueOrNull ?? const <Creator>[];
    final boosts = boostsAsync.valueOrNull ?? const <Boost>[];
    final submittedInvites =
        submittedInvitesAsync.valueOrNull ?? const <BoostInvite>[];
    final pendingCreators = creators
        .where(
            (creator) => creator.validationStatus == ValidationStatus.pending)
        .toList();
    final reviewedCreators = creators
        .where(
            (creator) => creator.validationStatus != ValidationStatus.pending)
        .toList();
    final pendingCount = creators
        .where(
            (creator) => creator.validationStatus == ValidationStatus.pending)
        .length;
    final activeBoostCount = boosts
        .where((boost) =>
            boost.status != BoostStatus.completed &&
            boost.status != BoostStatus.cancelled)
        .length;
    final unverifiedPostCount = submittedInvites
        .where((invite) => invite.status == InviteStatus.postSubmitted)
        .length;

    return AppScaffold(
      title: 'Admin Operations',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: () {
            ref.invalidate(adminCreatorsProvider);
            ref.invalidate(adminBoostsProvider);
            ref.invalidate(adminSubmittedInvitesProvider);
          },
          icon: const Icon(Icons.refresh),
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
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 320,
              child: MetricCard(
                label: 'Pending creators',
                value: '$pendingCount',
                icon: Icons.verified,
                detail: 'Creators waiting for admin review.',
              ),
            ),
            SizedBox(
              width: 320,
              child: MetricCard(
                label: 'Active boosts',
                value: '$activeBoostCount',
                icon: Icons.campaign,
                detail: 'Draft, preparing, invited, and live boosts.',
              ),
            ),
            SizedBox(
              width: 320,
              child: MetricCard(
                label: 'Posts to verify',
                value: '$unverifiedPostCount',
                icon: Icons.fact_check,
                detail: 'Submitted creator posts awaiting admin review.',
              ),
            ),
          ],
        ),
        const SectionHeader('Creator Review Queue'),
        creatorsAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return const _AdminEmptyState(
                icon: Icons.person_search,
                title: 'No creators yet',
                message:
                    'Creator onboarding records will appear here for review.',
              );
            }
            if (pendingCreators.isEmpty) {
              return const _AdminEmptyState(
                icon: Icons.task_alt,
                title: 'Review queue is clear',
                message: 'Approved and rejected creators are listed below.',
              );
            }
            return _CreatorList(creators: pendingCreators);
          },
          loading: () => const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (error, _) => _AdminEmptyState(
            icon: Icons.error_outline,
            title: 'Could not load creators',
            message: error.toString(),
          ),
        ),
        const SectionHeader('Reviewed Creators'),
        if (reviewedCreators.isEmpty)
          const _AdminEmptyState(
            icon: Icons.history,
            title: 'No reviewed creators yet',
            message: 'Approved and rejected creators will stay here.',
          )
        else
          _CreatorList(creators: reviewedCreators),
        SectionHeader(
          'Boost Lifecycle',
          trailing: IconButton(
            tooltip: 'Refresh boosts',
            onPressed: () => ref.invalidate(adminBoostsProvider),
            icon: const Icon(Icons.refresh),
          ),
        ),
        boostsAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return const _AdminEmptyState(
                icon: Icons.timeline,
                title: 'No boosts yet',
                message: 'Restaurant boost records will appear here.',
              );
            }
            return _BoostLifecycleList(boosts: items);
          },
          loading: () => const _AdminLoadingCard(),
          error: (error, _) => _AdminEmptyState(
            icon: Icons.error_outline,
            title: 'Could not load boosts',
            message: error.toString(),
          ),
        ),
        SectionHeader(
          'Post Verification',
          trailing: IconButton(
            tooltip: 'Refresh submitted posts',
            onPressed: () => ref.invalidate(adminSubmittedInvitesProvider),
            icon: const Icon(Icons.refresh),
          ),
        ),
        submittedInvitesAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return const _AdminEmptyState(
                icon: Icons.fact_check,
                title: 'No submitted posts',
                message:
                    'Creator post submissions will appear here for verification.',
              );
            }
            return _PostVerificationList(invites: items);
          },
          loading: () => const _AdminLoadingCard(),
          error: (error, _) => _AdminEmptyState(
            icon: Icons.error_outline,
            title: 'Could not load submitted posts',
            message: error.toString(),
          ),
        ),
      ],
    );
  }
}

class _CreatorList extends StatelessWidget {
  const _CreatorList({required this.creators});

  final List<Creator> creators;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: creators
          .map(
            (creator) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CreatorReviewCard(creator: creator),
            ),
          )
          .toList(),
    );
  }
}

class _CreatorReviewCard extends ConsumerStatefulWidget {
  const _CreatorReviewCard({required this.creator});

  final Creator creator;

  @override
  ConsumerState<_CreatorReviewCard> createState() => _CreatorReviewCardState();
}

class _CreatorReviewCardState extends ConsumerState<_CreatorReviewCard> {
  bool _isUpdating = false;
  String? _error;
  ValidationStatus? _localStatus;

  @override
  Widget build(BuildContext context) {
    final creator = widget.creator;
    final status = _localStatus ?? creator.validationStatus;
    final isPending = status == ValidationStatus.pending;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.person_search)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        creator.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(creator.bio.isEmpty
                          ? 'No bio provided'
                          : creator.bio),
                    ],
                  ),
                ),
                StatusChip(validationStatusLabel(status)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                ...creator.foodInterests.map(StatusChip.new),
                StatusChip(
                  'Engagement ${(creator.engagementQuality * 100).round()}%',
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            if (isPending)
              _PendingActions(
                isUpdating: _isUpdating,
                onReject: () => _update(ValidationStatus.rejected),
                onApprove: () => _update(ValidationStatus.approved),
              )
            else
              _ReviewedActions(
                status: status,
                isUpdating: _isUpdating,
                onMoveToPending: () => _update(ValidationStatus.pending),
                onApprove: () => _update(ValidationStatus.approved),
                onReject: () => _update(ValidationStatus.rejected),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _update(ValidationStatus status) async {
    setState(() {
      _isUpdating = true;
      _error = null;
    });
    try {
      await ref.read(profileServiceProvider).updateCreatorValidationStatus(
            creatorId: widget.creator.id,
            status: status,
          );
      if (mounted) {
        setState(() => _localStatus = status);
      }
      ref.invalidate(adminCreatorsProvider);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }
}

class _PendingActions extends StatelessWidget {
  const _PendingActions({
    required this.isUpdating,
    required this.onReject,
    required this.onApprove,
  });

  final bool isUpdating;
  final VoidCallback onReject;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: isUpdating ? null : onReject,
          icon: const Icon(Icons.close),
          label: const Text('Reject'),
        ),
        FilledButton.icon(
          onPressed: isUpdating ? null : onApprove,
          icon: const Icon(Icons.verified),
          label: const Text('Approve'),
        ),
      ],
    );
  }
}

class _ReviewedActions extends StatelessWidget {
  const _ReviewedActions({
    required this.status,
    required this.isUpdating,
    required this.onMoveToPending,
    required this.onApprove,
    required this.onReject,
  });

  final ValidationStatus status;
  final bool isUpdating;
  final VoidCallback onMoveToPending;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final isApproved = status == ValidationStatus.approved;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              isApproved ? Icons.verified : Icons.block,
              size: 18,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isApproved
                    ? 'Creator is approved for matching.'
                    : 'Creator is not eligible for matching.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: isUpdating ? null : onMoveToPending,
              icon: const Icon(Icons.rate_review),
              label: const Text('Move to review'),
            ),
            if (isApproved)
              OutlinedButton.icon(
                onPressed: isUpdating ? null : onReject,
                icon: const Icon(Icons.block),
                label: const Text('Suspend'),
              )
            else
              FilledButton.icon(
                onPressed: isUpdating ? null : onApprove,
                icon: const Icon(Icons.verified),
                label: const Text('Approve'),
              ),
          ],
        ),
      ],
    );
  }
}

class _BoostLifecycleList extends StatelessWidget {
  const _BoostLifecycleList({required this.boosts});

  final List<Boost> boosts;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: boosts
          .map(
            (boost) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _BoostLifecycleCard(boost: boost),
            ),
          )
          .toList(),
    );
  }
}

class _BoostLifecycleCard extends ConsumerStatefulWidget {
  const _BoostLifecycleCard({required this.boost});

  final Boost boost;

  @override
  ConsumerState<_BoostLifecycleCard> createState() =>
      _BoostLifecycleCardState();
}

class _BoostLifecycleCardState extends ConsumerState<_BoostLifecycleCard> {
  bool _isUpdating = false;
  String? _error;
  BoostStatus? _localStatus;

  @override
  Widget build(BuildContext context) {
    final boost = widget.boost;
    final status = _localStatus ?? boost.status;
    final restaurantName = boost.restaurant?.name ?? 'Restaurant';
    final nextStatus = _nextStatus(status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.campaign)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        boost.objective,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$restaurantName | ${currencyFormat.format(boost.budgetCents / 100)} | ${boost.estimatedReach} est. reach',
                      ),
                    ],
                  ),
                ),
                StatusChip(boostStatusLabel(status)),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            if (nextStatus == null)
              Text(
                status == BoostStatus.completed
                    ? 'Boost is completed.'
                    : 'Boost is cancelled.',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _isUpdating ? null : () => _update(nextStatus),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text('Move to ${boostStatusLabel(nextStatus)}'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isUpdating
                        ? null
                        : () => _update(BoostStatus.cancelled),
                    icon: const Icon(Icons.cancel),
                    label: const Text('Cancel'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  BoostStatus? _nextStatus(BoostStatus status) {
    return switch (status) {
      BoostStatus.draft => BoostStatus.preparing,
      BoostStatus.preparing => BoostStatus.invitesSent,
      BoostStatus.invitesSent => BoostStatus.live,
      BoostStatus.live => BoostStatus.completed,
      BoostStatus.completed => null,
      BoostStatus.cancelled => null,
    };
  }

  Future<void> _update(BoostStatus status) async {
    setState(() {
      _isUpdating = true;
      _error = null;
    });
    try {
      await ref.read(boostServiceProvider).updateBoostStatus(
            boostId: widget.boost.id,
            status: status,
          );
      if (mounted) {
        setState(() => _localStatus = status);
      }
      ref.invalidate(adminBoostsProvider);
      ref.invalidate(restaurantBoostsProvider(widget.boost.restaurantId));
      ref.invalidate(boostDetailProvider(widget.boost.id));
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }
}

class _PostVerificationList extends StatelessWidget {
  const _PostVerificationList({required this.invites});

  final List<BoostInvite> invites;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: invites
          .map(
            (invite) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PostVerificationCard(invite: invite),
            ),
          )
          .toList(),
    );
  }
}

class _PostVerificationCard extends ConsumerStatefulWidget {
  const _PostVerificationCard({required this.invite});

  final BoostInvite invite;

  @override
  ConsumerState<_PostVerificationCard> createState() =>
      _PostVerificationCardState();
}

class _PostVerificationCardState extends ConsumerState<_PostVerificationCard> {
  bool _isUpdating = false;
  String? _error;
  InviteStatus? _localStatus;

  @override
  Widget build(BuildContext context) {
    final invite = widget.invite;
    final status = _localStatus ?? invite.status;
    final creatorName = invite.creator?.name ?? 'Creator';
    final restaurantName = invite.restaurant?.name ?? 'Restaurant';
    final objective = invite.boost?.objective ?? 'Boost';
    final postUrl = invite.postUrl;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.fact_check)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        creatorName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text('$restaurantName | $objective'),
                    ],
                  ),
                ),
                StatusChip(inviteStatusLabel(status)),
              ],
            ),
            if (postUrl != null && postUrl.isNotEmpty) ...[
              const SizedBox(height: 10),
              SelectableText(postUrl),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            if (status == InviteStatus.postSubmitted)
              FilledButton.icon(
                onPressed: _isUpdating ? null : _verify,
                icon: _isUpdating
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.verified),
                label: Text(_isUpdating ? 'Verifying' : 'Verify post'),
              )
            else
              Text(
                'Post has already been verified.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _verify() async {
    setState(() {
      _isUpdating = true;
      _error = null;
    });
    try {
      await ref.read(boostServiceProvider).updateInviteStatus(
            inviteId: widget.invite.id,
            status: InviteStatus.verified,
          );
      if (mounted) {
        setState(() => _localStatus = InviteStatus.verified);
      }
      ref.invalidate(adminSubmittedInvitesProvider);
      ref.invalidate(creatorInvitesProvider(widget.invite.creatorId));
      ref.invalidate(boostInvitesProvider(widget.invite.boostId));
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }
}

class _AdminLoadingCard extends StatelessWidget {
  const _AdminLoadingCard();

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
