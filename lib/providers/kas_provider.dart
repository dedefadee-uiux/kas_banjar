import 'package:flutter/foundation.dart';

import '../models/cash_setting.dart';
import '../models/cash_transaction.dart';
import '../models/kas_summaries.dart';
import '../models/member.dart';
import '../services/kas_repository.dart';

class KasProvider extends ChangeNotifier {
  final KasRepository _repository;

  KasProvider({KasRepository? repository})
      : _repository = repository ?? KasRepository() {
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
  }

  late int _selectedYear;
  late int _selectedMonth;

  bool _isLoading = false;
  String? _errorMessage;

  DashboardSummary? _dashboard;
  List<Member> _members = [];
  List<InvoiceBreakdown> _periodInvoices = [];
  List<CashTransaction> _transactions = [];
  List<MemberArrearsSummary> _arrears = [];
  MonthlyReportSummary? _monthlyReport;
  CashSetting? _cashSetting;

  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  DashboardSummary? get dashboard => _dashboard;
  List<Member> get members => _members;
  List<InvoiceBreakdown> get periodInvoices => _periodInvoices;
  List<CashTransaction> get transactions => _transactions;
  List<MemberArrearsSummary> get arrears => _arrears;
  MonthlyReportSummary? get monthlyReport => _monthlyReport;
  CashSetting? get cashSetting => _cashSetting;

  int unpaidCountForMember(int memberId) {
    for (final a in _arrears) {
      if (a.member.id == memberId) return a.unpaidCount;
    }
    return 0;
  }

  InvoiceBreakdown? currentPeriodInvoiceForMember(int memberId) {
    for (final inv in _periodInvoices) {
      if (inv.member.id == memberId) return inv;
    }
    return null;
  }

  Future<void> initialize() async {
    await refreshAll();
  }

  Future<void> refreshAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _loadAllData();
    } catch (e) {
      _errorMessage = 'Gagal memuat data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadAllData() async {
    final results = await Future.wait([
      _repository.getDashboardSummary(),
      _repository.getMembers(),
      _repository.getInvoicesForPeriod(_selectedYear, _selectedMonth),
      _repository.getTransactions(year: _selectedYear, month: _selectedMonth),
      _repository.getArrearsSummaries(),
      _repository.getMonthlyReport(_selectedYear, _selectedMonth),
      _repository.getCashSetting(),
    ]);

    _dashboard = results[0] as DashboardSummary;
    _members = results[1] as List<Member>;
    _periodInvoices = results[2] as List<InvoiceBreakdown>;
    _transactions = results[3] as List<CashTransaction>;
    _arrears = results[4] as List<MemberArrearsSummary>;
    _monthlyReport = results[5] as MonthlyReportSummary;
    _cashSetting = results[6] as CashSetting?;
  }

  Future<void> setPeriod(int year, int month) async {
    if (_selectedYear == year && _selectedMonth == month) return;
    _selectedYear = year;
    _selectedMonth = month;
    await refreshAll();
  }

  Future<int> ensureInvoicesForSelectedPeriod() async {
    final created = await _repository.ensureMonthlyInvoices(
      _selectedYear,
      _selectedMonth,
    );
    await _loadAllData();
    notifyListeners();
    return created;
  }

  Future<Member> addMember(Member member) async {
    final saved = await _repository.addMember(member);
    await _loadAllData();
    notifyListeners();
    return saved;
  }

  Future<Member> updateMember(Member member) async {
    final updated = await _repository.updateMember(member);
    await _loadAllData();
    notifyListeners();
    return updated;
  }

  Future<bool> hasMemberInvoices(int memberId) {
    return _repository.hasMemberInvoices(memberId);
  }

  Future<void> deleteMember(int memberId) async {
    await _repository.deleteMember(memberId);
    await _loadAllData();
    notifyListeners();
  }

  Future<void> deactivateMember(int memberId) async {
    await _repository.deactivateMember(memberId);
    await _loadAllData();
    notifyListeners();
  }

  Future<List<InvoiceBreakdown>> getMemberInvoices(int memberId) {
    return _repository.getInvoicesForMember(memberId);
  }

  Future<InvoiceBreakdown?> getInvoiceBreakdown(int invoiceId) {
    return _repository.getInvoiceBreakdownById(invoiceId);
  }

  Future<InvoiceBreakdown> payInvoice({
    required int invoiceId,
    required DateTime paymentDate,
    String? note,
  }) async {
    final result = await _repository.payInvoice(
      invoiceId: invoiceId,
      paymentDate: paymentDate,
      note: note,
    );
    await _loadAllData();
    notifyListeners();
    return result;
  }

  Future<CashTransaction> addTransaction(CashTransaction tx) async {
    final created = await _repository.addTransaction(tx);
    await _loadAllData();
    notifyListeners();
    return created;
  }

  Future<CashTransaction> updateTransaction(CashTransaction tx) async {
    final updated = await _repository.updateTransaction(tx);
    await _loadAllData();
    notifyListeners();
    return updated;
  }

  Future<void> deleteTransaction(int transactionId) async {
    await _repository.deleteTransaction(transactionId);
    await _loadAllData();
    notifyListeners();
  }

  Future<CashSetting> saveInitialBalance({
    required int initialBalance,
    DateTime? effectiveDate,
  }) async {
    final saved = await _repository.saveInitialBalance(
      initialBalance: initialBalance,
      effectiveDate: effectiveDate,
    );
    await _loadAllData();
    notifyListeners();
    return saved;
  }
}
