
import 'package:flutter_test/flutter_test.dart';
import 'package:fittrack/main.dart';

void main() {
  testWidgets('FitTracker app opens', (WidgetTester tester) async {
    await tester.pumpWidget(const FitTrackerApp());

    expect(find.text('FitTracker'), findsWidgets);
  });
}
