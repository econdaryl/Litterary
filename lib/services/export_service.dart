import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/entry.dart';

class ExportService {
  Future<void> exportToCsv(List<Entry> entries) async {
    final rows = <List<dynamic>>[
      ['ID', 'Latitude', 'Longitude', 'Date', 'Time', 'Timestamp ISO', 'Note'],
      ...entries.map((e) {
        final local = e.timestamp.toLocal();
        return [
          e.id,
          e.latitude,
          e.longitude,
          '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}',
          '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}:${local.second.toString().padLeft(2, '0')}',
          e.timestamp.toIso8601String(),
          e.note ?? '',
        ];
      }),
    ];

    final csvString = const ListToCsvConverter().convert(rows);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/location_counter_export.csv');
    await file.writeAsString(csvString);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Location Counter Export – ${entries.length} entries',
    );
  }
}
