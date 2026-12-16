import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/cash_transaction.dart';
import '../models/kas_summaries.dart';
import 'formatters.dart';

class PdfReportService {
  static Future<Uint8List> buildMonthlyReportPdf(
    MonthlyReportSummary report,
  ) async {
    final doc = pw.Document();
    final periodLabel = AppFormatters.monthYear(report.year, report.month);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Laporan Keuangan Kas Banjar',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Periode: $periodLabel',
                style: const pw.TextStyle(
                  fontSize: 12,
                  color: PdfColors.grey700,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Dicetak: ${AppFormatters.fullDate(DateTime.now())}',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              children: [
                _summaryRow('Saldo Awal', AppFormatters.currency(report.openingBalance)),
                pw.SizedBox(height: 6),
                _summaryRow('Total Pemasukan', AppFormatters.currency(report.totalIncome)),
                pw.SizedBox(height: 6),
                _summaryRow('Total Pengeluaran', AppFormatters.currency(report.totalExpense)),
                pw.Divider(color: PdfColors.grey400),
                _summaryRow(
                  'Saldo Akhir',
                  AppFormatters.currency(report.closingBalance),
                  bold: true,
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            'Status Iuran Bulanan: ${report.paidInvoices} dari ${report.totalInvoices} tagihan lunas',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Rincian Transaksi',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (report.transactions.isEmpty)
            pw.Text(
              'Belum ada transaksi pada bulan ini.',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey200,
              ),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              headers: const [
                'Tanggal',
                'Jenis',
                'Kategori',
                'Keterangan',
                'Nominal',
              ],
              columnWidths: {
                0: const pw.FlexColumnWidth(1.6),
                1: const pw.FlexColumnWidth(1.4),
                2: const pw.FlexColumnWidth(1.8),
                3: const pw.FlexColumnWidth(3.2),
                4: const pw.FlexColumnWidth(1.8),
              },
              data: report.transactions.map((tx) {
                final isIncome = tx.type == TransactionType.income;
                return [
                  AppFormatters.shortDate(tx.date),
                  tx.type.label,
                  tx.category,
                  tx.description,
                  AppFormatters.signedCurrency(tx.amount, isIncome: isIncome),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _summaryRow(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
      fontSize: bold ? 12 : 11,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: style),
        pw.Text(value, style: style),
      ],
    );
  }
}
