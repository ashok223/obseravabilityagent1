import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lease_holder_verification/src/app/app.dart';

void main() {
  testWidgets('renders authentication entry screen', (WidgetTester tester) async {
    await tester.pumpWidget(const LeaseHolderVerificationApp());
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(find.text('Demo landlord'), findsOneWidget);
    expect(find.text('Demo tenant'), findsOneWidget);
  });
}
