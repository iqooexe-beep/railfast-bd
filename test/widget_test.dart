
import 'package:flutter_test/flutter_test.dart';
import 'package:railfast_bd/main.dart';

void main() {
  testWidgets('RailFast BD opens successfully', (tester) async {
    await tester.pumpWidget(const RailFastApp());

    expect(find.text('RailFast BD'), findsOneWidget);
    expect(find.text('Plan a journey'), findsOneWidget);
  });
}
