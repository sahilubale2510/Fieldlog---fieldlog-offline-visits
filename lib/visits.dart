import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';

class Visit {
  const Visit(
    this.shop,
    this.outcome,
    this.note,
    this.time, {
    this.photo,
    this.synced = false,
  });

  final String shop, outcome, note;
  final DateTime time;
  final Uint8List? photo;
  final bool synced;

  Visit.fromMap(Map row)
    : shop = row['shop'] as String,
      outcome = row['outcome'] as String,
      note = row['note'] as String,
      time = DateTime.fromMillisecondsSinceEpoch(row['time'] as int),
      photo = row['photo'] as Uint8List?,
      synced = row['synced'] as bool;

  Map<String, Object> toMap() => {
    'shop': shop,
    'outcome': outcome,
    'note': note,
    'time': time.millisecondsSinceEpoch,
    'photo': ?photo,
    'synced': synced,
  };
}

typedef SendVisit = Future<void> Function(int id, Visit visit);

class VisitLog extends ChangeNotifier {
  VisitLog(this._box, this._send);

  final Box<Map> _box;
  final SendVisit _send;
  Timer? _retry;
  bool _running = false;
  bool _requested = false;
  bool _disposed = false;

  List<Visit> forDay(DateTime day) {
    final visits = _box.values
        .map(Visit.fromMap)
        .where(
          (v) =>
              v.time.year == day.year &&
              v.time.month == day.month &&
              v.time.day == day.day,
        )
        .toList();
    visits.sort((a, b) => b.time.compareTo(a.time));
    return visits;
  }

  Future<void> save(Visit visit) async {
    // Wait for the local write before dismissing the form. Sync can wait.
    await _box.add(visit.toMap());
    if (_disposed) return;
    notifyListeners();
    unawaited(sync());
  }

  Future<void> sync() async {
    if (_disposed) return;
    if (_running) {
      _requested = true;
      return;
    }
    _running = true;
    _retry?.cancel();
    try {
      do {
        _requested = false;
        var failed = false;
        // Snapshot the keys. A new save during this pass requests another pass.
        // Yesterday's pending visits must be sent too.
        for (final id in _box.keys.cast<int>().toList()) {
          if (_disposed) return;
          final visit = Visit.fromMap(_box.get(id)!);
          if (visit.synced) continue;
          try {
            await _send(id, visit).timeout(const Duration(seconds: 10));
            if (_disposed) return;
            await _box.put(id, {...visit.toMap(), 'synced': true});
            if (!_disposed) notifyListeners();
          } on Exception {
            // Keep the durable row pending until the endpoint acknowledges it.
            failed = true;
          }
        }
        if (failed && !_requested && !_disposed) {
          _retry = Timer(const Duration(seconds: 10), sync);
        }
      } while (_requested && !_disposed);
    } finally {
      _running = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    super.dispose();
  }
}
