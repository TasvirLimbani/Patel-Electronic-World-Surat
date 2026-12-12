import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/models/job.dart';
import 'formatters.dart';

/// Business details printed in the invoice header.
class InvoiceBusiness {
  const InvoiceBusiness({required this.name, this.address = '', this.phone = '', this.email = ''});

  final String name;
  final String address;
  final String phone;
  final String email;
}

/// Builds an A4 invoice PDF listing a customer's pending jobs:
/// Job Number | Car Name / Category | Qty | Amount | Total.
///
/// Every job counts as quantity 1, so a row's total equals its amount.
class InvoicePdf {
  InvoicePdf._();

  static const _blue = PdfColor.fromInt(0xFF2563EB);
  static const _lightBlue = PdfColor.fromInt(0xFFEAF2FF);
  static const _text = PdfColor.fromInt(0xFF171923);
  static const _muted = PdfColor.fromInt(0xFF6B7280);
  static const _border = PdfColor.fromInt(0xFFD9DEEA);

  /// The built-in PDF fonts have no ₹ glyph, so amounts use "Rs.".
  static final NumberFormat _money = NumberFormat('#,##,##0.00', 'en_IN');
  static String _rs(double v) => 'Rs. ${_money.format(v)}';

  static Future<Uint8List> build({
    required InvoiceBusiness business,
    required String customerName,
    required String customerPhone,
    required List<Job> jobs,
    DateTime? date,
  }) async {
    final now = date ?? DateTime.now();
    pw.MemoryImage? logo;
    try {
      final data = await rootBundle.load('assets/images/logo.png');
      logo = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      logo = null; // The invoice still works without the logo.
    }

    const qty = 1;
    final total = jobs.fold<double>(0, (sum, j) => sum + j.amount * qty);
    final invoiceNo = 'INV-${DateFormat('yyMMddHHmm').format(now)}';

    final doc = pw.Document(title: 'Invoice $invoiceNo', author: business.name);

    pw.Widget cell(String text, {pw.TextAlign align = pw.TextAlign.left, bool bold = false, PdfColor? color}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: pw.Text(
            text,
            textAlign: align,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color ?? _text,
            ),
          ),
        );

    pw.Widget carCell(Job j) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                j.carName.trim().isEmpty ? '-' : Fmt.titleCase(j.carName.trim()),
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _text),
              ),
              if (j.category.trim().isNotEmpty)
                pw.Text(j.category.trim(), style: const pw.TextStyle(fontSize: 9, color: _muted)),
            ],
          ),
        );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Text('${business.name} - Invoice $invoiceNo (continued)',
                    style: const pw.TextStyle(fontSize: 9, color: _muted)),
              ),
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: _muted)),
        ),
        build: (ctx) => [
          // Header: logo + business, INVOICE + number/date.
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null) ...[
                pw.Image(logo, width: 56, height: 56),
                pw.SizedBox(width: 12),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(business.name,
                        style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _blue)),
                    if (business.address.trim().isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 3),
                        child: pw.Text(business.address.trim(),
                            style: const pw.TextStyle(fontSize: 9, color: _muted)),
                      ),
                    if (business.phone.trim().isNotEmpty)
                      pw.Text('Phone: ${Fmt.phone(business.phone.trim())}',
                          style: const pw.TextStyle(fontSize: 9, color: _muted)),
                    if (business.email.trim().isNotEmpty)
                      pw.Text(business.email.trim(), style: const pw.TextStyle(fontSize: 9, color: _muted)),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('INVOICE',
                      style: pw.TextStyle(
                          fontSize: 24, fontWeight: pw.FontWeight.bold, color: _text, letterSpacing: 1.5)),
                  pw.SizedBox(height: 4),
                  pw.Text(invoiceNo, style: const pw.TextStyle(fontSize: 10, color: _muted)),
                  pw.Text('Date: ${DateFormat('d MMM yyyy').format(now)}',
                      style: const pw.TextStyle(fontSize: 10, color: _muted)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Divider(color: _border, thickness: 1),
          pw.SizedBox(height: 10),

          // Bill to.
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('BILL TO',
                        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _muted)),
                    pw.SizedBox(height: 4),
                    pw.Text(customerName.trim().isEmpty ? '-' : Fmt.titleCase(customerName.trim()),
                        style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _text)),
                    if (customerPhone.trim().isNotEmpty)
                      pw.Text(Fmt.phone(customerPhone.trim()),
                          style: const pw.TextStyle(fontSize: 10, color: _muted)),
                  ],
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: pw.BoxDecoration(
                  color: const PdfColor.fromInt(0xFFFFF4E0),
                  borderRadius: pw.BorderRadius.circular(12),
                ),
                child: pw.Text('PENDING  (${jobs.length} ${jobs.length == 1 ? 'job' : 'jobs'})',
                    style: pw.TextStyle(
                        fontSize: 9, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFFB86E00))),
              ),
            ],
          ),
          pw.SizedBox(height: 16),

          // Items.
          pw.Table(
            border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _border, width: 0.6),
              bottom: pw.BorderSide(color: _border, width: 0.6),
            ),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.4),
              1: pw.FlexColumnWidth(3),
              2: pw.FlexColumnWidth(0.7),
              3: pw.FlexColumnWidth(1.5),
              4: pw.FlexColumnWidth(1.5),
            },
            children: [
              pw.TableRow(
                repeat: true,
                decoration: const pw.BoxDecoration(color: _blue),
                children: [
                  cell('Job No.', bold: true, color: PdfColors.white),
                  cell('Car Name / Category', bold: true, color: PdfColors.white),
                  cell('Qty', bold: true, color: PdfColors.white, align: pw.TextAlign.center),
                  cell('Amount', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
                  cell('Total', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
                ],
              ),
              for (var i = 0; i < jobs.length; i++)
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: i.isOdd ? const PdfColor.fromInt(0xFFF8F9FD) : null),
                  verticalAlignment: pw.TableCellVerticalAlignment.middle,
                  children: [
                    cell(jobs[i].jobNumber.isEmpty ? '#${jobs[i].id}' : jobs[i].jobNumber),
                    carCell(jobs[i]),
                    cell('$qty', align: pw.TextAlign.center),
                    cell(_rs(jobs[i].amount), align: pw.TextAlign.right),
                    cell(_rs(jobs[i].amount * qty), align: pw.TextAlign.right, bold: true),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 12),

          // Grand total.
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Container(
                width: 230,
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: pw.BoxDecoration(color: _lightBlue, borderRadius: pw.BorderRadius.circular(6)),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Grand Total',
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _text)),
                    pw.Text(_rs(total),
                        style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _blue)),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 36),
          pw.Center(
            child: pw.Text('Thank you for your business!',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _muted)),
          ),
        ],
      ),
    );

    return doc.save();
  }
}
