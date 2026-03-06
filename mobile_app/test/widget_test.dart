import 'package:flutter_test/flutter_test.dart';

import 'package:supplysync_mobile/app.dart';

void main() {
  testWidgets('app opens on login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MarketplaceApp());

    expect(find.text('Staff Login'), findsOneWidget);
    expect(find.text('Continue to Dashboard'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });
}
