import 'package:flutter_test/flutter_test.dart';
import 'package:kas_banjar/models/cash_transaction.dart';
import 'package:kas_banjar/models/kas_summaries.dart';
import 'package:kas_banjar/models/member.dart';
import 'package:kas_banjar/services/database_helper.dart';
import 'package:kas_banjar/services/kas_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper dbHelper;
  late KasRepository repo;

  setUp(() async {
    dbHelper = DatabaseHelper.forTesting(
      path: 'file:test_${DateTime.now().microsecondsSinceEpoch}?mode=memory',
    );
    repo = KasRepository(dbHelper: dbHelper);
    await dbHelper.database;
  });

  tearDown(() async {
    await dbHelper.close();
  });

  group('KasRepository - Member & Invoice Integrity', () {
    test('menambah anggota aktif otomatis membuat 1 tagihan tanpa duplikasi',
        () async {
      final now = DateTime(2026, 12, 10);
      final member = await repo.addMember(
        const Member(
          name: 'I Made Wirawan',
          address: 'Banjar Tengah',
          phone: '081234567890',
        ),
        currentPeriod: now,
      );

      // Panggil ensureMonthlyInvoices berulang kali tidak membuat tagihan ganda
      final inserted = await repo.ensureMonthlyInvoices(2026, 12);
      expect(inserted, 0);

      final invoices = await repo.getInvoicesForMember(member.id!);
      expect(invoices.length, 1);
      expect(invoices.first.invoice.amount, 20000);
    });

    test('anggota dengan riwayat tagihan tidak boleh dihapus permanen',
        () async {
      final member = await repo.addMember(
        const Member(
          name: 'Ni Luh Sari',
          address: 'Banjar Kaja',
          phone: '081298765432',
        ),
        currentPeriod: DateTime(2026, 12, 1),
      );

      expect(
        () => repo.deleteMember(member.id!),
        throwsA(isA<StateError>()),
      );

      final deactivated = await repo.deactivateMember(member.id!);
      expect(deactivated.isActive, false);
    });
  });

  group('KasRepository - Pembayaran Atomik & Saldo', () {
    test('pembayaran tagihan terlambat 3 bulan mencatat pemasukan Rp23.000',
        () async {
      final member = await repo.addMember(
        const Member(
          name: 'I Ketut Budi',
          address: 'Banjar Kelod',
          phone: '081211112222',
        ),
        currentPeriod: DateTime(2026, 9, 1),
      );

      final invoices = await repo.getInvoicesForMember(member.id!);
      final invoiceId = invoices.first.invoice.id!;

      final paid = await repo.payInvoice(
        invoiceId: invoiceId,
        paymentDate: DateTime(2026, 12, 8),
        note: 'Tunai',
      );

      expect(paid.status, InvoiceStatus.paid);
      expect(paid.totalDue, 23000);

      // Mencegah pembayaran ganda pada tagihan yang sudah lunas
      expect(
        () => repo.payInvoice(
          invoiceId: invoiceId,
          paymentDate: DateTime(2026, 12, 9),
        ),
        throwsA(isA<StateError>()),
      );

      final txs = await repo.getTransactions();
      expect(txs.length, 1);
      expect(txs.first.type, TransactionType.income);
      expect(txs.first.amount, 23000);
      expect(txs.first.invoiceId, invoiceId);
    });

    test('menghapus transaksi iuran mengembalikan status tagihan belum lunas',
        () async {
      final member = await repo.addMember(
        const Member(
          name: 'I Wayan Dana',
          address: 'Banjar Kangin',
          phone: '081355556666',
        ),
        currentPeriod: DateTime(2026, 12, 1),
      );

      final inv = (await repo.getInvoicesForMember(member.id!)).first;
      await repo.payInvoice(
        invoiceId: inv.invoice.id!,
        paymentDate: DateTime(2026, 12, 10),
      );

      final tx = (await repo.getTransactions()).first;
      await repo.deleteTransaction(tx.id!);

      final refreshed =
          await repo.getInvoiceBreakdownById(inv.invoice.id!);
      expect(refreshed!.invoice.isPaid, false);
    });

    test('perhitungan saldo awal, laporan bulanan, dan saldo berjalan',
        () async {
      await repo.saveInitialBalance(
        initialBalance: 1000000,
        effectiveDate: DateTime(2026, 11, 1),
      );

      await repo.addTransaction(
        CashTransaction(
          type: TransactionType.income,
          amount: 200000,
          date: DateTime(2026, 11, 15),
          category: 'Sumbangan',
          description: 'Sumbangan warga',
        ),
      );
      await repo.addTransaction(
        CashTransaction(
          type: TransactionType.expense,
          amount: 50000,
          date: DateTime(2026, 11, 20),
          category: 'Operasional',
          description: 'ATK banjar',
        ),
      );
      await repo.addTransaction(
        CashTransaction(
          type: TransactionType.expense,
          amount: 150000,
          date: DateTime(2026, 12, 5),
          category: 'Upacara',
          description: 'Perlengkapan upacara',
        ),
      );

      final novReport = await repo.getMonthlyReport(2026, 11);
      expect(novReport.openingBalance, 1000000);
      expect(novReport.totalIncome, 200000);
      expect(novReport.totalExpense, 50000);
      expect(novReport.closingBalance, 1150000);

      final decReport = await repo.getMonthlyReport(2026, 12);
      expect(decReport.openingBalance, 1150000);
      expect(decReport.totalIncome, 0);
      expect(decReport.totalExpense, 150000);
      expect(decReport.closingBalance, 1000000);
      expect(decReport.cashFlowHistory.length, 6);
      expect(decReport.cashFlowHistory.last.month, 12);
      expect(decReport.cashFlowHistory.last.expense, 150000);

      final dashboard = await repo.getDashboardSummary(
        now: DateTime(2026, 12, 15),
      );
      expect(dashboard.totalBalance, 1000000);
      expect(dashboard.isInitialBalanceConfigured, true);
    });

    test('daftar tunggakan diurutkan dari nominal terbesar', () async {
      final m1 = await repo.addMember(
        const Member(
          name: 'Anggota Satu',
          address: 'Banjar A',
          phone: '081111111111',
        ),
        currentPeriod: DateTime(2026, 12, 1),
      );
      final m2 = await repo.addMember(
        const Member(
          name: 'Anggota Dua',
          address: 'Banjar B',
          phone: '082222222222',
        ),
        currentPeriod: DateTime(2026, 10, 1),
      );
      await repo.ensureMonthlyInvoices(2026, 11);
      await repo.ensureMonthlyInvoices(2026, 12);

      final arrears = await repo.getArrearsSummaries(
        asOf: DateTime(2026, 12, 15),
      );
      expect(arrears.first.member.id, m2.id);
      expect(arrears.last.member.id, m1.id);
      expect(
        arrears.first.totalArrears > arrears.last.totalArrears,
        true,
      );
    });
  });
}
