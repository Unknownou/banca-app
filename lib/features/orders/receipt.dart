import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/models/order.dart';

/// The built-in PDF font only has Latin-1: swap what it can, '?' for the rest.
String pdfSafe(String text) => text
    .replaceAll(RegExp('[\u2018\u2019]'), "'")
    .replaceAll(RegExp('[\u201C\u201D]'), '"')
    .replaceAll(RegExp('[\u2013\u2014]'), '-')
    .replaceAll('\u2026', '...')
    .replaceAll(RegExp('[\u00A0\u2007\u202F]'), ' ')
    .replaceAll(RegExp('[^\n\x20-\x7E\u00A1-\u00FF]', unicode: true), '?');

/// Proof of purchase the buyer or the seller can save or send.
Future<List<int>> buildReceipt(Order order) async {
  final doc = pw.Document();
  final date = order.createdAt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  pw.Widget line(String label, String value, {bool bold = false}) => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(child: pw.Text(pdfSafe(label))),
      pw.SizedBox(width: 8),
      pw.Text(
        pdfSafe(value),
        style: bold ? pw.TextStyle(fontWeight: pw.FontWeight.bold) : null,
      ),
    ],
  );
  doc.addPage(
    // MultiPage: a long order continues on the next page
    pw.MultiPage(
      pageFormat: PdfPageFormat.a5,
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      build: (_) => [
        pw.Text(
          'BANCA',
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text('Recibo da compra ${order.orderNumber}'),
        pw.Text(
          '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}:${two(date.minute)}',
        ),
        pw.Text(pdfSafe('Cliente: ${order.buyerName}')),
        if (order.status == OrderStatus.cancelled)
          pw.Text(
            'COMPRA CANCELADA',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        pw.Divider(),
        for (final i in order.items)
          line('${i.quantity}x ${i.productName}', i.formattedTotal),
        pw.Divider(),
        line('Subtotal', order.formattedTotal),
        line('Entrega', order.formattedDeliveryFee),
        if (order.discountAmount > 0)
          line('Desconto', '-${order.formattedDiscount}'),
        line('Total pago pela carteira', order.formattedGrandTotal, bold: true),
        pw.SizedBox(height: 16),
        pw.Text(
          'Comprovativo gerado pela aplicação. Não substitui uma factura fiscal.',
          style: const pw.TextStyle(fontSize: 8),
        ),
      ],
    ),
  );
  return doc.save();
}

Future<void> shareReceipt(Order order) async {
  final bytes = await buildReceipt(order);
  await Printing.sharePdf(
    bytes: Uint8List.fromList(bytes),
    filename: 'recibo-${order.orderNumber}.pdf',
  );
}
