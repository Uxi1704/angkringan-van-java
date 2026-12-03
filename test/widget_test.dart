import 'package:flutter_test/flutter_test.dart';
import 'package:angkringan_van_java/main.dart';

void main() {
  testWidgets('shows secure setup screen when QA credentials are absent',
      (tester) async {
    await tester.pumpWidget(const AngkringanApp(configured: false));
    expect(find.text('Konfigurasi aplikasi belum tersedia'), findsOneWidget);
    expect(find.text('MASUK'), findsNothing);
  });
}
