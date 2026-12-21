import 'dart:io';
import 'dart:typed_data';

import 'package:fieldlog/visits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

void main() {
  late Directory directory;
  late Box<Map> box;
  final today = DateTime(2026, 6, 15, 10);
  final visit = Visit(
    'Corner Store',
    'Order placed',
    'Two boxes',
    today,
    photo: Uint8List.fromList([1, 2, 3]),
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp();
    Hive.init(directory.path);
    box = await Hive.openBox<Map>('visits');
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'a failed visit survives reopening and is acknowledged only once',
    () async {
      final offline = VisitLog(box, (_, _) async => throw Exception('Offline'));
      await offline.save(visit);
      await Future<void>.delayed(Duration.zero);
      expect(offline.forDay(today).single.synced, isFalse);
      offline.dispose();
      await box.close();

      box = await Hive.openBox<Map>('visits');
      final received = <int>[];
      final online = VisitLog(box, (id, v) async => received.add(id));
      expect(online.forDay(today).single.note, 'Two boxes');
      await online.sync();
      await online.sync();
      expect(received, [0]);
      expect(online.forDay(today).single.synced, isTrue);
      expect(online.forDay(today).single.photo, visit.photo);
      online.dispose();
    },
  );

  test('the date filter never excludes an older visit from retry', () async {
    final yesterday = DateTime(2026, 6, 14, 23, 59);
    await box.add(Visit('Old shop', 'Shop closed', '', yesterday).toMap());
    await box.add(visit.toMap());
    final sent = <String>[];
    final log = VisitLog(box, (id, v) async => sent.add(v.shop));
    expect(log.forDay(today).single.shop, 'Corner Store');
    await log.sync();
    expect(sent, ['Old shop', 'Corner Store']);
    expect(log.forDay(yesterday).single.synced, isTrue);
    log.dispose();
  });
}
