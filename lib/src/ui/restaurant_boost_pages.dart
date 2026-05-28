import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app.dart';
import '../models.dart';
import 'components.dart';

class RestaurantBoostsEntry extends ConsumerWidget {
  const RestaurantBoostsEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(restaurantProfileProvider);
    return profile.when(
      data: (restaurant) {
        if (restaurant == null) {
          return const _MissingRestaurantScaffold();
        }
        return RestaurantBoostsPage(restaurant: restaurant);
      },
      loading: () => const _PageLoading(title: 'Loading boosts'),
      error: (error, _) => _PageError(
        title: 'Boosts',
        error: error,
        onRetry: () => ref.invalidate(restaurantProfileProvider),
      ),
    );
  }
}

class RestaurantBoostCreateEntry extends ConsumerWidget {
  const RestaurantBoostCreateEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(restaurantProfileProvider);
    return profile.when(
      data: (restaurant) {
        if (restaurant == null) {
          return const _MissingRestaurantScaffold();
        }
        return RestaurantBoostCreatePage(restaurant: restaurant);
      },
      loading: () => const _PageLoading(title: 'Loading boost setup'),
      error: (error, _) => _PageError(
        title: 'Create boost',
        error: error,
        onRetry: () => ref.invalidate(restaurantProfileProvider),
      ),
    );
  }
}

class RestaurantBoostDetailEntry extends ConsumerWidget {
  const RestaurantBoostDetailEntry({required this.boostId, super.key});

  final String boostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantAsync = ref.watch(restaurantProfileProvider);
    final boostAsync = ref.watch(boostDetailProvider(boostId));

    return restaurantAsync.when(
      data: (restaurant) {
        if (restaurant == null) {
          return const _MissingRestaurantScaffold();
        }
        return boostAsync.when(
          data: (boost) {
            if (boost == null) {
              return _PageError(
                title: 'Boost detail',
                error: 'Boost not found.',
                onRetry: () => ref.invalidate(boostDetailProvider(boostId)),
              );
            }
            return RestaurantBoostDetailPage(
              restaurant: restaurant,
              boost: boost,
            );
          },
          loading: () => const _PageLoading(title: 'Loading boost'),
          error: (error, _) => _PageError(
            title: 'Boost detail',
            error: error,
            onRetry: () => ref.invalidate(boostDetailProvider(boostId)),
          ),
        );
      },
      loading: () => const _PageLoading(title: 'Loading restaurant'),
      error: (error, _) => _PageError(
        title: 'Boost detail',
        error: error,
        onRetry: () => ref.invalidate(restaurantProfileProvider),
      ),
    );
  }
}

class RestaurantBoostsPage extends ConsumerWidget {
  const RestaurantBoostsPage({required this.restaurant, super.key});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boostsAsync = ref.watch(restaurantBoostsProvider(restaurant.id));

    return AppScaffold(
      title: 'Boosts',
      actions: [
        IconButton(
          tooltip: 'Back to dashboard',
          onPressed: () => context.go('/restaurant'),
          icon: const Icon(Icons.dashboard),
        ),
        IconButton(
          tooltip: 'Create boost',
          onPressed: () => context.go('/restaurant/boosts/new'),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
      children: [
        _PageIntro(
          title: 'Campaign pipeline',
          message:
              'Manage boost drafts and watch campaign lifecycle progress for ${restaurant.name}.',
          action: FilledButton.icon(
            onPressed: () => context.go('/restaurant/boosts/new'),
            icon: const Icon(Icons.add),
            label: const Text('Create boost'),
          ),
        ),
        boostsAsync.when(
          data: (boosts) {
            if (boosts.isEmpty) {
              return _EmptyPanel(
                icon: Icons.campaign,
                title: 'No boosts yet',
                message:
                    'Create a draft boost when you are ready to target a slower traffic window.',
                action: FilledButton.icon(
                  onPressed: () => context.go('/restaurant/boosts/new'),
                  icon: const Icon(Icons.rocket_launch),
                  label: const Text('Start a boost'),
                ),
              );
            }
            return Column(
              children: boosts
                  .map(
                    (boost) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _BoostPipelineTile(
                        boost: boost,
                        onTap: () =>
                            context.go('/restaurant/boosts/${boost.id}'),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
          loading: () => const _LoadingCard(),
          error: (error, _) => _EmptyPanel(
            icon: Icons.error_outline,
            title: 'Could not load boosts',
            message: error.toString(),
          ),
        ),
      ],
    );
  }
}

class RestaurantBoostCreatePage extends ConsumerStatefulWidget {
  const RestaurantBoostCreatePage({required this.restaurant, super.key});

  final Restaurant restaurant;

  @override
  ConsumerState<RestaurantBoostCreatePage> createState() =>
      _RestaurantBoostCreatePageState();
}

class RestaurantBoostDetailPage extends ConsumerStatefulWidget {
  const RestaurantBoostDetailPage({
    required this.restaurant,
    required this.boost,
    super.key,
  });

  final Restaurant restaurant;
  final Boost boost;

  @override
  ConsumerState<RestaurantBoostDetailPage> createState() =>
      _RestaurantBoostDetailPageState();
}

class _RestaurantBoostDetailPageState
    extends ConsumerState<RestaurantBoostDetailPage> {
  final Set<String> _sendingCreatorIds = {};
  _CampaignWorkspaceTab _selectedTab = _CampaignWorkspaceTab.queue;
  bool _isLaunchingTopCreators = false;
  bool _isAuthorizingPayment = false;
  bool _isUpdatingLifecycle = false;
  String? _message;
  BoostStatus? _localBoostStatus;

  @override
  Widget build(BuildContext context) {
    final boostStatus = _localBoostStatus ?? widget.boost.status;
    final matchesAsync = ref.watch(boostCreatorMatchesProvider(widget.boost));
    final invitesAsync = ref.watch(boostInvitesProvider(widget.boost.id));
    final transactionAsync =
        ref.watch(boostTransactionProvider(widget.boost.id));
    final transaction = transactionAsync.valueOrNull;
    final hasAuthorizedFunds =
        transaction?.status == TransactionStatus.authorized ||
            transaction?.status == TransactionStatus.captured;
    final invitedCreatorIds =
        invitesAsync.valueOrNull?.map((invite) => invite.creatorId).toSet() ??
            const <String>{};

    return AppScaffold(
      title: widget.boost.objective,
      actions: [
        IconButton(
          tooltip: 'Back to boosts',
          onPressed: () => context.go('/restaurant/boosts'),
          icon: const Icon(Icons.arrow_back),
        ),
      ],
      children: [
        _BoostDetailHeader(
          boost: widget.boost.copyWith(status: boostStatus),
          restaurant: widget.restaurant,
        ),
        _PaymentAuthorizationPanel(
          boost: widget.boost,
          transactionAsync: transactionAsync,
          isAuthorizing: _isAuthorizingPayment,
          onAuthorize: _authorizePayment,
        ),
        invitesAsync.when(
          data: (invites) => _CampaignStatePanel(
            boostStatus: boostStatus,
            invites: invites,
            hasAuthorizedFunds: hasAuthorizedFunds,
            isUpdating: _isUpdatingLifecycle,
            onMarkLive: _markPromotionLive,
            onConclude: _concludePromotion,
            onCancel: _cancelPromotion,
          ),
          loading: () => const _LoadingCard(),
          error: (error, _) => _EmptyPanel(
            icon: Icons.error_outline,
            title: 'Could not load campaign state',
            message: error.toString(),
          ),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_message!),
            ),
          ),
        ],
        invitesAsync.when(
          data: (invites) => _CampaignWorkspaceTabs(
            selected: _selectedTab,
            invites: invites,
            onSelected: (tab) => setState(() => _selectedTab = tab),
          ),
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        invitesAsync.when(
          data: (invites) => _buildSelectedWorkspace(
            matchesAsync: matchesAsync,
            invites: invites,
            invitedCreatorIds: invitedCreatorIds,
            hasAuthorizedFunds: hasAuthorizedFunds,
          ),
          loading: () => const _LoadingCard(),
          error: (error, _) => _EmptyPanel(
            icon: Icons.error_outline,
            title: 'Could not load workspace',
            message: error.toString(),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedWorkspace({
    required AsyncValue<List<CreatorMatch>> matchesAsync,
    required List<BoostInvite> invites,
    required Set<String> invitedCreatorIds,
    required bool hasAuthorizedFunds,
  }) {
    return switch (_selectedTab) {
      _CampaignWorkspaceTab.queue => _CreatorQueueSection(
          matchesAsync: matchesAsync,
          invitedCreatorIds: invitedCreatorIds,
          sendingCreatorIds: _sendingCreatorIds,
          isLaunchingTopCreators: _isLaunchingTopCreators,
          canSendInvites: hasAuthorizedFunds,
          onSendTopCreators: () => _sendTopCreatorInvites(widget.boost),
          onInvite: _sendInvite,
        ),
      _CampaignWorkspaceTab.active => _InviteStateSection(
          icon: Icons.outgoing_mail,
          title: 'Active Invites',
          emptyTitle: 'No active invites',
          emptyMessage:
              'Pending and accepted creators will appear here after invites are sent.',
          invites: invites
              .where((invite) =>
                  invite.status == InviteStatus.pending ||
                  invite.status == InviteStatus.accepted)
              .toList(),
        ),
      _CampaignWorkspaceTab.submitted => _InviteStateSection(
          icon: Icons.rate_review,
          title: 'Submitted Content',
          emptyTitle: 'No content waiting for approval',
          emptyMessage:
              'Creator draft or post URLs will appear here after submission.',
          invites: invites
              .where((invite) => invite.status == InviteStatus.postSubmitted)
              .toList(),
        ),
      _CampaignWorkspaceTab.approved => _InviteStateSection(
          icon: Icons.verified,
          title: 'Approved Content',
          emptyTitle: 'No approved content yet',
          emptyMessage:
              'Approved creator content will appear here and can be used to conclude the promotion.',
          invites: invites
              .where((invite) => invite.status == InviteStatus.verified)
              .toList(),
        ),
      _CampaignWorkspaceTab.closed => _InviteStateSection(
          icon: Icons.archive,
          title: 'Closed / Removed',
          emptyTitle: 'No closed creator records',
          emptyMessage:
              'Rejected and removed creator invites will appear here for audit.',
          invites: invites
              .where((invite) => invite.status == InviteStatus.rejected)
              .toList(),
        ),
    };
  }

  Future<void> _authorizePayment() async {
    setState(() {
      _isAuthorizingPayment = true;
      _message = null;
    });

    try {
      final transaction = await ref
          .read(boostServiceProvider)
          .authorizeCampaignPayment(boost: widget.boost);
      ref.invalidate(boostTransactionProvider(widget.boost.id));
      if (mounted) {
        setState(() {
          _message =
              '${currencyFormat.format(transaction.amountCents / 100)} authorized for this boost. Stripe Checkout is still mocked for local MVP.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthorizingPayment = false);
      }
    }
  }

  Future<void> _markPromotionLive() async {
    await _updateCampaignLifecycle(
      nextStatus: BoostStatus.live,
      run: () =>
          ref.read(boostServiceProvider).markPromotionLive(widget.boost.id),
      message: 'Promotion marked live. Accepted creators can publish.',
    );
  }

  Future<void> _concludePromotion() async {
    await _updateCampaignLifecycle(
      nextStatus: BoostStatus.completed,
      run: () =>
          ref.read(boostServiceProvider).concludePromotion(widget.boost.id),
      message:
          'Promotion concluded. Authorized funds are captured and pending payouts remain available for operations.',
    );
  }

  Future<void> _cancelPromotion() async {
    await _updateCampaignLifecycle(
      nextStatus: BoostStatus.cancelled,
      run: () =>
          ref.read(boostServiceProvider).cancelPromotion(widget.boost.id),
      message: 'Promotion cancelled.',
    );
  }

  Future<void> _updateCampaignLifecycle({
    required BoostStatus nextStatus,
    required Future<void> Function() run,
    required String message,
  }) async {
    setState(() {
      _isUpdatingLifecycle = true;
      _message = null;
    });
    try {
      await run();
      ref.invalidate(boostDetailProvider(widget.boost.id));
      ref.invalidate(restaurantBoostsProvider(widget.restaurant.id));
      ref.invalidate(boostTransactionProvider(widget.boost.id));
      if (mounted) {
        setState(() {
          _localBoostStatus = nextStatus;
          _message = message;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdatingLifecycle = false);
      }
    }
  }

  Future<void> _sendTopCreatorInvites(Boost boost) async {
    setState(() {
      _isLaunchingTopCreators = true;
      _message = null;
    });

    try {
      final count = await ref.read(boostServiceProvider).sendTopCreatorInvites(
            restaurant: widget.restaurant,
            boost: boost,
          );
      ref.invalidate(boostInvitesProvider(boost.id));
      ref.invalidate(boostDetailProvider(boost.id));
      ref.invalidate(restaurantBoostsProvider(widget.restaurant.id));
      if (mounted) {
        setState(() {
          _message =
              '$count creator invite${count == 1 ? '' : 's'} sent. Creators can now accept from their feed.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLaunchingTopCreators = false);
      }
    }
  }

  Future<void> _sendInvite(Creator creator) async {
    setState(() {
      _message = null;
      _sendingCreatorIds.add(creator.id);
    });

    try {
      await ref.read(boostServiceProvider).sendInvite(
            boostId: widget.boost.id,
            creatorId: creator.id,
          );
      ref.invalidate(boostInvitesProvider(widget.boost.id));
      ref.invalidate(boostDetailProvider(widget.boost.id));
      ref.invalidate(restaurantBoostsProvider(widget.restaurant.id));
      if (mounted) {
        setState(() => _message = 'Invite sent to ${creator.name}.');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _sendingCreatorIds.remove(creator.id));
      }
    }
  }
}

enum _CampaignWorkspaceTab { queue, active, submitted, approved, closed }

extension _CampaignWorkspaceTabLabel on _CampaignWorkspaceTab {
  String get label {
    return switch (this) {
      _CampaignWorkspaceTab.queue => 'Creator queue',
      _CampaignWorkspaceTab.active => 'Active invites',
      _CampaignWorkspaceTab.submitted => 'Submitted content',
      _CampaignWorkspaceTab.approved => 'Approved content',
      _CampaignWorkspaceTab.closed => 'Closed',
    };
  }

  IconData get icon {
    return switch (this) {
      _CampaignWorkspaceTab.queue => Icons.manage_search,
      _CampaignWorkspaceTab.active => Icons.outgoing_mail,
      _CampaignWorkspaceTab.submitted => Icons.rate_review,
      _CampaignWorkspaceTab.approved => Icons.verified,
      _CampaignWorkspaceTab.closed => Icons.archive,
    };
  }
}

class _CampaignStatePanel extends StatelessWidget {
  const _CampaignStatePanel({
    required this.boostStatus,
    required this.invites,
    required this.hasAuthorizedFunds,
    required this.isUpdating,
    required this.onMarkLive,
    required this.onConclude,
    required this.onCancel,
  });

  final BoostStatus boostStatus;
  final List<BoostInvite> invites;
  final bool hasAuthorizedFunds;
  final bool isUpdating;
  final VoidCallback onMarkLive;
  final VoidCallback onConclude;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        invites.where((invite) => invite.status == InviteStatus.pending).length;
    final acceptedCount = invites
        .where((invite) => invite.status == InviteStatus.accepted)
        .length;
    final submittedCount = invites
        .where((invite) => invite.status == InviteStatus.postSubmitted)
        .length;
    final approvedCount = invites
        .where((invite) => invite.status == InviteStatus.verified)
        .length;
    final canMarkLive = boostStatus != BoostStatus.live &&
        boostStatus != BoostStatus.completed &&
        boostStatus != BoostStatus.cancelled &&
        hasAuthorizedFunds &&
        acceptedCount + approvedCount > 0;
    final canConclude = boostStatus != BoostStatus.completed &&
        boostStatus != BoostStatus.cancelled &&
        approvedCount > 0;
    final canCancel = boostStatus != BoostStatus.completed &&
        boostStatus != BoostStatus.cancelled;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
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
                        'Promotion state',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(_stateDescription),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(boostStatusLabel(boostStatus)),
                    StatusChip('$pendingCount pending'),
                    StatusChip('$acceptedCount accepted'),
                    StatusChip('$submittedCount submitted'),
                    StatusChip('$approvedCount approved'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: isUpdating || !canMarkLive ? null : onMarkLive,
                  icon: isUpdating
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.play_arrow),
                  label: const Text('Mark live'),
                ),
                FilledButton.icon(
                  onPressed: isUpdating || !canConclude ? null : onConclude,
                  icon: const Icon(Icons.flag_circle),
                  label: const Text('Conclude promotion'),
                ),
                OutlinedButton.icon(
                  onPressed: isUpdating || !canCancel ? null : onCancel,
                  icon: const Icon(Icons.cancel),
                  label: const Text('Cancel promotion'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String get _stateDescription {
    return switch (boostStatus) {
      BoostStatus.draft =>
        'Draft promotion. Authorize funds, review creators, then send invites.',
      BoostStatus.preparing =>
        'Preparing promotion. Creator queue and payment setup are in progress.',
      BoostStatus.invitesSent =>
        'Invites are out. Wait for creators to accept and submit content.',
      BoostStatus.live =>
        'Promotion is live. Approved creators can publish and submit final links.',
      BoostStatus.completed =>
        'Promotion is concluded. Keep approved content and payout records for review.',
      BoostStatus.cancelled =>
        'Promotion is cancelled. No further creator action is expected.',
    };
  }
}

class _CampaignWorkspaceTabs extends StatelessWidget {
  const _CampaignWorkspaceTabs({
    required this.selected,
    required this.invites,
    required this.onSelected,
  });

  final _CampaignWorkspaceTab selected;
  final List<BoostInvite> invites;
  final ValueChanged<_CampaignWorkspaceTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _CampaignWorkspaceTab.values.map((tab) {
          final isSelected = tab == selected;
          final label = tab == _CampaignWorkspaceTab.queue
              ? tab.label
              : '${tab.label} (${_countFor(tab)})';
          return ChoiceChip(
            selected: isSelected,
            avatar: Icon(tab.icon, size: 18),
            label: Text(label),
            onSelected: (_) => onSelected(tab),
          );
        }).toList(),
      ),
    );
  }

  int _countFor(_CampaignWorkspaceTab tab) {
    return switch (tab) {
      _CampaignWorkspaceTab.queue => 0,
      _CampaignWorkspaceTab.active => invites
          .where((invite) =>
              invite.status == InviteStatus.pending ||
              invite.status == InviteStatus.accepted)
          .length,
      _CampaignWorkspaceTab.submitted => invites
          .where((invite) => invite.status == InviteStatus.postSubmitted)
          .length,
      _CampaignWorkspaceTab.approved => invites
          .where((invite) => invite.status == InviteStatus.verified)
          .length,
      _CampaignWorkspaceTab.closed => invites
          .where((invite) => invite.status == InviteStatus.rejected)
          .length,
    };
  }
}

class _CreatorQueueSection extends StatelessWidget {
  const _CreatorQueueSection({
    required this.matchesAsync,
    required this.invitedCreatorIds,
    required this.sendingCreatorIds,
    required this.isLaunchingTopCreators,
    required this.canSendInvites,
    required this.onSendTopCreators,
    required this.onInvite,
  });

  final AsyncValue<List<CreatorMatch>> matchesAsync;
  final Set<String> invitedCreatorIds;
  final Set<String> sendingCreatorIds;
  final bool isLaunchingTopCreators;
  final bool canSendInvites;
  final VoidCallback onSendTopCreators;
  final ValueChanged<Creator> onInvite;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Creator Queue',
          trailing: FilledButton.icon(
            onPressed: isLaunchingTopCreators || !canSendInvites
                ? null
                : onSendTopCreators,
            icon: isLaunchingTopCreators
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.bolt),
            label: Text(
              isLaunchingTopCreators ? 'Sending' : 'Send top 3 invites',
            ),
          ),
        ),
        if (!canSendInvites)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: _InlineHint(
              icon: Icons.lock,
              message: 'Authorize campaign funds before sending invites.',
            ),
          ),
        matchesAsync.when(
          data: (matches) {
            if (matches.isEmpty) {
              return const _EmptyPanel(
                icon: Icons.person_search,
                title: 'No creators available',
                message:
                    'Creator recommendations will appear after creator onboarding records exist.',
              );
            }
            final topMatches = matches.take(3).toList();
            final otherMatches = matches.skip(3).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...topMatches.map(
                  (match) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _CreatorRecommendationTile(
                      match: match,
                      isTopPick: true,
                      isInvited: invitedCreatorIds.contains(match.creator.id),
                      isSending: sendingCreatorIds.contains(match.creator.id),
                      canInvite: canSendInvites,
                      onInvite: () => onInvite(match.creator),
                    ),
                  ),
                ),
                if (otherMatches.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Other eligible creators',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...otherMatches.map(
                    (match) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _CreatorRecommendationTile(
                        match: match,
                        isTopPick: false,
                        isInvited: invitedCreatorIds.contains(match.creator.id),
                        isSending: sendingCreatorIds.contains(match.creator.id),
                        canInvite: canSendInvites,
                        onInvite: () => onInvite(match.creator),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => const _LoadingCard(),
          error: (error, _) => _EmptyPanel(
            icon: Icons.error_outline,
            title: 'Could not load creators',
            message: error.toString(),
          ),
        ),
      ],
    );
  }
}

class _InviteStateSection extends StatelessWidget {
  const _InviteStateSection({
    required this.icon,
    required this.title,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.invites,
  });

  final IconData icon;
  final String title;
  final String emptyTitle;
  final String emptyMessage;
  final List<BoostInvite> invites;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title),
        if (invites.isEmpty)
          _EmptyPanel(
            icon: icon,
            title: emptyTitle,
            message: emptyMessage,
          )
        else
          ...invites.map(
            (invite) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _SentInviteTile(invite: invite),
            ),
          ),
      ],
    );
  }
}

class _InlineHint extends StatelessWidget {
  const _InlineHint({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

class _PaymentAuthorizationPanel extends StatelessWidget {
  const _PaymentAuthorizationPanel({
    required this.boost,
    required this.transactionAsync,
    required this.isAuthorizing,
    required this.onAuthorize,
  });

  final Boost boost;
  final AsyncValue<CampaignTransaction?> transactionAsync;
  final bool isAuthorizing;
  final VoidCallback onAuthorize;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: transactionAsync.when(
          data: (transaction) {
            final authorized =
                transaction?.status == TransactionStatus.authorized ||
                    transaction?.status == TransactionStatus.captured;
            return Wrap(
              spacing: 16,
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
                        'Campaign funds',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        authorized
                            ? 'Funds are authorized in escrow for creator payout after content approval.'
                            : 'Authorize the boost budget before pushing creators live. This is mocked locally until Stripe Checkout is fully connected.',
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(
                      transaction == null
                          ? transactionStatusLabel(
                              TransactionStatus.pendingAuthorization,
                            )
                          : transactionStatusLabel(transaction.status),
                    ),
                    StatusChip(
                      currencyFormat.format(boost.budgetCents / 100),
                    ),
                    FilledButton.icon(
                      onPressed:
                          isAuthorizing || authorized ? null : onAuthorize,
                      icon: isAuthorizing
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock),
                      label: Text(
                        isAuthorizing
                            ? 'Authorizing'
                            : authorized
                                ? 'Authorized'
                                : 'Authorize funds',
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text(error.toString()),
        ),
      ),
    );
  }
}

class _BoostDetailHeader extends StatelessWidget {
  const _BoostDetailHeader({required this.boost, required this.restaurant});

  final Boost boost;
  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 20,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    boost.objective,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text('${restaurant.name} | ${restaurant.cuisine}'),
                ],
              ),
            ),
            StatusChip(boostStatusLabel(boost.status)),
            StatusChip(currencyFormat.format(boost.budgetCents / 100)),
            StatusChip('${boost.estimatedReach} est. reach'),
          ],
        ),
      ),
    );
  }
}

class _CreatorRecommendationTile extends StatelessWidget {
  const _CreatorRecommendationTile({
    required this.match,
    required this.isTopPick,
    required this.isInvited,
    required this.isSending,
    required this.canInvite,
    required this.onInvite,
  });

  final CreatorMatch match;
  final bool isTopPick;
  final bool isInvited;
  final bool isSending;
  final bool canInvite;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final creator = match.creator;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const CircleAvatar(child: Icon(Icons.person)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(creator.name,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(match.explanation),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      StatusChip('${(match.score * 100).round()}% fit'),
                      if (isTopPick) const StatusChip('Top 3'),
                      StatusChip(
                          validationStatusLabel(creator.validationStatus)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: isSending || isInvited || !canInvite ? null : onInvite,
              icon: isSending
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(isInvited ? Icons.check : Icons.send),
              label: Text(
                isSending
                    ? 'Sending'
                    : isInvited
                        ? 'Invited'
                        : 'Invite',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SentInviteTile extends ConsumerStatefulWidget {
  const _SentInviteTile({required this.invite});

  final BoostInvite invite;

  @override
  ConsumerState<_SentInviteTile> createState() => _SentInviteTileState();
}

class _SentInviteTileState extends ConsumerState<_SentInviteTile> {
  bool _isRemoving = false;
  bool _isApproving = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final invite = widget.invite;
    final creator = invite.creator;
    final subtitle = creator == null || creator.bio.isEmpty
        ? 'No bio provided'
        : creator.bio;
    final canRemove = invite.status == InviteStatus.pending;
    final canApprove = invite.status == InviteStatus.postSubmitted;
    final postUrl = invite.postUrl;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(creator?.name ?? 'Creator'),
              subtitle: Text(subtitle),
              trailing: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusChip(inviteStatusLabel(invite.status)),
                  if (canRemove)
                    OutlinedButton.icon(
                      onPressed: _isRemoving ? null : _removeInvite,
                      icon: _isRemoving
                          ? const SizedBox.square(
                              dimension: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.remove_circle_outline),
                      label: Text(_isRemoving ? 'Removing' : 'Remove'),
                    ),
                  if (canApprove)
                    FilledButton.icon(
                      onPressed: _isApproving ? null : _approveSubmission,
                      icon: _isApproving
                          ? const SizedBox.square(
                              dimension: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.verified),
                      label:
                          Text(_isApproving ? 'Approving' : 'Approve content'),
                    ),
                ],
              ),
            ),
            if (postUrl != null && postUrl.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(postUrl),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _approveSubmission() async {
    setState(() {
      _isApproving = true;
      _error = null;
    });
    try {
      await ref
          .read(boostServiceProvider)
          .approveCreatorSubmission(widget.invite.id);
      ref.invalidate(boostInvitesProvider(widget.invite.boostId));
      ref.invalidate(creatorInvitesProvider(widget.invite.creatorId));
      ref.invalidate(adminSubmittedInvitesProvider);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isApproving = false);
      }
    }
  }

  Future<void> _removeInvite() async {
    setState(() {
      _isRemoving = true;
      _error = null;
    });
    try {
      await ref.read(boostServiceProvider).updateInviteStatus(
            inviteId: widget.invite.id,
            status: InviteStatus.rejected,
          );
      ref.invalidate(boostInvitesProvider(widget.invite.boostId));
      ref.invalidate(creatorInvitesProvider(widget.invite.creatorId));
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isRemoving = false);
      }
    }
  }
}

class _RestaurantBoostCreatePageState
    extends ConsumerState<RestaurantBoostCreatePage> {
  final _objectiveController =
      TextEditingController(text: 'Weekday lunch awareness');
  double _budget = 450;
  bool _isSaving = false;
  String? _error;

  int get _budgetCents => (_budget * 100).round();

  int get _estimatedReach => (_budget * 95).round();

  @override
  void dispose() {
    _objectiveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Create Boost',
      actions: [
        IconButton(
          tooltip: 'Back to boosts',
          onPressed: () => context.go('/restaurant/boosts'),
          icon: const Icon(Icons.close),
        ),
      ],
      children: [
        const _PageIntro(
          title: 'Draft a focused local campaign',
          message:
              'Start with the campaign objective and budget. Creator matching, invites, and payment authorization come after the draft is saved.',
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 820;
            final form = _BoostFormCard(
              objectiveController: _objectiveController,
              budget: _budget,
              isSaving: _isSaving,
              error: _error,
              onObjectiveChanged: (_) => setState(() {}),
              onBudgetChanged: (value) => setState(() => _budget = value),
              onSave: _save,
            );
            final summary = _BoostSummaryCard(
              restaurant: widget.restaurant,
              objective: _objectiveController.text,
              budgetCents: _budgetCents,
              estimatedReach: _estimatedReach,
            );

            if (!wide) {
              return Column(
                children: [
                  form,
                  const SizedBox(height: 12),
                  summary,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: form),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: summary),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _save() async {
    final objective = _objectiveController.text.trim();
    if (objective.isEmpty) {
      setState(() => _error = 'Campaign objective is required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final boost = await ref.read(boostServiceProvider).createBoost(
            restaurantId: widget.restaurant.id,
            input: BoostCreationInput(
              objective: objective,
              budgetCents: _budgetCents,
            ),
          );
      ref.invalidate(restaurantBoostsProvider(widget.restaurant.id));
      if (mounted) {
        context.go('/restaurant/boosts/${boost.id}');
      }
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

class _BoostFormCard extends StatelessWidget {
  const _BoostFormCard({
    required this.objectiveController,
    required this.budget,
    required this.isSaving,
    required this.onObjectiveChanged,
    required this.onBudgetChanged,
    required this.onSave,
    this.error,
  });

  final TextEditingController objectiveController;
  final double budget;
  final bool isSaving;
  final ValueChanged<String> onObjectiveChanged;
  final ValueChanged<double> onBudgetChanged;
  final VoidCallback onSave;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Campaign setup',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: objectiveController,
              onChanged: onObjectiveChanged,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Campaign objective',
                prefixIcon: Icon(Icons.flag),
              ),
            ),
            const SizedBox(height: 16),
            Text('Budget: ${currencyFormat.format(budget)}'),
            Slider(
              min: 150,
              max: 1200,
              divisions: 21,
              value: budget,
              label: currencyFormat.format(budget),
              onChanged: isSaving ? null : onBudgetChanged,
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: isSaving ? null : onSave,
              icon: isSaving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(isSaving ? 'Saving draft' : 'Save draft'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoostSummaryCard extends StatelessWidget {
  const _BoostSummaryCard({
    required this.restaurant,
    required this.objective,
    required this.budgetCents,
    required this.estimatedReach,
  });

  final Restaurant restaurant;
  final String objective;
  final int budgetCents;
  final int estimatedReach;

  @override
  Widget build(BuildContext context) {
    final cleanObjective = objective.trim().isEmpty
        ? 'Campaign objective not set'
        : objective.trim();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Draft summary',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            _SummaryRow(label: 'Restaurant', value: restaurant.name),
            _SummaryRow(label: 'Objective', value: cleanObjective),
            _SummaryRow(
              label: 'Budget',
              value: currencyFormat.format(budgetCents / 100),
            ),
            _SummaryRow(label: 'Estimated reach', value: '$estimatedReach'),
            const SizedBox(height: 12),
            const StatusChip('Draft'),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 2),
          Text(value),
        ],
      ),
    );
  }
}

class _BoostPipelineTile extends StatelessWidget {
  const _BoostPipelineTile({required this.boost, this.onTap});

  final Boost boost;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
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

class _PageIntro extends StatelessWidget {
  const _PageIntro({
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(message),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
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
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message),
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

class _MissingRestaurantScaffold extends StatelessWidget {
  const _MissingRestaurantScaffold();

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Restaurant required',
      children: [
        _EmptyPanel(
          icon: Icons.storefront,
          title: 'Finish restaurant onboarding',
          message: 'Create a restaurant profile before managing boosts.',
          action: FilledButton.icon(
            onPressed: () => context.go('/restaurant'),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Go to setup'),
          ),
        ),
      ],
    );
  }
}

class _PageLoading extends StatelessWidget {
  const _PageLoading({required this.title});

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

class _PageError extends StatelessWidget {
  const _PageError({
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
        _EmptyPanel(
          icon: Icons.error_outline,
          title: 'Something went wrong',
          message: error.toString(),
          action: FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ),
      ],
    );
  }
}
