import 'package:flutter_test/flutter_test.dart';
import 'package:angkringan_van_java/main.dart';

void main() {
  testWidgets('shows secure setup screen when QA credentials are absent',
      (tester) async {
    await tester.pumpWidget(const AngkringanApp(configured: false));
    expect(find.text('Konfigurasi aplikasi belum tersedia'), findsOneWidget);
    expect(find.text('MASUK'), findsNothing);
  });

  test('inventory grouping follows the website category rule', () {
    expect(isBeverageCategory('minuman'), isTrue);
    expect(isBeverageCategory(' MINUMAN '), isTrue);
    expect(isBeverageCategory('makanan'), isFalse);
    expect(isBeverageCategory('gorengan'), isFalse);
    expect(isBeverageCategory(null), isFalse);
    expect(isBeverageCategory(''), isFalse);
  });
}
