import 'dart:io';

import 'package:chinese_vocab_scroller/hf/hf_handler.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:libbigdata/libbigdata.dart';

class VocabTile extends StatelessWidget {
  const new({super.key, required this.id});

  final String id;

  Future<Map<String, dynamic>> _loadData() async {
    final dataset = await datasetFile('data/train.parquet');
    final escapedId = id.replaceAll("'", "''");

    switch (await DataFrameIO.readParquet(Location.file(dataset.path))) {
      case Ok(value: final df):
        switch (await df.filter("id == '$escapedId'").limit(1).execute()) {
          case Ok(value: final entries):
            print('Entries for id $id: $entries');
            print(entries.toRows());
            return entries.toRows().isNotEmpty ? entries.toRows().first : {};
          case Err(:final error):
            print('filter failed for $id: $error');
        }
      case Err(:final error):
        print('could not read ${dataset.path}: $error');
    }

    throw Exception('Failed to load data for id $id');
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _loadData(),
      builder: (context, asyncSnapshot) {
        if (asyncSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: FCircularProgress());
        } else if (asyncSnapshot.hasError) {
          return Center(child: Text('Error: ${asyncSnapshot.error}'));
        } else if (asyncSnapshot.hasData) {
          final Map dataset = asyncSnapshot.data!;
          print('Dataset for id $id: ${dataset['hsk_level']}');
          return Center(
            child: Text('Dataset loaded with ${dataset.length} items.'),
          );
        }
        return const Placeholder();
      },
    );
  }
}
