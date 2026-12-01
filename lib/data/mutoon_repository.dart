import 'dart:convert';
import 'package:flutter/services.dart';

import '../models/mutoon.dart';

class MutoonRepository {
  MutoonRepository._();
  static final MutoonRepository instance = MutoonRepository._();

  final Map<String, List<MutoonBlock>> _cache = {};

  Future<List<MutoonBlock>> loadBlocks(String textAsset) async {
    final cached = _cache[textAsset];
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(textAsset);
    final list = jsonDecode(raw) as List<dynamic>;
    final blocks = list
        .map((e) => MutoonBlock.fromJson(e as Map<String, dynamic>))
        .toList();
    _cache[textAsset] = blocks;
    return blocks;
  }
}
