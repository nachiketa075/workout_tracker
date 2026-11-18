import 'dart:convert';

import '../../../features/logging/domain/models/drop_stage.dart';

/// Drop stages as stored in the `drop_stages` column (null when none).
String? encodeDropStages(List<DropStage> drops) => drops.isEmpty
    ? null
    : jsonEncode([for (final drop in drops) drop.toJson()]);

List<DropStage> decodeDropStages(String? json) => json == null
    ? const []
    : [
        for (final raw in jsonDecode(json) as List)
          DropStage.fromJson(raw as Map<String, dynamic>),
      ];
