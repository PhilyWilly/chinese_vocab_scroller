import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:chinese_vocab_scroller/hf/hf_handler.dart';
import 'package:parquet/parquet.dart';

class MapData {
  static final Map<String, Map<String, dynamic>> idMap = {};
  static final Map<int, List<String>> hskLevelMap = {};

  Future<void> loadData() async {
    await _loadIdMap();
    await _loadHskLevelMap();
  }

  Future<void> _loadIdMap() async {
    final File dataset = await datasetFile('data/train.parquet');
    final Map<String, Map<String, dynamic>> data = await compute(
      _parseParquet,
      dataset.path,
    );
    idMap.addAll(data);
  }

  Future<void> _loadHskLevelMap() async {
    if (idMap.isEmpty) {
      await _loadIdMap();
    }
    for (final entry in idMap.entries) {
      final id = entry.key;
      final hskLevel = entry.value['hsk_level'] as int;
      hskLevelMap.putIfAbsent(hskLevel, () => []).add(id);
    }
  }
}

const BATCH_SIZE = 10;

Future<Map<String, Map<String, dynamic>>> _parseParquet(String path) async {
  print('Parsing Parquet file...');
  final ParquetReader reader = await _openParquetFile(path);
  print('Parquet table read. Number of rows: ${reader.numRows}');
  final Map<String, Map<String, dynamic>> data = {};
  await for (final rowGroup in reader.readRowGroups()) {
    print('Reading row group with ${rowGroup.rows.length} rows...');
    for (final row in rowGroup.rows) {
      final id = row['id'] as String;
      data[id] = row.toMap();
    }
  }
  // for (int i = 0; i < reader.numRows ~/ BATCH_SIZE; i++) {
  //   print('Reading batch ${i + 1} of ${reader.numRows ~/ BATCH_SIZE}');
  //   final rows = await reader.readRowGroup(i, maxRows: BATCH_SIZE);
  //   print('Batch ${i + 1} read. Number of rows in batch: ${rows.rows.length}');
  //   for (final row in rows.rows) {
  //     final id = row['id'] as String;
  //     data[id] = row.toMap();
  //   }
  // }
  return data;
}

Future<ParquetReader> _openParquetFile(String path) async {
  print('Opening Parquet file...');
  final File file = File(path);
  final bytes = await file.readAsBytes();
  return ParquetReader.fromBytes(bytes);
}
