import 'dart:math';

import '../models.dart';

double calculateTrafficDrop({
  required double baseline,
  required int current,
}) {
  if (baseline <= 0) {
    return 0;
  }
  return ((baseline - current) / baseline).clamp(0, 1);
}

double baselineForWindow({
  required List<OrderAggregate> history,
  required int weekday,
  required int hour,
}) {
  final comparable = history
      .where(
          (aggregate) => aggregate.weekday == weekday && aggregate.hour == hour)
      .toList();
  if (comparable.isEmpty) {
    return 0;
  }
  final total = comparable.fold<int>(0, (sum, item) => sum + item.orderCount);
  return total / comparable.length;
}

TrafficInsight buildTrafficInsight({
  required List<OrderAggregate> history,
  required int weekday,
  required int hour,
  required int currentOrders,
}) {
  final baseline = baselineForWindow(
    history: history,
    weekday: weekday,
    hour: hour,
  );
  final drop = calculateTrafficDrop(baseline: baseline, current: currentOrders);
  final percent = (drop * 100).round();
  return TrafficInsight(
    title: percent > 0
        ? 'Orders are trending $percent% below the usual window.'
        : 'Orders are on pace for this window.',
    baselineOrders: baseline,
    currentOrders: currentOrders,
    dropRatio: drop,
  );
}

bool canTransitionBoost(BoostStatus from, BoostStatus to) {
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

double creatorMatchScore({
  required double contentSimilarity,
  required double proximityScore,
  required double engagementQuality,
  required double followerQuality,
  required double availability,
  required double pastPerformance,
}) {
  double normalize(double value) => value.clamp(0, 1);
  return normalize(contentSimilarity) * 0.30 +
      normalize(proximityScore) * 0.20 +
      normalize(engagementQuality) * 0.20 +
      normalize(followerQuality) * 0.10 +
      normalize(availability) * 0.10 +
      normalize(pastPerformance) * 0.10;
}

double distanceMiles({
  required double lat1,
  required double lon1,
  required double lat2,
  required double lon2,
}) {
  const earthRadiusMiles = 3958.8;
  final dLat = _toRadians(lat2 - lat1);
  final dLon = _toRadians(lon2 - lon1);
  final a = pow(sin(dLat / 2), 2) +
      cos(_toRadians(lat1)) * cos(_toRadians(lat2)) * pow(sin(dLon / 2), 2);
  return earthRadiusMiles * 2 * atan2(sqrt(a), sqrt(1 - a));
}

double proximityScoreFromMiles(double miles) {
  if (miles <= 1) {
    return 1;
  }
  if (miles >= 25) {
    return 0;
  }
  return 1 - ((miles - 1) / 24);
}

double keywordSimilarity(String restaurantText, List<String> creatorKeywords) {
  final tokens = restaurantText
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((token) => token.length > 2)
      .toSet();
  if (tokens.isEmpty || creatorKeywords.isEmpty) {
    return 0;
  }
  final creatorTokens = creatorKeywords
      .expand((keyword) => keyword.toLowerCase().split(RegExp(r'[^a-z0-9]+')))
      .where((token) => token.length > 2)
      .toSet();
  final overlap = tokens.intersection(creatorTokens).length;
  return (overlap / max(tokens.length, creatorTokens.length)).clamp(0, 1);
}

double _toRadians(double degrees) => degrees * pi / 180;
