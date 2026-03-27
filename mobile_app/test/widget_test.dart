import 'package:flutter_test/flutter_test.dart';

import 'package:supplysync_mobile/app.dart';

void main() {
  testWidgets('app opens on login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const SupplyChainPlusApp());

    expect(find.text('Staff Login'), findsOneWidget);
    expect(find.text('Continue to Dashboard'), findsOneWidget);
  });
}
