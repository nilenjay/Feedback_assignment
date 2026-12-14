import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_test_harness.dart';
import 'support/fake_auth_repository.dart';

void main() {
  testWidgets('authenticated launch opens the feedback workflow', (
    WidgetTester tester,
  ) async {
    await pumpFeedbackFlow(tester, initialUser: sampleUser);

    expect(find.text('FeedbackFlow'), findsOneWidget);
    expect(find.text('Tell us about yourself'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.byKey(const Key('user-name-field')), findsOneWidget);
    expect(find.byKey(const Key('export-button')), findsOneWidget);
  });
}
