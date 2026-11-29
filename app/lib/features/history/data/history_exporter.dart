import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../dashboard/domain/entities/reading.dart';

class HistoryExporter {
  HistoryExporter._();

  static final _date = DateFormat('dd/MM/yyyy HH:mm');
  static String _n(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  static List<List<String>> rows(List<Reading> data) => [
    ['Data/hora', 'UR (%)', 'Temperatura (°C)', 'Ponto de orvalho (°C)'],
    for (final r in data) [_date.format(r.timestamp), _n(r.humidity), _n(r.temperature), _n(r.dewPoint)],
  ];

  static String csvText(List<Reading> data) => Csv(fieldDelimiter: ';', addBom: true).encode(rows(data));

  static Future<Uint8List> pdfBytes(List<Reading> data, String periodLabel) async {
    final doc = pw.Document();
    final r = rows(data);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          pw.Text('Histórico de umidade — Armazém Mega Paper (Ponto 1)', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text('Período: $periodLabel · ${data.length} registros · gerado em ${_date.format(DateTime.now())}'),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(headers: r.first, data: r.skip(1).toList(), cellAlignment: pw.Alignment.centerRight, headerAlignment: pw.Alignment.center),
        ],
      ),
    );
    return doc.save();
  }

  static Future<void> share({required bool pdf, required List<Reading> data, required String periodLabel}) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = File('${dir.path}/historico_umidade_$stamp.${pdf ? 'pdf' : 'csv'}');
    if (pdf) {
      await file.writeAsBytes(await pdfBytes(data, periodLabel));
    } else {
      await file.writeAsString(csvText(data));
    }
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: 'Histórico de umidade — $periodLabel'));
  }
}
