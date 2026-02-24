import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('base biker UI renders', (WidgetTester tester) async {
    await tester.pumpWidget(const BikerApp());

    expect(find.text('Find riders. Build your crew.'), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.text('Upcoming Ride'), findsOneWidget);
  });
}
