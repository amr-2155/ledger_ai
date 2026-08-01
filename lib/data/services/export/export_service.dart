import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart' as excel;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../domain/entities/expense.dart';
import '../../../core/constants/app_strings.dart';
import '../../../domain/entities/app_settings.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/money_formatter.dart';

/// The supported export file formats.
enum ExportFormat { csv, excel, pdf }

/// Generates CSV, Excel and PDF files from expense lists.
class ExportService {
  ExportService({required this.tempDirectoryProvider});

  /// Function that returns a writable temp directory path.
  final Future<String> Function() tempDirectoryProvider;

  /// Builds an export [XFile] from [expenses].
  ///
  /// [categoryNames] maps category ids to display names and [settings] is
  /// used for currency formatting and locale-aware dates.
  Future<XFile> export({
    required List<Expense> expenses,
    required Map<String, String> categoryNames,
    required AppSettings settings,
    required ExportFormat format,
  }) async {
    try {
      final fileName = 'ledger_ai_expenses_${DateTime.now().millisecondsSinceEpoch}';
      switch (format) {
        case ExportFormat.csv:
          return _buildCsv(expenses, categoryNames, settings, fileName);
        case ExportFormat.excel:
          return _buildExcel(expenses, categoryNames, settings, fileName);
        case ExportFormat.pdf:
          return await _buildPdf(expenses, categoryNames, settings, fileName);
      }
    } on Exception catch (error) {
      throw ExportException('Could not generate the export file.', cause: error);
    }
  }

  List<List<String>> _rows(
    List<Expense> expenses,
    Map<String, String> categoryNames,
    AppSettings settings,
  ) {
    return [
      [
        'ID',
        'Date',
        'Time',
        'Amount',
        'Currency',
        'Type',
        'Category',
        'Payment Method',
        'Merchant',
        'Note',
      ],
      for (final expense in expenses)
        [
          expense.id,
          DateFormatter.formatShort(expense.dateTime, locale: settings.locale),
          DateFormatter.time(expense.dateTime, locale: settings.locale),
          MoneyFormatter.number(expense.amount),
          expense.currency,
          expense.type.label,
          categoryNames[expense.categoryId] ?? AppStrings.t('common.other', settings.locale),
          expense.paymentMethod,
          expense.merchant ?? '',
          expense.note ?? '',
        ],
    ];
  }

  XFile _buildCsv(
    List<Expense> expenses,
    Map<String, String> categoryNames,
    AppSettings settings,
    String fileName,
  ) {
    final content = Csv().encode(_rows(expenses, categoryNames, settings));
    return XFile.fromData(
      Uint8List.fromList(content.codeUnits),
      mimeType: 'text/csv',
      name: '$fileName.csv',
    );
  }

  XFile _buildExcel(
    List<Expense> expenses,
    Map<String, String> categoryNames,
    AppSettings settings,
    String fileName,
  ) {
    final workbook = excel.Excel.createExcel();
    final sheet = workbook['Expenses'];
    for (final row in _rows(expenses, categoryNames, settings)) {
      sheet.appendRow(
        [for (final cell in row) excel.TextCellValue(cell)],
      );
    }
    final bytes = workbook.save();
    if (bytes == null) {
      throw const ExportException('The Excel file could not be generated.');
    }
    return XFile.fromData(
      Uint8List.fromList(bytes),
      mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      name: '$fileName.xlsx',
    );
  }

  Future<XFile> _buildPdf(
    List<Expense> expenses,
    Map<String, String> categoryNames,
    AppSettings settings,
    String fileName,
  ) async {
    final rows = _rows(expenses, categoryNames, settings);
    final document = pw.Document(title: 'Ledger AI Expenses');
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (context) => pw.Text(
          'Ledger AI - Expense report',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('Ledger AI'),
        ),
        build: (context) => [
          pw.Text(
            'Generated ${DateFormatter.full(DateTime.now(), locale: settings.locale)}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: rows.first,
            data: rows.sublist(1),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo700),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerLeft,
            },
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            columnWidths: const {
              0: pw.FlexColumnWidth(2.4),
              1: pw.FlexColumnWidth(1.6),
              2: pw.FlexColumnWidth(1.2),
              3: pw.FlexColumnWidth(1.6),
              4: pw.FlexColumnWidth(1.2),
              5: pw.FlexColumnWidth(1.2),
              6: pw.FlexColumnWidth(1.8),
              7: pw.FlexColumnWidth(1.8),
              8: pw.FlexColumnWidth(1.8),
              9: pw.FlexColumnWidth(2.2),
            },
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Total: ${MoneyFormatter.format(
              expenses.fold<double>(0, (sum, e) => sum + e.amount),
              currencyCode: settings.currency,
              locale: settings.locale,
            )}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),
        ],
      ),
    );
    final bytes = await document.save();
    final dir = await tempDirectoryProvider();
    final file = File('$dir/$fileName.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return XFile(file.path, mimeType: 'application/pdf', name: '$fileName.pdf');
  }
}
