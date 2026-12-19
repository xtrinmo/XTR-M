import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xtrm/main.dart';

void main() {
  testWidgets('splash screen shows the XTR-M branding', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    expect(find.text('X T R - M'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
