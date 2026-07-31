import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/models/journal_model.dart';

pw.Document buildJournalPdfDocument(JournalModel journal) {
  debugPrint(
    '[JOURNAL PDF] JSON recu avant generation du PDF: ${journal.toJson()}',
  );

  final pdf = pw.Document();
  const orange = PdfColor.fromInt(0xFFF28C00);
  const ink = PdfColor.fromInt(0xFF111827);
  const muted = PdfColor.fromInt(0xFF6B7280);
  const line = PdfColor.fromInt(0xFFE5E7EB);
  const soft = PdfColor.fromInt(0xFFFFF7ED);

  pdf.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        margin: const pw.EdgeInsets.fromLTRB(34, 34, 34, 38),
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(),
      ),
      header: (_) => _header(journal, orange, ink, muted),
      footer: (context) => _footer(context, muted, line),
      build: (_) => [
        pw.SizedBox(height: 18),
        _summary(journal, ink, muted, line, soft),
        pw.SizedBox(height: 16),
        _section(
          title: 'Conditions de chantier',
          color: orange,
          line: line,
          children: [
            _field('Meteo', journal.meteo, ink, muted),
            _field('Ressources', journal.ressources, ink, muted),
            _field('Approvisionnement', journal.approvisionnement, ink, muted),
            _field('Materiaux', journal.materiaux, ink, muted),
          ],
        ),
        pw.SizedBox(height: 12),
        _section(
          title: 'Suivi des travaux',
          color: orange,
          line: line,
          children: [
            _field('Travaux realises / en cours', journal.travaux, ink, muted),
            _field('Essais et controle', journal.essaisControle, ink, muted),
            _field('Accidents / incidents', journal.accidents, ink, muted),
          ],
        ),
        pw.SizedBox(height: 12),
        _section(
          title: 'Observations',
          color: orange,
          line: line,
          children: [
            _field('Experience', journal.experience, ink, muted),
            _field('Observations generales', journal.observations, ink, muted),
          ],
        ),
        pw.SizedBox(height: 22),
        _signature(line, muted),
      ],
    ),
  );

  return pdf;
}

pw.Widget _header(
  JournalModel journal,
  PdfColor orange,
  PdfColor ink,
  PdfColor muted,
) {
  return pw.Container(
    padding: const pw.EdgeInsets.only(bottom: 14),
    decoration: const pw.BoxDecoration(
      border: pw.Border(
        bottom: pw.BorderSide(color: PdfColor.fromInt(0xFFE5E7EB), width: 1),
      ),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 44,
          height: 44,
          decoration: pw.BoxDecoration(
            color: orange,
            borderRadius: pw.BorderRadius.circular(10),
          ),
          alignment: pw.Alignment.center,
          child: pw.Text(
            'PI',
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(width: 14),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Journal de Chantier',
                style: pw.TextStyle(
                  color: ink,
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Rapport quotidien de suivi et controle',
                style: pw.TextStyle(color: muted, fontSize: 10),
              ),
            ],
          ),
        ),
        _statusBadge(journal.statusLabel, orange),
      ],
    ),
  );
}

pw.Widget _summary(
  JournalModel journal,
  PdfColor ink,
  PdfColor muted,
  PdfColor line,
  PdfColor soft,
) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(14),
    decoration: pw.BoxDecoration(
      color: soft,
      borderRadius: pw.BorderRadius.circular(12),
      border: pw.Border.all(color: line),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _summaryItem('Date', _dateText(journal), ink, muted),
        _summaryDivider(line),
        _summaryItem('Organisme', _value(journal.organismeType), ink, muted),
        _summaryDivider(line),
        _summaryItem('Reference', _shortId(journal.id), ink, muted),
      ],
    ),
  );
}

pw.Widget _summaryItem(
    String label, String value, PdfColor ink, PdfColor muted) {
  return pw.Expanded(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label.toUpperCase(),
          style: pw.TextStyle(
            color: muted,
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          value,
          style: pw.TextStyle(
            color: ink,
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _summaryDivider(PdfColor line) => pw.Container(
      width: 1,
      height: 34,
      margin: const pw.EdgeInsets.symmetric(horizontal: 12),
      color: line,
    );

pw.Widget _section({
  required String title,
  required PdfColor color,
  required PdfColor line,
  required List<pw.Widget> children,
}) {
  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.all(14),
    decoration: pw.BoxDecoration(
      color: PdfColors.white,
      borderRadius: pw.BorderRadius.circular(12),
      border: pw.Border.all(color: line),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          children: [
            pw.Container(
              width: 4,
              height: 16,
              decoration: pw.BoxDecoration(
                color: color,
                borderRadius: pw.BorderRadius.circular(2),
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFF111827),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        ...children,
      ],
    ),
  );
}

pw.Widget _field(String label, String? value, PdfColor ink, PdfColor muted) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 9),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 132,
          child: pw.Text(
            label,
            style: pw.TextStyle(
              color: muted,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            _value(value),
            style: pw.TextStyle(color: ink, fontSize: 10, lineSpacing: 2),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _statusBadge(String status, PdfColor orange) {
  return pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: pw.BoxDecoration(
      color: orange,
      borderRadius: pw.BorderRadius.circular(20),
    ),
    child: pw.Text(
      status,
      style: pw.TextStyle(
        color: PdfColors.white,
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  );
}

pw.Widget _signature(PdfColor line, PdfColor muted) {
  return pw.Row(
    children: [
      pw.Expanded(child: _signatureBox('Responsable chantier', line, muted)),
      pw.SizedBox(width: 18),
      pw.Expanded(child: _signatureBox('Visa / validation', line, muted)),
    ],
  );
}

pw.Widget _signatureBox(String label, PdfColor line, PdfColor muted) {
  return pw.Container(
    height: 72,
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: line),
      borderRadius: pw.BorderRadius.circular(10),
    ),
    child: pw.Align(
      alignment: pw.Alignment.topLeft,
      child: pw.Text(label, style: pw.TextStyle(color: muted, fontSize: 9)),
    ),
  );
}

pw.Widget _footer(pw.Context context, PdfColor muted, PdfColor line) {
  return pw.Container(
    padding: const pw.EdgeInsets.only(top: 10),
    decoration: pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: line, width: 1)),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'PI Project - Journal de chantier',
          style: pw.TextStyle(color: muted, fontSize: 8),
        ),
        pw.Text(
          'Page ${context.pageNumber}/${context.pagesCount}',
          style: pw.TextStyle(color: muted, fontSize: 8),
        ),
      ],
    ),
  );
}

String _dateText(JournalModel journal) {
  final day = journal.jour?.toString().padLeft(2, '0') ?? '--';
  final month = journal.mois?.toString().padLeft(2, '0') ?? '--';
  final year = journal.annee?.toString() ?? '----';
  return '$day/$month/$year';
}

String _shortId(String? id) {
  if (id == null || id.isEmpty) return 'N/A';
  return id.length <= 8 ? id : id.substring(0, 8).toUpperCase();
}

String _value(String? value) {
  final text = value?.trim();
  return text == null || text.isEmpty ? 'N/A' : text;
}
