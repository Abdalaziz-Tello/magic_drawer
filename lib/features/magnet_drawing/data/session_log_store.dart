import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/session_log.dart';

/// Appends lines to a file, batching writes so the sensor callback never
/// waits on disk. Write errors are logged once and further lines dropped:
/// a failing log must never break drawing.
final class FileLineSink implements LineSink {
  FileLineSink(
    this._file, {
    this.flushInterval = const Duration(seconds: 2),
    this.maxBufferedChars = 64 * 1024,
  }) {
    // The file may fail before the first flush awaits it; that error is
    // handled in _flush, so don't let it surface as an unhandled one.
    _file.ignore();
    _timer = Timer.periodic(flushInterval, (_) => _flush());
  }

  final Future<File> _file;
  final Duration flushInterval;
  final int maxBufferedChars;
  final StringBuffer _buffer = StringBuffer();
  late final Timer _timer;
  Future<void> _pending = Future.value();
  bool _closed = false;
  bool _failed = false;

  @override
  void writeLine(String line) {
    if (_closed || _failed) return;
    _buffer
      ..write(line)
      ..write('\n');
    if (_buffer.length >= maxBufferedChars) _flush();
  }

  void _flush() {
    if (_buffer.isEmpty || _failed) return;
    final chunk = _buffer.toString();
    _buffer.clear();
    // Chained so appends never overlap and keep their order.
    _pending = _pending.then((_) async {
      if (_failed) return;
      try {
        final f = await _file;
        await f.writeAsString(chunk, mode: FileMode.append, flush: true);
      } on Object catch (e, st) {
        _failed = true;
        debugPrint('Session log write failed: $e\n$st');
      }
    });
  }

  @override
  Future<void> close() {
    if (_closed) return _pending;
    _closed = true;
    _timer.cancel();
    _flush();
    return _pending;
  }
}

/// Session logs stored under the app's documents directory.
final class SessionLogStore {
  SessionLogStore({Future<Directory> Function()? root})
    : _root = root ?? getApplicationDocumentsDirectory;

  static const extension = '.jsonl';

  final Future<Directory> Function() _root;

  Future<Directory> directory() async {
    final dir = Directory('${(await _root()).path}/magnet_sessions');
    return dir.create(recursive: true);
  }

  /// Sink writing to `<sessionId>.jsonl`.
  FileLineSink open(String sessionId) => FileLineSink(
    directory().then((d) => File('${d.path}/$sessionId$extension')),
  );

  /// Session files, newest first (ids sort by start time).
  Future<List<File>> list() async {
    final dir = await directory();
    final files = [
      await for (final e in dir.list())
        if (e is File && e.path.endsWith(extension)) e,
    ]..sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  Future<void> deleteAll() async {
    for (final f in await list()) {
      await f.delete();
    }
  }
}

/// Model and OS of the running device, for per-device analysis.
Future<Map<String, Object?>> readDeviceInfo() async {
  final plugin = DeviceInfoPlugin();
  if (Platform.isAndroid) {
    final a = await plugin.androidInfo;
    return {
      'platform': 'android',
      'manufacturer': a.manufacturer,
      'model': a.model,
      'device': a.device,
      'osVersion': a.version.release,
      'sdkInt': a.version.sdkInt,
      'isPhysicalDevice': a.isPhysicalDevice,
    };
  }
  if (Platform.isIOS) {
    final i = await plugin.iosInfo;
    return {
      'platform': 'ios',
      'model': i.utsname.machine,
      'modelName': i.modelName,
      'osVersion': i.systemVersion,
      'isPhysicalDevice': i.isPhysicalDevice,
    };
  }
  return {
    'platform': Platform.operatingSystem,
    'osVersion': Platform.operatingSystemVersion,
  };
}
