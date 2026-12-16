import 'package:sqflite/sqflite.dart';

import '../models/cash_setting.dart';
import '../models/cash_transaction.dart';
import '../models/invoice.dart';
import '../models/kas_summaries.dart';
import '../models/member.dart';
import 'database_helper.dart';
import 'fee_calculator.dart';
import 'formatters.dart';

class KasRepository {
  final DatabaseHelper _dbHelper;

  KasRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<Database> get _db => _dbHelper.database;

  // ---------------------------------------------------------------------------
  // ANGGOTA (CRUD)
  // ---------------------------------------------------------------------------

  Future<List<Member>> getMembers({String? query, bool? isActive}) async {
    final db = await _db;
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (isActive != null) {
      whereParts.add('is_active = ?');
      whereArgs.add(isActive ? 1 : 0);
    }
    if (query != null && query.trim().isNotEmpty) {
      whereParts.add('LOWER(name) LIKE ?');
      whereArgs.add('%${query.trim().toLowerCase()}%');
    }

    final maps = await db.query(
      'members',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'is_active DESC, name COLLATE NOCASE ASC',
    );
    return maps.map(Member.fromMap).toList();
  }

  Future<Member?> getMemberById(int id) async {
    final db = await _db;
    final maps = await db.query(
      'members',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Member.fromMap(maps.first);
  }

  Future<bool> hasMemberInvoices(int memberId) async {
    final db = await _db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM invoices WHERE member_id = ?',
        [memberId],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<Member> addMember(Member member, {DateTime? currentPeriod}) async {
    _validateMember(member);
    final db = await _db;
    final period = currentPeriod ?? DateTime.now();

    return db.transaction((txn) async {
      final id = await txn.insert('members', member.toMap()..remove('id'));
      final created = member.copyWith(id: id);

      if (created.isActive) {
        await txn.insert(
          'invoices',
          Invoice(
            memberId: id,
            year: period.year,
            month: period.month,
            amount: FeeCalculator.monthlyFee,
          ).toMap()
            ..remove('id'),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      return created;
    });
  }

  Future<Member> updateMember(Member member) async {
    if (member.id == null) {
      throw ArgumentError('ID anggota tidak boleh kosong saat memperbarui.');
    }
    _validateMember(member);
    final db = await _db;
    await db.update(
      'members',
      member.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [member.id],
    );
    return member;
  }

  /// Menghapus anggota jika belum memiliki riwayat tagihan.
  /// Jika sudah memiliki tagihan, lempar error agar integritas data terjaga
  /// (UI mengarahkan ke penonaktifan anggota).
  Future<void> deleteMember(int memberId) async {
    final hasInvoices = await hasMemberInvoices(memberId);
    if (hasInvoices) {
      throw StateError(
        'Anggota memiliki riwayat tagihan dan tidak dapat dihapus permanen. '
        'Nonaktifkan anggota agar riwayat keuangan tetap terjaga.',
      );
    }
    final db = await _db;
    await db.delete('members', where: 'id = ?', whereArgs: [memberId]);
  }

  Future<Member> deactivateMember(int memberId) async {
    final member = await getMemberById(memberId);
    if (member == null) {
      throw StateError('Anggota tidak ditemukan.');
    }
    return updateMember(member.copyWith(isActive: false));
  }

  void _validateMember(Member member) {
    if (member.name.trim().isEmpty) {
      throw ArgumentError('Nama lengkap wajib diisi.');
    }
    if (member.address.trim().isEmpty) {
      throw ArgumentError('Alamat wajib diisi.');
    }
    final digits = member.phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9 || digits.length > 15) {
      throw ArgumentError('Nomor HP harus berupa angka yang valid (9-15 digit).');
    }
  }

  // ---------------------------------------------------------------------------
  // TAGIHAN IURAN & TUNGGAKAN
  // ---------------------------------------------------------------------------

  /// Membuat tagihan bulanan secara idempoten untuk semua anggota aktif.
  /// Indeks unik (member_id, year, month) mencegah tagihan ganda.
  Future<int> ensureMonthlyInvoices(int year, int month) async {
    final db = await _db;
    return db.transaction((txn) async {
      final activeMaps = await txn.query(
        'members',
        where: 'is_active = 1',
      );
      int inserted = 0;
      for (final m in activeMaps) {
        final member = Member.fromMap(m);
        final rowId = await txn.insert(
          'invoices',
          Invoice(
            memberId: member.id!,
            year: year,
            month: month,
            amount: FeeCalculator.monthlyFee,
          ).toMap()
            ..remove('id'),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        if (rowId > 0) inserted++;
      }
      return inserted;
    });
  }

  Future<List<InvoiceBreakdown>> getInvoicesForPeriod(
    int year,
    int month, {
    DateTime? asOf,
  }) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT i.*, m.name AS m_name, m.address AS m_address,
             m.phone AS m_phone, m.is_active AS m_is_active
      FROM invoices i
      INNER JOIN members m ON m.id = i.member_id
      WHERE i.year = ? AND i.month = ?
      ORDER BY (i.paid_at IS NOT NULL) ASC, m.name COLLATE NOCASE ASC
    ''', [year, month]);

    return rows.map((row) => _rowToBreakdown(row, asOf: asOf)).toList();
  }

  Future<List<InvoiceBreakdown>> getInvoicesForMember(
    int memberId, {
    DateTime? asOf,
  }) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT i.*, m.name AS m_name, m.address AS m_address,
             m.phone AS m_phone, m.is_active AS m_is_active
      FROM invoices i
      INNER JOIN members m ON m.id = i.member_id
      WHERE i.member_id = ?
      ORDER BY i.year DESC, i.month DESC
    ''', [memberId]);

    return rows.map((row) => _rowToBreakdown(row, asOf: asOf)).toList();
  }

  Future<InvoiceBreakdown?> getInvoiceBreakdownById(
    int invoiceId, {
    DateTime? asOf,
  }) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT i.*, m.name AS m_name, m.address AS m_address,
             m.phone AS m_phone, m.is_active AS m_is_active
      FROM invoices i
      INNER JOIN members m ON m.id = i.member_id
      WHERE i.id = ?
      LIMIT 1
    ''', [invoiceId]);

    if (rows.isEmpty) return null;
    return _rowToBreakdown(rows.first, asOf: asOf);
  }

  Future<List<MemberArrearsSummary>> getArrearsSummaries({
    DateTime? asOf,
  }) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT i.*, m.name AS m_name, m.address AS m_address,
             m.phone AS m_phone, m.is_active AS m_is_active
      FROM invoices i
      INNER JOIN members m ON m.id = i.member_id
      WHERE i.paid_at IS NULL
      ORDER BY i.year ASC, i.month ASC
    ''');

    final grouped = <int, List<InvoiceBreakdown>>{};
    for (final row in rows) {
      final breakdown = _rowToBreakdown(row, asOf: asOf);
      grouped.putIfAbsent(breakdown.member.id!, () => []).add(breakdown);
    }

    final summaries = grouped.values.map((list) {
      final totalArrears = list.fold<int>(0, (sum, item) => sum + item.totalDue);
      final hasLate = list.any((item) => item.status == InvoiceStatus.late);
      return MemberArrearsSummary(
        member: list.first.member,
        unpaidInvoices: list,
        totalArrears: totalArrears,
        hasLate: hasLate,
      );
    }).toList();

    summaries.sort((a, b) => b.totalArrears.compareTo(a.totalArrears));
    return summaries;
  }

  InvoiceBreakdown _rowToBreakdown(Map<String, dynamic> row, {DateTime? asOf}) {
    final invoice = Invoice.fromMap(row);
    final member = Member(
      id: invoice.memberId,
      name: row['m_name'] as String,
      address: row['m_address'] as String,
      phone: row['m_phone'] as String,
      isActive: (row['m_is_active'] as int) == 1,
    );
    return FeeCalculator.breakdown(invoice: invoice, member: member, asOf: asOf);
  }

  // ---------------------------------------------------------------------------
  // PENCATATAN PEMBAYARAN ATOMIK (UI-09)
  // ---------------------------------------------------------------------------

  Future<InvoiceBreakdown> payInvoice({
    required int invoiceId,
    required DateTime paymentDate,
    String? note,
  }) async {
    final db = await _db;

    return db.transaction((txn) async {
      final invRows = await txn.query(
        'invoices',
        where: 'id = ?',
        whereArgs: [invoiceId],
        limit: 1,
      );
      if (invRows.isEmpty) {
        throw StateError('Tagihan tidak ditemukan.');
      }

      final invoice = Invoice.fromMap(invRows.first);
      if (invoice.isPaid) {
        throw StateError('Tagihan ini sudah lunas dan tidak dapat dibayar dua kali.');
      }

      final existingTx = await txn.query(
        'transactions',
        where: 'invoice_id = ?',
        whereArgs: [invoiceId],
        limit: 1,
      );
      if (existingTx.isNotEmpty) {
        throw StateError('Transaksi pemasukan untuk tagihan ini sudah tercatat.');
      }

      final memberRows = await txn.query(
        'members',
        where: 'id = ?',
        whereArgs: [invoice.memberId],
        limit: 1,
      );
      if (memberRows.isEmpty) {
        throw StateError('Data anggota tidak ditemukan.');
      }
      final member = Member.fromMap(memberRows.first);

      final monthsLate = FeeCalculator.monthsLate(
        invoiceYear: invoice.year,
        invoiceMonth: invoice.month,
        asOf: paymentDate,
      );
      final totalDue = FeeCalculator.totalDue(
        monthsLate,
        baseAmount: invoice.amount,
      );

      final updatedInvoice = invoice.copyWith(
        paidAt: paymentDate,
        amountPaid: totalDue,
      );

      await txn.update(
        'invoices',
        {
          'paid_at': paymentDate.toIso8601String(),
          'amount_paid': totalDue,
        },
        where: 'id = ? AND paid_at IS NULL',
        whereArgs: [invoiceId],
      );

      final periodLabel = AppFormatters.monthYear(invoice.year, invoice.month);
      final trimmedNote = note?.trim();
      final desc = (trimmedNote != null && trimmedNote.isNotEmpty)
          ? 'Iuran ${member.name} ($periodLabel) - $trimmedNote'
          : 'Iuran ${member.name} ($periodLabel)';

      await txn.insert(
        'transactions',
        CashTransaction(
          type: TransactionType.income,
          amount: totalDue,
          date: paymentDate,
          category: 'Iuran anggota',
          description: desc,
          invoiceId: invoiceId,
        ).toMap()
          ..remove('id'),
      );

      return FeeCalculator.breakdown(
        invoice: updatedInvoice,
        member: member,
        asOf: paymentDate,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // TRANSAKSI KAS (CRUD)
  // ---------------------------------------------------------------------------

  Future<List<CashTransaction>> getTransactions({
    int? year,
    int? month,
    TransactionType? typeFilter,
  }) async {
    final db = await _db;
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (year != null && month != null) {
      final start = DateTime(year, month, 1);
      final end = DateTime(year, month + 1, 1);
      whereParts.add('date >= ? AND date < ?');
      whereArgs.add(start.toIso8601String());
      whereArgs.add(end.toIso8601String());
    }

    if (typeFilter != null) {
      whereParts.add('type = ?');
      whereArgs.add(typeFilter.dbValue);
    }

    final rows = await db.query(
      'transactions',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(CashTransaction.fromMap).toList();
  }

  Future<CashTransaction> addTransaction(CashTransaction tx) async {
    _validateTransaction(tx);
    final db = await _db;
    final id = await db.insert('transactions', tx.toMap()..remove('id'));
    return tx.copyWith(id: id);
  }

  Future<CashTransaction> updateTransaction(CashTransaction tx) async {
    if (tx.id == null) {
      throw ArgumentError('ID transaksi wajib ada untuk pembaruan.');
    }
    _validateTransaction(tx);
    final db = await _db;
    final existing = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [tx.id],
      limit: 1,
    );
    if (existing.isEmpty) {
      throw StateError('Transaksi tidak ditemukan.');
    }
    final current = CashTransaction.fromMap(existing.first);

    // Jaga konsistensi transaksi yang terhubung dengan tagihan iuran
    final toSave = current.isLinkedToInvoice
        ? current.copyWith(
            date: tx.date,
            category: tx.category,
            description: tx.description,
          )
        : tx;

    await db.update(
      'transactions',
      toSave.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [tx.id],
    );
    return toSave;
  }

  Future<void> deleteTransaction(int transactionId) async {
    final db = await _db;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [transactionId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final tx = CashTransaction.fromMap(rows.first);

      await txn.delete(
        'transactions',
        where: 'id = ?',
        whereArgs: [transactionId],
      );

      // Jika transaksi berasal dari pembayaran tagihan, kembalikan status tagihan ke belum lunas.
      if (tx.invoiceId != null) {
        await txn.update(
          'invoices',
          {'paid_at': null, 'amount_paid': null},
          where: 'id = ?',
          whereArgs: [tx.invoiceId],
        );
      }
    });
  }

  void _validateTransaction(CashTransaction tx) {
    if (tx.amount <= 0) {
      throw ArgumentError('Nominal transaksi harus lebih dari nol.');
    }
    if (tx.category.trim().isEmpty) {
      throw ArgumentError('Kategori wajib dipilih.');
    }
    if (tx.description.trim().isEmpty) {
      throw ArgumentError('Keterangan transaksi wajib diisi.');
    }
  }

  // ---------------------------------------------------------------------------
  // SALDO AWAL (UI-16)
  // ---------------------------------------------------------------------------

  Future<CashSetting?> getCashSetting() async {
    final db = await _db;
    final rows = await db.query(
      'cash_settings',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CashSetting.fromMap(rows.first);
  }

  Future<CashSetting> saveInitialBalance({
    required int initialBalance,
    DateTime? effectiveDate,
  }) async {
    if (initialBalance < 0) {
      throw ArgumentError('Saldo awal harus bernilai nol atau lebih.');
    }
    final db = await _db;
    final now = DateTime.now();
    final setting = CashSetting(
      id: 1,
      initialBalance: initialBalance,
      effectiveDate: effectiveDate ?? DateTime(now.year, now.month, 1),
      updatedAt: now,
    );
    await db.insert(
      'cash_settings',
      setting.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return setting;
  }

  // ---------------------------------------------------------------------------
  // RINGKASAN DASHBOARD & LAPORAN BULANAN (UI-01, UI-06, UI-14)
  // ---------------------------------------------------------------------------

  Future<DashboardSummary> getDashboardSummary({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final db = await _db;

    await ensureMonthlyInvoices(current.year, current.month);

    final setting = await getCashSetting();
    final initialBalance = setting?.initialBalance ?? 0;

    final allTotals = await _sumIncomeExpense(db);
    final totalBalance = initialBalance + allTotals.$1 - allTotals.$2;

    final monthStart = DateTime(current.year, current.month, 1);
    final monthEnd = DateTime(current.year, current.month + 1, 1);
    final monthTotals = await _sumIncomeExpense(
      db,
      startInclusive: monthStart,
      endExclusive: monthEnd,
    );

    final activeMembersCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM members WHERE is_active = 1',
          ),
        ) ??
        0;

    final monthInvoices = await getInvoicesForPeriod(
      current.year,
      current.month,
      asOf: current,
    );
    final paidCount =
        monthInvoices.where((e) => e.status == InvoiceStatus.paid).length;

    // Preview tagihan belum dibayar (utamakan terlambat / belum bayar, maksimal 3)
    final allUnpaidRows = await db.rawQuery('''
      SELECT i.*, m.name AS m_name, m.address AS m_address,
             m.phone AS m_phone, m.is_active AS m_is_active
      FROM invoices i
      INNER JOIN members m ON m.id = i.member_id
      WHERE i.paid_at IS NULL
      ORDER BY i.year ASC, i.month ASC, m.name COLLATE NOCASE ASC
      LIMIT 3
    ''');
    final unpaidPreview = allUnpaidRows
        .map((row) => _rowToBreakdown(row, asOf: current))
        .toList();

    final recentRows = await db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
      limit: 3,
    );
    final recentTx = recentRows.map(CashTransaction.fromMap).toList();

    return DashboardSummary(
      totalBalance: totalBalance,
      initialBalance: initialBalance,
      isInitialBalanceConfigured: setting != null,
      currentMonthIncome: monthTotals.$1,
      currentMonthExpense: monthTotals.$2,
      totalActiveMembers: activeMembersCount,
      totalInvoicesThisMonth: monthInvoices.length,
      paidInvoicesThisMonth: paidCount,
      unpaidInvoicesPreview: unpaidPreview,
      recentTransactions: recentTx,
    );
  }

  Future<MonthlyReportSummary> getMonthlyReport(int year, int month) async {
    final db = await _db;
    final setting = await getCashSetting();
    final initialBalance = setting?.initialBalance ?? 0;

    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month + 1, 1);

    final priorTotals = await _sumIncomeExpense(db, endExclusive: monthStart);
    final openingBalance = initialBalance + priorTotals.$1 - priorTotals.$2;

    final monthTotals = await _sumIncomeExpense(
      db,
      startInclusive: monthStart,
      endExclusive: monthEnd,
    );
    final closingBalance = openingBalance + monthTotals.$1 - monthTotals.$2;

    final invoices = await getInvoicesForPeriod(
      year,
      month,
      asOf: DateTime(year, month + 1, 0),
    );
    final paidInvoices =
        invoices.where((e) => e.status == InvoiceStatus.paid).length;

    final transactions = await getTransactions(year: year, month: month);

    // Ambil arus kas 6 bulan terakhir hingga periode terpilih untuk grafik laporan.
    final cashFlowHistory = <MonthlyCashFlowPoint>[];
    for (int offset = 5; offset >= 0; offset--) {
      final pDate = DateTime(year, month - offset, 1);
      final pEnd = DateTime(pDate.year, pDate.month + 1, 1);
      final pTotals = await _sumIncomeExpense(
        db,
        startInclusive: pDate,
        endExclusive: pEnd,
      );
      cashFlowHistory.add(
        MonthlyCashFlowPoint(
          year: pDate.year,
          month: pDate.month,
          income: pTotals.$1,
          expense: pTotals.$2,
        ),
      );
    }

    return MonthlyReportSummary(
      year: year,
      month: month,
      openingBalance: openingBalance,
      totalIncome: monthTotals.$1,
      totalExpense: monthTotals.$2,
      closingBalance: closingBalance,
      totalInvoices: invoices.length,
      paidInvoices: paidInvoices,
      unpaidInvoices: invoices.length - paidInvoices,
      transactions: transactions,
      cashFlowHistory: cashFlowHistory,
    );
  }

  Future<(int, int)> _sumIncomeExpense(
    Database db, {
    DateTime? startInclusive,
    DateTime? endExclusive,
  }) async {
    final whereParts = <String>[];
    final args = <Object?>[];

    if (startInclusive != null) {
      whereParts.add('date >= ?');
      args.add(startInclusive.toIso8601String());
    }
    if (endExclusive != null) {
      whereParts.add('date < ?');
      args.add(endExclusive.toIso8601String());
    }

    final whereClause =
        whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense
      FROM transactions
      $whereClause
    ''', args);

    final row = rows.first;
    final income = (row['total_income'] as int?) ?? 0;
    final expense = (row['total_expense'] as int?) ?? 0;
    return (income, expense);
  }
}
