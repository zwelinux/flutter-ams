import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/src/app.dart';

void main() {
  testWidgets('splash screen renders first', (WidgetTester tester) async {
    await tester.pumpWidget(const AttendanceApp());

    expect(find.text('AMS Frontend'), findsOneWidget);
    expect(find.text('Staff and Admin Attendance'), findsOneWidget);
  });
}
