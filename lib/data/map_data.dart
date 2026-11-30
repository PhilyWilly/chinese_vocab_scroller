import 'dart:io';

import 'package:chinese_vocab_scroller/hf/hf_handler.dart';
import 'package:parquet/parquet.dart';

class MapData {
  static final Map<String, Map<String, dynamic>> idMap = {};

  Future<void> loadData() async {
    final File dataset = await datasetFile('data/train.parquet');
    final ParquetReader reader = ParquetReader.fromBytes(
      await dataset.readAsBytes(),
    );
    final ParquetTable table = await reader.readTable();
    for (int i = 0; i < table.numRows; i++) {
      final row = table.row(i);
      final id = row['id'] as String;
      idMap[id] = row.toMap();
    }
  }
}
