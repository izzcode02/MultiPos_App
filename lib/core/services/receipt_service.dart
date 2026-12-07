import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:multipos/core/models/sale.dart';
import 'package:multipos/core/models/store_settings.dart';
import 'package:multipos/core/services/thermal_printer.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReceiptService {
  const ReceiptService._();

  static String shortId(String id) {
    if (id.length <= 8) return id.toUpperCase();
    return id.substring(0, 8).toUpperCase();
  }

  static String _money(double value, StoreSettings settings) {
    return '${settings.currencySymbol} ${value.toStringAsFixed(2)}';
  }

  static Future<Uint8List> buildReceiptPdf({
    required Sale sale,
    required StoreSettings settings,
  }) async {
    final doc = pw.Document();
    final grey = PdfColors.grey700;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text(
                settings.storeName,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (settings.address.isNotEmpty)
                pw.Text(
                  settings.address,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: 9, color: grey),
                ),
              if (settings.phone.isNotEmpty)
                pw.Text(
                  settings.phone,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: 9, color: grey),
                ),
              pw.SizedBox(height: 12),
              pw.Divider(color: grey, height: 1, thickness: 0.5),
              pw.SizedBox(height: 8),
              _pdfMetaRow('Receipt', '#${shortId(sale.id)}'),
              _pdfMetaRow('Date', formatDateTime(sale.createdAt)),
              _pdfMetaRow('Cashier', sale.cashierName),
              _pdfMetaRow('Payment', sale.paymentMethod),
              pw.SizedBox(height: 8),
              pw.Divider(color: grey, height: 1, thickness: 0.5),
              pw.SizedBox(height: 8),
              for (final line in sale.lines) ...[
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        line.name,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    pw.Text(
                      _money(line.total, settings),
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 6),
                  child: pw.Text(
                    '${line.quantity} x ${_money(line.price, settings)}',
                    style: pw.TextStyle(fontSize: 8, color: grey),
                  ),
                ),
              ],
              pw.Divider(color: grey, height: 1, thickness: 0.5),
              pw.SizedBox(height: 8),
              _pdfTotalRow('Subtotal', _money(sale.subtotal, settings)),
              if (sale.tax > 0)
                _pdfTotalRow(
                  'Tax (${settings.taxPercent.toStringAsFixed(1)}%)',
                  _money(sale.tax, settings),
                ),
              _pdfTotalRow(
                'TOTAL',
                _money(sale.total, settings),
                bold: true,
              ),
              _pdfTotalRow('Paid', _money(sale.amountPaid, settings)),
              _pdfTotalRow('Change', _money(sale.change, settings)),
              pw.SizedBox(height: 12),
              pw.Divider(color: grey, height: 1, thickness: 0.5),
              pw.SizedBox(height: 10),
              pw.Text(
                settings.receiptFooter,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 9, color: grey),
              ),
              pw.SizedBox(height: 8),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static Future<bool> printReceiptPdf({
    required Sale sale,
    required StoreSettings settings,
  }) {
    return Printing.layoutPdf(
      name: 'Receipt-${shortId(sale.id)}',
      onLayout: (format) => buildReceiptPdf(sale: sale, settings: settings),
    );
  }

  static Future<Uint8List> buildReportPdf({
    required List<Sale> sales,
    required StoreSettings settings,
    required String periodLabel,
  }) async {
    final doc = pw.Document();
    final revenue = sales.fold<double>(0, (sum, sale) => sum + sale.total);
    final items = sales.fold<int>(0, (sum, sale) => sum + sale.itemCount);
    final average = sales.isEmpty ? 0.0 : revenue / sales.length;

    final paymentTotals = <String, double>{};
    for (final sale in sales) {
      paymentTotals.update(
        sale.paymentMethod,
        (value) => value + sale.total,
        ifAbsent: () => sale.total,
      );
    }

    final dayTotals = <DateTime, double>{};
    for (final sale in sales) {
      final day = startOfDay(sale.createdAt);
      dayTotals.update(day, (value) => value + sale.total, ifAbsent: () => sale.total);
    }
    final days = dayTotals.keys.toList()..sort();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        settings.storeName,
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Sales report - $periodLabel',
                        style: pw.TextStyle(
                          fontSize: 12,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Text(
                  formatDateTime(DateTime.now()),
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Row(
              children: [
                _metricBox('Revenue', _money(revenue, settings)),
                pw.SizedBox(width: 10),
                _metricBox('Orders', '${sales.length}'),
                pw.SizedBox(width: 10),
                _metricBox('Items sold', '$items'),
                pw.SizedBox(width: 10),
                _metricBox('Avg order', _money(average, settings)),
              ],
            ),
            pw.SizedBox(height: 24),
            _sectionTitle('Daily revenue'),
            pw.SizedBox(height: 8),
            if (days.isEmpty)
              pw.Text('No sales in this period.', style: pw.TextStyle(fontSize: 10))
            else
              pw.TableHelper.fromTextArray(
                headers: const ['Day', 'Orders', 'Revenue'],
                data: [
                  for (final day in days)
                    [
                      formatDay(day),
                      '${sales.where((sale) => isSameDay(sale.createdAt, day)).length}',
                      _money(dayTotals[day] ?? 0, settings),
                    ],
                ],
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 9,
                ),
                cellStyle: const pw.TextStyle(fontSize: 9),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.grey200,
                ),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 4,
                ),
                border: null,
              ),
            pw.SizedBox(height: 20),
            _sectionTitle('Payment methods'),
            pw.SizedBox(height: 8),
            for (final entry in paymentTotals.entries)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        entry.key,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                    pw.Text(
                      _money(entry.value, settings),
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
            pw.SizedBox(height: 20),
            _sectionTitle('Transactions'),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: const ['Date', 'Receipt', 'Method', 'Items', 'Total'],
              data: [
                for (final sale in sales)
                  [
                    formatDateTime(sale.createdAt),
                    '#${shortId(sale.id)}',
                    sale.paymentMethod,
                    '${sale.itemCount}',
                    _money(sale.total, settings),
                  ],
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey200,
              ),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 4,
              ),
              border: null,
            ),
          ];
        },
      ),
    );

    return doc.save();
  }

  static Future<bool> shareReportPdf({
    required List<Sale> sales,
    required StoreSettings settings,
    required String periodLabel,
  }) {
    return Printing.layoutPdf(
      name: 'Sales-report',
      onLayout: (format) => buildReportPdf(
        sales: sales,
        settings: settings,
        periodLabel: periodLabel,
      ),
    );
  }

  static Future<List<int>> buildThermalBytes({
    required Sale sale,
    required StoreSettings settings,
    PaperSize paperSize = PaperSize.mm58,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(paperSize, profile);
    final is58 = paperSize == PaperSize.mm58;
    final chars = is58 ? 32 : 48;
    final currency = settings.currencySymbol;

    String money(double value) => '$currency ${value.toStringAsFixed(2)}';

    final bytes = <int>[];
    bytes
      ..addAll(
        generator.text(
          settings.storeName,
          styles: const PosStyles(
            align: PosAlign.center,
            bold: true,
            height: PosTextSize.size2,
            width: PosTextSize.size2,
          ),
        ),
      )
      ..addAll(
        generator.text(
          formatDateTime(sale.createdAt),
          styles: const PosStyles(align: PosAlign.center),
        ),
      )
      ..addAll(
        generator.text(
          '#${shortId(sale.id)} · ${sale.cashierName}',
          styles: const PosStyles(align: PosAlign.center),
        ),
      )
      ..addAll(generator.hr(ch: '-', len: chars))
      ..addAll(generator.emptyLines(1));

    for (final line in sale.lines) {
      bytes.addAll(
        generator.text(
          line.name,
          maxCharsPerLine: chars,
          styles: const PosStyles(bold: true),
        ),
      );
      bytes.addAll(
        generator.row([
          PosColumn(
            text: '  ${line.quantity} x ${money(line.price)}',
            width: 8,
            styles: const PosStyles(),
          ),
          PosColumn(
            text: money(line.total),
            width: 4,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]),
      );
    }

    bytes
      ..addAll(generator.hr(ch: '-', len: chars))
      ..addAll(
        generator.row([
          PosColumn(text: 'Subtotal', width: 7),
          PosColumn(
            text: money(sale.subtotal),
            width: 5,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]),
      );

    if (sale.tax > 0) {
      bytes.addAll(
        generator.row([
          PosColumn(
            text: 'Tax ${settings.taxPercent.toStringAsFixed(1)}%',
            width: 7,
          ),
          PosColumn(
            text: money(sale.tax),
            width: 5,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]),
      );
    }

    bytes
      ..addAll(
        generator.row([
          PosColumn(
            text: 'TOTAL',
            width: 7,
            styles: const PosStyles(bold: true),
          ),
          PosColumn(
            text: money(sale.total),
            width: 5,
            styles: const PosStyles(bold: true, align: PosAlign.right),
          ),
        ]),
      )
      ..addAll(
        generator.row([
          PosColumn(text: 'Paid', width: 7),
          PosColumn(
            text: money(sale.amountPaid),
            width: 5,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]),
      )
      ..addAll(
        generator.row([
          PosColumn(text: 'Change', width: 7),
          PosColumn(
            text: money(sale.change),
            width: 5,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]),
      )
      ..addAll(generator.emptyLines(1))
      ..addAll(
        generator.text(
          settings.receiptFooter,
          styles: const PosStyles(align: PosAlign.center),
        ),
      )
      ..addAll(generator.feed(2))
      ..addAll(generator.cut());

    return bytes;
  }

  static Future<void> printThermalReceipt({
    required Sale sale,
    required StoreSettings settings,
    required String macAddress,
  }) async {
    final bytes = await buildThermalBytes(
      sale: sale,
      settings: settings,
    );
    await ThermalPrinter.printBytes(
      macAddress: macAddress,
      bytes: bytes,
    );
  }

  static pw.Widget _pdfMetaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 52,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pdfTotalRow(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
      fontSize: bold ? 11 : 10,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        children: [
          pw.Expanded(child: pw.Text(label, style: style)),
          pw.Text(value, style: style),
        ],
      ),
    );
  }

  static pw.Widget _metricBox(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _sectionTitle(String title) {
    return pw.Text(
      title,
      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
    );
  }
}
