
import 'package:flutter_test/flutter_test.dart';
import 'package:fittrack/main.dart';

void main() {
  testWidgets('FitTrack app opens', (WidgetTester tester) async {
    await tester.pumpWidget(const FitTrackApp());

    expect(find.text('FitTrack'), findsWidgets);
  });
}
