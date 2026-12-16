import 'package:flutter_test/flutter_test.dart';
import 'package:kas_banjar/main.dart';
import 'package:kas_banjar/providers/kas_provider.dart';
import 'package:kas_banjar/services/database_helper.dart';
import 'package:kas_banjar/services/kas_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('KasBanjarApp menampilkan navigasi utama dan Beranda',
      (WidgetTester tester) async {
    final dbHelper = DatabaseHelper.forTesting(
      path: 'file:widget_${DateTime.now().microsecondsSinceEpoch}?mode=memory',
    );
    final repo = KasRepository(dbHelper: dbHelper);
    final provider = KasProvider(repository: repo);

    await tester.runAsync(() async {
      await provider.initialize();
    });

    await tester.pumpWidget(KasBanjarApp(provider: provider));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Anggota'), findsOneWidget);
    expect(find.text('Keuangan'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Halo, Bendahara'), findsOneWidget);
    expect(find.text('Total Saldo Kas'), findsOneWidget);

    await tester.tap(find.text('Anggota'));
    await tester.pumpAndSettle();
    expect(find.text('Data Anggota'), findsOneWidget);

    await tester.tap(find.text('Keuangan'));
    await tester.pumpAndSettle();
    expect(find.text('Tagihan iuran, transaksi & tunggakan'), findsOneWidget);
    expect(find.text('Tagihan Iuran'), findsNWidgets(2));

    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan Keuangan'), findsOneWidget);

    await tester.runAsync(() async {
      await dbHelper.close();
    });
  });
}
