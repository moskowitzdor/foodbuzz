import 'package:flutter_test/flutter_test.dart';
import 'package:foodbuzz/src/models.dart';
import 'package:foodbuzz/src/services/business_logic.dart';

void main() {
  group('traffic insights', () {
    test('calculates baseline for matching weekday and hour', () {
      final baseline = baselineForWindow(
        history: const [
          OrderAggregate(
              weekday: 2, hour: 12, orderCount: 40, revenueCents: 100000),
          OrderAggregate(
              weekday: 2, hour: 12, orderCount: 50, revenueCents: 120000),
          OrderAggregate(
              weekday: 3, hour: 12, orderCount: 10, revenueCents: 20000),
        ],
        weekday: 2,
        hour: 12,
      );

      expect(baseline, 45);
    });

    test('calculates traffic drop and clamps negative drops', () {
      expect(calculateTrafficDrop(baseline: 50, current: 35),
          closeTo(0.30, 0.001));
      expect(calculateTrafficDrop(baseline: 50, current: 60), 0);
      expect(calculateTrafficDrop(baseline: 0, current: 20), 0);
    });
  });

  group('boost lifecycle', () {
    test('allows MVP lifecycle transitions', () {
      expect(
          canTransitionBoost(BoostStatus.draft, BoostStatus.preparing), isTrue);
      expect(canTransitionBoost(BoostStatus.preparing, BoostStatus.invitesSent),
          isTrue);
      expect(canTransitionBoost(BoostStatus.invitesSent, BoostStatus.live),
          isTrue);
      expect(
          canTransitionBoost(BoostStatus.live, BoostStatus.completed), isTrue);
    });

    test('blocks invalid lifecycle transitions', () {
      expect(
          canTransitionBoost(BoostStatus.completed, BoostStatus.live), isFalse);
      expect(canTransitionBoost(BoostStatus.cancelled, BoostStatus.preparing),
          isFalse);
      expect(canTransitionBoost(BoostStatus.draft, BoostStatus.completed),
          isFalse);
    });
  });

  group('creator matching', () {
    test('weights score according to MVP formula', () {
      final score = creatorMatchScore(
        contentSimilarity: 1,
        proximityScore: 0.5,
        engagementQuality: 0.75,
        followerQuality: 0.5,
        availability: 1,
        pastPerformance: 0,
      );

      expect(score, closeTo(0.70, 0.001));
    });

    test('gives nearby creators stronger proximity scores', () {
      expect(proximityScoreFromMiles(1), 1);
      expect(proximityScoreFromMiles(25), 0);
      expect(proximityScoreFromMiles(13), closeTo(0.5, 0.001));
    });

    test('finds keyword overlap between restaurant and creator signals', () {
      final score = keywordSimilarity(
        'California brunch coffee lunch',
        ['Bay Area brunch', 'coffee reels'],
      );

      expect(score, greaterThan(0));
    });
  });
}
