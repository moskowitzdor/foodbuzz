import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodbuzz/src/app.dart';

void main() {
  testWidgets('shows Supabase auth form without demo role shortcuts',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FoodBuzzApp()));

    expect(find.text('Food Buzz'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Continue as restaurant'), findsNothing);
  });
}
