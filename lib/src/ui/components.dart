import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';

final currencyFormat = NumberFormat.simpleCurrency();

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.title,
    required this.children,
    super.key,
    this.actions,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    super.key,
    this.detail,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(value, style: Theme.of(context).textTheme.headlineSmall),
                  if (detail != null) ...[
                    const SizedBox(height: 4),
                    Text(detail!, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? Theme.of(context).colorScheme.secondaryContainer;
    return Chip(
      label: Text(label),
      backgroundColor: chipColor,
      visualDensity: VisualDensity.compact,
    );
  }
}

String boostStatusLabel(BoostStatus status) {
  return switch (status) {
    BoostStatus.draft => 'Draft',
    BoostStatus.preparing => 'Preparing',
    BoostStatus.invitesSent => 'Invites sent',
    BoostStatus.live => 'Live',
    BoostStatus.completed => 'Completed',
    BoostStatus.cancelled => 'Cancelled',
  };
}

String inviteStatusLabel(InviteStatus status) {
  return switch (status) {
    InviteStatus.pending => 'Pending',
    InviteStatus.accepted => 'Accepted',
    InviteStatus.rejected => 'Rejected',
    InviteStatus.postSubmitted => 'Post submitted',
    InviteStatus.verified => 'Verified',
  };
}

String validationStatusLabel(ValidationStatus status) {
  return switch (status) {
    ValidationStatus.pending => 'Pending review',
    ValidationStatus.approved => 'Verified',
    ValidationStatus.rejected => 'Needs review',
  };
}

String transactionStatusLabel(TransactionStatus status) {
  return switch (status) {
    TransactionStatus.pendingAuthorization => 'Payment pending',
    TransactionStatus.authorized => 'Payment authorized',
    TransactionStatus.captured => 'Payment captured',
    TransactionStatus.cancelled => 'Payment cancelled',
  };
}

String payoutStatusLabel(PayoutStatus status) {
  return switch (status) {
    PayoutStatus.pending => 'Payout pending',
    PayoutStatus.paid => 'Paid',
    PayoutStatus.cancelled => 'Payout cancelled',
  };
}
