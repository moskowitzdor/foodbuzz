import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';

class BoostService {
  BoostService(this._client);

  final SupabaseClient? _client;

  bool get isConfigured => _client != null;

  Future<List<Boost>> fetchBoosts(String restaurantId) async {
    final rows = await _requireClient()
        .from('boosts')
        .select(
            'id, restaurant_id, objective, budget_cents, estimated_reach, status')
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false);

    return rows.map<Boost>((row) => _boostFromRow(row)).toList();
  }

  Future<List<Boost>> fetchAllBoostsForAdmin() async {
    final rows = await _requireClient()
        .from('boosts')
        .select(
          'id, restaurant_id, objective, budget_cents, estimated_reach, status, restaurants(id, name, cuisine, description, address)',
        )
        .order('created_at', ascending: false);

    return rows.map<Boost>((row) => _boostFromRow(row)).toList();
  }

  Future<Boost?> fetchBoost(String boostId) async {
    final row = await _requireClient()
        .from('boosts')
        .select(
            'id, restaurant_id, objective, budget_cents, estimated_reach, status')
        .eq('id', boostId)
        .maybeSingle();

    if (row == null) {
      return null;
    }
    return _boostFromRow(row);
  }

  Future<List<CreatorMatch>> fetchRecommendedCreators({
    required Restaurant restaurant,
    required Boost boost,
    int limit = 25,
  }) async {
    final rows = await _requireClient()
        .from('influencers')
        .select(
          'id, display_name, bio, food_interests, validation_status, engagement_quality, follower_quality, availability_score, past_campaign_performance',
        )
        .neq('validation_status', 'rejected')
        .limit(limit);

    final text =
        '${restaurant.cuisine} ${restaurant.description} ${boost.objective}';
    final matches = rows.map<CreatorMatch>((row) {
      final creator = _creatorFromRow(row);
      final content = _keywordSimilarity(text, [
        creator.bio,
        ...creator.foodInterests,
      ]);
      final score = _creatorScore(
        contentSimilarity: content,
        engagementQuality: creator.engagementQuality,
        followerQuality: creator.followerQuality,
        availability: creator.availabilityScore,
        pastPerformance: creator.pastPerformance,
      );
      return CreatorMatch(
        creator: creator,
        score: score,
        explanation: _creatorExplanation(creator, boost, content),
      );
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    return matches;
  }

  Future<int> sendTopCreatorInvites({
    required Restaurant restaurant,
    required Boost boost,
    int limit = 3,
  }) async {
    final matches = await fetchRecommendedCreators(
      restaurant: restaurant,
      boost: boost,
      limit: 25,
    );
    final topCreatorIds = matches
        .where((match) =>
            match.creator.validationStatus != ValidationStatus.rejected)
        .take(limit)
        .map((match) => match.creator.id)
        .toList();

    if (topCreatorIds.isEmpty) {
      throw StateError('No eligible creators found for this boost.');
    }

    await _requireClient().from('boost_invites').upsert(
          topCreatorIds
              .map(
                (creatorId) => {
                  'boost_id': boost.id,
                  'influencer_id': creatorId,
                  'status': _inviteStatusToDatabase(InviteStatus.pending),
                },
              )
              .toList(),
          onConflict: 'boost_id,influencer_id',
        );
    await updateBoostStatus(
      boostId: boost.id,
      status: BoostStatus.invitesSent,
      allowNonLinear: true,
    );
    return topCreatorIds.length;
  }

  Future<List<BoostInvite>> fetchBoostInvites(String boostId) async {
    final rows = await _requireClient()
        .from('boost_invites')
        .select(
          'id, boost_id, influencer_id, status, post_url, influencers(id, display_name, bio, food_interests, validation_status, engagement_quality, follower_quality, availability_score, past_campaign_performance)',
        )
        .eq('boost_id', boostId)
        .order('created_at', ascending: false);

    return rows.map<BoostInvite>((row) => _inviteFromRow(row)).toList();
  }

  Future<CampaignTransaction?> fetchCampaignTransaction(String boostId) async {
    final row = await _requireClient()
        .from('transactions')
        .select(
          'id, boost_id, amount_cents, currency, status',
        )
        .eq('boost_id', boostId)
        .maybeSingle();

    if (row == null) {
      return null;
    }
    return _transactionFromRow(row);
  }

  Future<CampaignTransaction> authorizeCampaignPayment({
    required Boost boost,
  }) async {
    final existing = await fetchCampaignTransaction(boost.id);
    final payload = {
      'boost_id': boost.id,
      'amount_cents': boost.budgetCents,
      'currency': 'usd',
      'status': _transactionStatusToDatabase(TransactionStatus.authorized),
      'stripe_checkout_session_id': 'mock_checkout_${boost.id}',
      'stripe_payment_intent_id': 'mock_payment_intent_${boost.id}',
    };

    final row = existing == null
        ? await _requireClient()
            .from('transactions')
            .insert(payload)
            .select(
              'id, boost_id, amount_cents, currency, status',
            )
            .single()
        : await _requireClient()
            .from('transactions')
            .update({
              'amount_cents': boost.budgetCents,
              'currency': 'usd',
              'status': _transactionStatusToDatabase(
                TransactionStatus.authorized,
              ),
              'stripe_checkout_session_id': 'mock_checkout_${boost.id}',
              'stripe_payment_intent_id': 'mock_payment_intent_${boost.id}',
            })
            .eq('id', existing.id)
            .select(
              'id, boost_id, amount_cents, currency, status',
            )
            .single();

    return _transactionFromRow(row);
  }

  Future<List<BoostInvite>> fetchSubmittedInvitesForAdmin() async {
    final rows = await _requireClient()
        .from('boost_invites')
        .select(
          'id, boost_id, influencer_id, status, post_url, influencers(id, display_name, bio, food_interests, validation_status, engagement_quality, follower_quality, availability_score, past_campaign_performance), boosts(id, restaurant_id, objective, budget_cents, estimated_reach, status, restaurants(id, name, cuisine, description, address))',
        )
        .inFilter('status', ['post_submitted', 'verified']).order('created_at',
            ascending: false);

    return rows.map<BoostInvite>((row) => _inviteFromRow(row)).toList();
  }

  Future<void> sendInvite({
    required String boostId,
    required String creatorId,
  }) async {
    await _requireClient().from('boost_invites').upsert({
      'boost_id': boostId,
      'influencer_id': creatorId,
      'status': _inviteStatusToDatabase(InviteStatus.pending),
    }, onConflict: 'boost_id,influencer_id');
    await updateBoostStatus(
      boostId: boostId,
      status: BoostStatus.invitesSent,
      allowNonLinear: true,
    );
  }

  Future<void> updateBoostStatus({
    required String boostId,
    required BoostStatus status,
    bool allowNonLinear = false,
  }) async {
    final current = await fetchBoost(boostId);
    if (current == null) {
      throw StateError('Boost not found.');
    }
    if (!allowNonLinear && !_canTransitionBoost(current.status, status)) {
      throw StateError(
        'Cannot move boost from ${current.status.name} to ${status.name}.',
      );
    }
    await _requireClient()
        .from('boosts')
        .update({'status': _statusToDatabase(status)}).eq('id', boostId);
  }

  Future<void> markPromotionLive(String boostId) async {
    await updateBoostStatus(
      boostId: boostId,
      status: BoostStatus.live,
      allowNonLinear: true,
    );
  }

  Future<void> cancelPromotion(String boostId) async {
    await updateBoostStatus(
      boostId: boostId,
      status: BoostStatus.cancelled,
      allowNonLinear: true,
    );
  }

  Future<void> concludePromotion(String boostId) async {
    await updateBoostStatus(
      boostId: boostId,
      status: BoostStatus.completed,
      allowNonLinear: true,
    );
    final transaction = await fetchCampaignTransaction(boostId);
    if (transaction?.status == TransactionStatus.authorized) {
      await _requireClient().from('transactions').update({
        'status': _transactionStatusToDatabase(TransactionStatus.captured),
      }).eq('id', transaction!.id);
    }
  }

  Future<List<BoostInvite>> fetchCreatorInvites(String creatorId) async {
    final rows = await _requireClient().rpc(
      'fetch_creator_invites_for_current_user',
      params: {'target_creator_id': creatorId},
    );

    return rows.map<BoostInvite>((row) => _creatorInviteFromRpc(row)).toList();
  }

  Future<void> updateInviteStatus({
    required String inviteId,
    required InviteStatus status,
    String? postUrl,
  }) async {
    final payload = <String, dynamic>{
      'status': _inviteStatusToDatabase(status),
      'responded_at': DateTime.now().toIso8601String(),
    };
    if (postUrl != null) {
      payload['post_url'] = postUrl;
    }
    await _requireClient()
        .from('boost_invites')
        .update(payload)
        .eq('id', inviteId);
  }

  Future<void> approveCreatorSubmission(String inviteId) async {
    await _requireClient().rpc(
      'approve_creator_submission',
      params: {'target_invite_id': inviteId},
    );
  }

  Future<Boost> createBoost({
    required String restaurantId,
    required BoostCreationInput input,
  }) async {
    final objective = input.objective.trim();
    final estimatedReach = _estimateReach(input.budgetCents);
    final row = await _requireClient()
        .from('boosts')
        .insert({
          'restaurant_id': restaurantId,
          'objective': objective,
          'budget_cents': input.budgetCents,
          'estimated_reach': estimatedReach,
          'status': _statusToDatabase(BoostStatus.draft),
        })
        .select(
            'id, restaurant_id, objective, budget_cents, estimated_reach, status')
        .single();

    return _boostFromRow(row);
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    return client;
  }

  Boost _boostFromRow(Map<String, dynamic> row) {
    final restaurantRow = row['restaurants'] as Map<String, dynamic>?;
    return Boost(
      id: row['id'] as String,
      restaurantId: row['restaurant_id'] as String,
      objective: row['objective'] as String? ?? '',
      budgetCents: row['budget_cents'] as int? ?? 0,
      estimatedReach: row['estimated_reach'] as int? ?? 0,
      status: _statusFromDatabase(row['status'] as String?),
      restaurant:
          restaurantRow == null ? null : _restaurantFromRow(restaurantRow),
    );
  }

  Creator _creatorFromRow(Map<String, dynamic> row) {
    final interests = (row['food_interests'] as List<dynamic>? ?? const [])
        .map((value) => value.toString())
        .toList();
    return Creator(
      id: row['id'] as String,
      name: row['display_name'] as String? ?? '',
      bio: row['bio'] as String? ?? '',
      latitude: 37.7749,
      longitude: -122.4194,
      foodInterests: interests,
      availabilityScore: _numeric(row['availability_score']),
      engagementQuality: _numeric(row['engagement_quality']),
      followerQuality: _numeric(row['follower_quality']),
      pastPerformance: _numeric(row['past_campaign_performance']),
      validationStatus: _validationStatus(row['validation_status'] as String?),
      followers: 0,
    );
  }

  BoostInvite _inviteFromRow(Map<String, dynamic> row) {
    final boostRow = row['boosts'] as Map<String, dynamic>?;
    final creatorRow = row['influencers'] as Map<String, dynamic>?;
    final restaurantRow = boostRow?['restaurants'] as Map<String, dynamic>?;
    final boost = boostRow == null ? null : _boostFromRow(boostRow);
    final restaurant =
        restaurantRow == null ? null : _restaurantFromRow(restaurantRow);

    return BoostInvite(
      id: row['id'] as String,
      boostId: row['boost_id'] as String,
      creatorId: row['influencer_id'] as String,
      status: _inviteStatusFromDatabase(row['status'] as String?),
      boost: boost,
      restaurant: restaurant,
      creator: creatorRow == null ? null : _creatorFromRow(creatorRow),
      postUrl: row['post_url'] as String?,
    );
  }

  BoostInvite _creatorInviteFromRpc(Map<String, dynamic> row) {
    final restaurant = Restaurant(
      id: row['restaurant_id'] as String,
      name: row['restaurant_name'] as String? ?? '',
      cuisine: row['restaurant_cuisine'] as String? ?? '',
      description: row['restaurant_description'] as String? ?? '',
      address: row['restaurant_address'] as String? ?? '',
      latitude: 37.7749,
      longitude: -122.4194,
      squareConnected: false,
    );
    final boost = Boost(
      id: row['boost_id'] as String,
      restaurantId: restaurant.id,
      objective: row['boost_objective'] as String? ?? '',
      budgetCents: row['boost_budget_cents'] as int? ?? 0,
      estimatedReach: row['boost_estimated_reach'] as int? ?? 0,
      status: _statusFromDatabase(row['boost_status'] as String?),
      restaurant: restaurant,
    );

    return BoostInvite(
      id: row['invite_id'] as String,
      boostId: row['boost_id'] as String,
      creatorId: row['influencer_id'] as String,
      status: _inviteStatusFromDatabase(row['invite_status'] as String?),
      boost: boost,
      restaurant: restaurant,
      postUrl: row['post_url'] as String?,
    );
  }

  CampaignTransaction _transactionFromRow(Map<String, dynamic> row) {
    return CampaignTransaction(
      id: row['id'] as String,
      boostId: row['boost_id'] as String,
      amountCents: row['amount_cents'] as int? ?? 0,
      currency: row['currency'] as String? ?? 'usd',
      status: _transactionStatusFromDatabase(row['status'] as String?),
    );
  }

  Restaurant _restaurantFromRow(Map<String, dynamic> row) {
    return Restaurant(
      id: row['id'] as String,
      name: row['name'] as String? ?? '',
      cuisine: row['cuisine'] as String? ?? '',
      description: row['description'] as String? ?? '',
      address: row['address'] as String? ?? '',
      latitude: 37.7749,
      longitude: -122.4194,
      squareConnected: false,
    );
  }

  int _estimateReach(int budgetCents) {
    return (budgetCents / 100 * 95).round();
  }

  BoostStatus _statusFromDatabase(String? value) {
    return switch (value) {
      'draft' => BoostStatus.draft,
      'preparing' => BoostStatus.preparing,
      'invites_sent' => BoostStatus.invitesSent,
      'live' => BoostStatus.live,
      'completed' => BoostStatus.completed,
      'cancelled' => BoostStatus.cancelled,
      _ => BoostStatus.draft,
    };
  }

  InviteStatus _inviteStatusFromDatabase(String? value) {
    return switch (value) {
      'pending' => InviteStatus.pending,
      'accepted' => InviteStatus.accepted,
      'rejected' => InviteStatus.rejected,
      'post_submitted' => InviteStatus.postSubmitted,
      'verified' => InviteStatus.verified,
      _ => InviteStatus.pending,
    };
  }

  String _statusToDatabase(BoostStatus status) {
    return switch (status) {
      BoostStatus.draft => 'draft',
      BoostStatus.preparing => 'preparing',
      BoostStatus.invitesSent => 'invites_sent',
      BoostStatus.live => 'live',
      BoostStatus.completed => 'completed',
      BoostStatus.cancelled => 'cancelled',
    };
  }

  String _inviteStatusToDatabase(InviteStatus status) {
    return switch (status) {
      InviteStatus.pending => 'pending',
      InviteStatus.accepted => 'accepted',
      InviteStatus.rejected => 'rejected',
      InviteStatus.postSubmitted => 'post_submitted',
      InviteStatus.verified => 'verified',
    };
  }

  TransactionStatus _transactionStatusFromDatabase(String? value) {
    return switch (value) {
      'authorized' => TransactionStatus.authorized,
      'captured' => TransactionStatus.captured,
      'cancelled' => TransactionStatus.cancelled,
      _ => TransactionStatus.pendingAuthorization,
    };
  }

  String _transactionStatusToDatabase(TransactionStatus status) {
    return switch (status) {
      TransactionStatus.pendingAuthorization => 'pending_authorization',
      TransactionStatus.authorized => 'authorized',
      TransactionStatus.captured => 'captured',
      TransactionStatus.cancelled => 'cancelled',
    };
  }

  bool _canTransitionBoost(BoostStatus from, BoostStatus to) {
    const allowed = {
      BoostStatus.draft: {BoostStatus.preparing, BoostStatus.cancelled},
      BoostStatus.preparing: {BoostStatus.invitesSent, BoostStatus.cancelled},
      BoostStatus.invitesSent: {BoostStatus.live, BoostStatus.cancelled},
      BoostStatus.live: {BoostStatus.completed, BoostStatus.cancelled},
      BoostStatus.completed: <BoostStatus>{},
      BoostStatus.cancelled: <BoostStatus>{},
    };
    return allowed[from]!.contains(to);
  }

  ValidationStatus _validationStatus(String? value) {
    return ValidationStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => ValidationStatus.pending,
    );
  }

  double _numeric(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _keywordSimilarity(String target, List<String> candidateSignals) {
    final targetTokens = _tokens(target);
    final candidateTokens = candidateSignals.expand(_tokens).toSet();
    if (targetTokens.isEmpty || candidateTokens.isEmpty) {
      return 0;
    }
    return targetTokens.intersection(candidateTokens).length /
        targetTokens.union(candidateTokens).length;
  }

  Set<String> _tokens(String value) {
    return value
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((token) => token.length > 2)
        .toSet();
  }

  double _creatorScore({
    required double contentSimilarity,
    required double engagementQuality,
    required double followerQuality,
    required double availability,
    required double pastPerformance,
  }) {
    double normalize(double value) => value.clamp(0, 1);
    return normalize(contentSimilarity) * 0.30 +
        0.20 +
        normalize(engagementQuality) * 0.20 +
        normalize(followerQuality) * 0.10 +
        normalize(availability) * 0.10 +
        normalize(pastPerformance) * 0.10;
  }

  String _creatorExplanation(
      Creator creator, Boost boost, double contentScore) {
    final interests = creator.foodInterests.take(3).join(', ');
    final fit = contentScore > 0 ? 'content overlap' : 'local food profile';
    return '${creator.name} has $fit for "${boost.objective}"${interests.isEmpty ? '' : ' across $interests'}.';
  }
}
