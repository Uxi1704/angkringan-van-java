import 'package:flutter_test/flutter_test.dart';
import 'package:angkringan_van_java/main.dart';

void main() {
  testWidgets('shows QA configuration screen when credentials are absent',
      (tester) async {
    await tester.pumpWidget(const AngkringanApp(configured: false));
    expect(find.text('Aplikasi sedang disiapkan'), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);
  });
}
