import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/data/session_log_store.dart';

void main() {
  late Directory tmp;
  late SessionLogStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('session_log_test');
    store = SessionLogStore(root: () async => tmp);
  });

  tearDown(() => tmp.delete(recursive: true));

  test('sink appends lines in order and close flushes', () async {
    final sink = store.open('a');
    for (var i = 0; i < 1000; i++) {
      sink.writeLine('{"i":$i}');
    }
    await sink.close();
    sink.writeLine('ignored');
    await sink.close();

    final lines = await (await store.list()).single.readAsLines();
    expect(lines, [for (var i = 0; i < 1000; i++) '{"i":$i}']);
  });

  test('a small buffer flushes mid-session without reordering', () async {
    final sink = FileLineSink(
      store.directory().then((d) => File('${d.path}/b.jsonl')),
      maxBufferedChars: 10,
    );
    for (var i = 0; i < 50; i++) {
      sink.writeLine('line $i');
    }
    await sink.close();
    final lines = await File('${tmp.path}/magnet_sessions/b.jsonl')
        .readAsLines();
    expect(lines, [for (var i = 0; i < 50; i++) 'line $i']);
  });

  test('list is newest first and deleteAll empties it', () async {
    for (final id in ['20260101T000000Z-0001', '20261130T000000Z-0002']) {
      final s = store.open(id)..writeLine('{}');
      await s.close();
    }
    final names = [for (final f in await store.list()) f.uri.pathSegments.last];
    expect(names, [
      '20261130T000000Z-0002.jsonl',
      '20260101T000000Z-0001.jsonl',
    ]);
    await store.deleteAll();
    expect(await store.list(), isEmpty);
  });

  test('write failures are swallowed, not thrown', () async {
    final sink = FileLineSink(
      Future<File>.error(const FileSystemException('nope')),
    )..writeLine('x');
    await expectLater(sink.close(), completes);
  });
}
