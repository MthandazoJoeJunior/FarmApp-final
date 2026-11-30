import 'package:flutter_test/flutter_test.dart';

import 'package:plant_app/main.dart';
import 'package:plant_app/select_region/selectRegionAuto.dart';

void main() {
  testWidgets('App starts on the region selection screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(SelectYourRegion), findsOneWidget);
  });
}
