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

Future<Map<String, Map<String, dynamic>>> _parseParquet(String path) async {
  final ParquetTable table = await _readParquetFile(path);
  final Map<String, Map<String, dynamic>> data = {};
  for (int i = 0; i < table.numRows; i++) {
    final row = table.row(i);
    final id = row['id'] as String;
    data[id] = row.toMap();
  }
  return data;
}

Future<ParquetReader> _openParquetFile(String path) async {
  final File file = File(path);
  final bytes = await file.readAsBytes();
  return ParquetReader.fromBytes(bytes);
}

Future<ParquetTable> _readParquetFile(String path) async {
  final reader = await _openParquetFile(path);
  return await reader.readTable();
}
