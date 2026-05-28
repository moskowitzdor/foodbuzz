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
    final invitesAsync = ref.watch(creatorInvitesProvider(creator.id));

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
        invitesAsync.when(
          data: (invites) {
            final active = invites
                .where((invite) =>
                    invite.status != InviteStatus.verified &&
                    invite.status != InviteStatus.rejected)
                .toList();
            if (active.isEmpty) {
              return const _EmptyStateCard(
                icon: Icons.inbox,
                title: 'No invites yet',
                message: 'Restaurant collaboration invites will appear here.',
              );
            }
            return Column(
              children: active
                  .map((invite) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _InviteCard(invite: invite),
                      ))
                  .toList(),
            );
          },
          loading: () => const _LoadingCard(),
          error: (error, _) => _EmptyStateCard(
            icon: Icons.error_outline,
            title: 'Could not load invites',
            message: error.toString(),
          ),
        ),
        const SectionHeader('Completed Collaborations'),
        invitesAsync.when(
          data: (invites) {
            final completed = invites
                .where((invite) => invite.status == InviteStatus.verified)
                .toList();
            if (completed.isEmpty) {
              return const _EmptyStateCard(
                icon: Icons.done_all,
                title: 'No completed collaborations',
                message:
                    'Verified post submissions and payout status will show up here.',
              );
            }
            return Column(
              children: completed
                  .map((invite) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _InviteCard(invite: invite),
                      ))
                  .toList(),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _InviteCard extends ConsumerStatefulWidget {
  const _InviteCard({required this.invite});

  final BoostInvite invite;

  @override
  ConsumerState<_InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends ConsumerState<_InviteCard> {
  final _postUrlController = TextEditingController();
  bool _isUpdating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _postUrlController.text = widget.invite.postUrl ?? '';
  }

  @override
  void dispose() {
    _postUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boost = widget.invite.boost;
    final restaurant = widget.invite.restaurant;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    boost?.objective ?? 'Restaurant boost',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusChip(inviteStatusLabel(widget.invite.status)),
              ],
            ),
            const SizedBox(height: 6),
            Text(restaurant?.name ?? 'Restaurant'),
            if (boost != null) ...[
              const SizedBox(height: 4),
              Text(
                '${currencyFormat.format(boost.budgetCents / 100)} campaign budget | ${boost.estimatedReach} est. reach',
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (widget.invite.status == InviteStatus.pending) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isUpdating
                        ? null
                        : () => _update(InviteStatus.rejected),
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                  ),
                  FilledButton.icon(
                    onPressed: _isUpdating
                        ? null
                        : () => _update(InviteStatus.accepted),
                    icon: const Icon(Icons.check),
                    label: const Text('Accept'),
                  ),
                ],
              ),
            ],
            if (widget.invite.status == InviteStatus.accepted) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _postUrlController,
                enabled: !_isUpdating,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Content draft or post URL',
                  prefixIcon: Icon(Icons.link),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _isUpdating ? null : _submitPost,
                icon: _isUpdating
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload),
                label: Text(_isUpdating ? 'Submitting' : 'Submit content'),
              ),
            ],
            if (widget.invite.status == InviteStatus.postSubmitted) ...[
              const SizedBox(height: 12),
              _InlineNotice(
                icon: Icons.fact_check,
                message: widget.invite.postUrl == null
                    ? 'Content submitted. Restaurant approval is pending.'
                    : 'Content submitted for restaurant approval.',
              ),
            ],
            if (widget.invite.status == InviteStatus.verified) ...[
              const SizedBox(height: 12),
              const _InlineNotice(
                icon: Icons.verified,
                message:
                    'Content approved. Payout handling is queued for the system.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _submitPost() async {
    final postUrl = _postUrlController.text.trim();
    final uri = Uri.tryParse(postUrl);
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      setState(() => _error = 'Paste a valid post URL starting with http.');
      return;
    }
    await _update(InviteStatus.postSubmitted, postUrl: postUrl);
  }

  Future<void> _update(InviteStatus status, {String? postUrl}) async {
    setState(() {
      _isUpdating = true;
      _error = null;
    });
    try {
      await ref.read(boostServiceProvider).updateInviteStatus(
            inviteId: widget.invite.id,
            status: status,
            postUrl: postUrl,
          );
      ref.invalidate(creatorInvitesProvider(widget.invite.creatorId));
      ref.invalidate(adminSubmittedInvitesProvider);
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

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.icon, required this.message});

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
