import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';

class ProfileService {
  ProfileService(this._client);

  final SupabaseClient? _client;

  bool get isConfigured => _client != null;

  Future<Restaurant?> fetchRestaurant(String ownerId) async {
    final client = _requireClient();
    final row = await client
        .from('restaurants')
        .select('id, name, cuisine, description, address')
        .eq('owner_id', ownerId)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return _restaurantFromRow(row);
  }

  Future<Creator?> fetchCreator(String userId) async {
    final client = _requireClient();
    final row = await client
        .from('influencers')
        .select(
          'id, display_name, bio, food_interests, validation_status, engagement_quality, follower_quality, availability_score, past_campaign_performance',
        )
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return _creatorFromRow(row);
  }

  Future<List<Creator>> fetchCreatorsForAdmin() async {
    final rows = await _requireClient()
        .from('influencers')
        .select(
          'id, display_name, bio, food_interests, validation_status, engagement_quality, follower_quality, availability_score, past_campaign_performance',
        )
        .order('created_at', ascending: false);

    return rows.map<Creator>((row) => _creatorFromRow(row)).toList();
  }

  Future<void> updateCreatorValidationStatus({
    required String creatorId,
    required ValidationStatus status,
  }) async {
    await _requireClient()
        .from('influencers')
        .update({'validation_status': status.name}).eq('id', creatorId);
  }

  Future<Restaurant> createRestaurant({
    required String ownerId,
    required RestaurantOnboardingInput input,
  }) async {
    final client = _requireClient();
    final row = await client
        .from('restaurants')
        .insert({
          'owner_id': ownerId,
          'name': input.name.trim(),
          'cuisine': input.cuisine.trim(),
          'description': input.description.trim(),
          'address': input.address.trim(),
          'social_links': input.socialLink.trim().isEmpty
              ? <String, dynamic>{}
              : {'primary': input.socialLink.trim()},
        })
        .select('id, name, cuisine, description, address')
        .single();
    await _markOnboardingComplete(ownerId);
    return _restaurantFromRow(row);
  }

  Future<Creator> createCreator({
    required String userId,
    required CreatorOnboardingInput input,
  }) async {
    final client = _requireClient();
    final row = await client
        .from('influencers')
        .insert({
          'user_id': userId,
          'display_name': input.displayName.trim(),
          'bio': input.bio.trim(),
          'food_interests': input.foodInterests,
          'content_niches': input.contentNiches,
          'posting_availability': {
            'location_label': input.locationLabel.trim(),
          },
        })
        .select(
          'id, display_name, bio, food_interests, validation_status, engagement_quality, follower_quality, availability_score, past_campaign_performance',
        )
        .single();
    await _markOnboardingComplete(userId);
    return _creatorFromRow(row);
  }

  Future<void> _markOnboardingComplete(String userId) async {
    await _requireClient()
        .from('users')
        .update({'onboarding_complete': true}).eq('id', userId);
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    return client;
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

  double _numeric(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  ValidationStatus _validationStatus(String? value) {
    return ValidationStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => ValidationStatus.pending,
    );
  }
}
