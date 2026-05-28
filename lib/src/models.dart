enum UserRole { restaurant, creator, admin }

enum BoostStatus { draft, preparing, invitesSent, live, completed, cancelled }

enum InviteStatus { pending, accepted, rejected, postSubmitted, verified }

enum ValidationStatus { pending, approved, rejected }

enum TransactionStatus { pendingAuthorization, authorized, captured, cancelled }

enum PayoutStatus { pending, paid, cancelled }

class AppSession {
  const AppSession({
    required this.userId,
    required this.email,
    required this.role,
  });

  final String userId;
  final String email;
  final UserRole role;
}

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.cuisine,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.squareConnected,
  });

  final String id;
  final String name;
  final String cuisine;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final bool squareConnected;
}

class RestaurantOnboardingInput {
  const RestaurantOnboardingInput({
    required this.name,
    required this.cuisine,
    required this.description,
    required this.address,
    required this.socialLink,
  });

  final String name;
  final String cuisine;
  final String description;
  final String address;
  final String socialLink;
}

class Creator {
  const Creator({
    required this.id,
    required this.name,
    required this.bio,
    required this.latitude,
    required this.longitude,
    required this.foodInterests,
    required this.availabilityScore,
    required this.engagementQuality,
    required this.followerQuality,
    required this.pastPerformance,
    required this.validationStatus,
    required this.followers,
  });

  final String id;
  final String name;
  final String bio;
  final double latitude;
  final double longitude;
  final List<String> foodInterests;
  final double availabilityScore;
  final double engagementQuality;
  final double followerQuality;
  final double pastPerformance;
  final ValidationStatus validationStatus;
  final int followers;
}

class CreatorOnboardingInput {
  const CreatorOnboardingInput({
    required this.displayName,
    required this.bio,
    required this.locationLabel,
    required this.foodInterests,
    required this.contentNiches,
  });

  final String displayName;
  final String bio;
  final String locationLabel;
  final List<String> foodInterests;
  final List<String> contentNiches;
}

class Boost {
  const Boost({
    required this.id,
    required this.restaurantId,
    required this.objective,
    required this.budgetCents,
    required this.estimatedReach,
    required this.status,
    this.restaurant,
  });

  final String id;
  final String restaurantId;
  final String objective;
  final int budgetCents;
  final int estimatedReach;
  final BoostStatus status;
  final Restaurant? restaurant;

  Boost copyWith({BoostStatus? status}) {
    return Boost(
      id: id,
      restaurantId: restaurantId,
      objective: objective,
      budgetCents: budgetCents,
      estimatedReach: estimatedReach,
      status: status ?? this.status,
      restaurant: restaurant,
    );
  }
}

class BoostCreationInput {
  const BoostCreationInput({
    required this.objective,
    required this.budgetCents,
  });

  final String objective;
  final int budgetCents;
}

class BoostInvite {
  const BoostInvite({
    required this.id,
    required this.boostId,
    required this.creatorId,
    required this.status,
    this.boost,
    this.restaurant,
    this.creator,
    this.postUrl,
  });

  final String id;
  final String boostId;
  final String creatorId;
  final InviteStatus status;
  final Boost? boost;
  final Restaurant? restaurant;
  final Creator? creator;
  final String? postUrl;

  BoostInvite copyWith({
    InviteStatus? status,
    Boost? boost,
    Restaurant? restaurant,
    Creator? creator,
    String? postUrl,
  }) {
    return BoostInvite(
      id: id,
      boostId: boostId,
      creatorId: creatorId,
      status: status ?? this.status,
      boost: boost ?? this.boost,
      restaurant: restaurant ?? this.restaurant,
      creator: creator ?? this.creator,
      postUrl: postUrl ?? this.postUrl,
    );
  }
}

class CampaignTransaction {
  const CampaignTransaction({
    required this.id,
    required this.boostId,
    required this.amountCents,
    required this.currency,
    required this.status,
  });

  final String id;
  final String boostId;
  final int amountCents;
  final String currency;
  final TransactionStatus status;
}

class CreatorPayout {
  const CreatorPayout({
    required this.id,
    required this.boostInviteId,
    required this.amountCents,
    required this.status,
  });

  final String id;
  final String boostInviteId;
  final int amountCents;
  final PayoutStatus status;
}

class OrderAggregate {
  const OrderAggregate({
    required this.weekday,
    required this.hour,
    required this.orderCount,
    required this.revenueCents,
  });

  final int weekday;
  final int hour;
  final int orderCount;
  final int revenueCents;
}

class TrafficInsight {
  const TrafficInsight({
    required this.title,
    required this.baselineOrders,
    required this.currentOrders,
    required this.dropRatio,
  });

  final String title;
  final double baselineOrders;
  final int currentOrders;
  final double dropRatio;
}

class CreatorMatch {
  const CreatorMatch({
    required this.creator,
    required this.score,
    required this.explanation,
  });

  final Creator creator;
  final double score;
  final String explanation;
}
