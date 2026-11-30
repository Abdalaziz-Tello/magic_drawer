import 'dart:convert';

import 'package:magic_sketch/features/magnet_drawing/domain/session_log.dart';

/// In-memory [LineSink] that keeps every line for inspection.
final class MemoryLineSink implements LineSink {
  final List<String> lines = [];
  int closeCount = 0;

  List<Map<String, Object?>> get events => [
    for (final l in lines) jsonDecode(l) as Map<String, Object?>,
  ];

  List<Map<String, Object?>> ofType(String type) => [
    for (final e in events)
      if (e['type'] == type) e,
  ];

  @override
  void writeLine(String line) => lines.add(line);

  @override
  Future<void> close() async => closeCount++;
}
