import 'dart:convert';
import 'package:sqflite_common/sqlite_api.dart';

typedef Document = Map<String, dynamic>;

/// Project only a count to the WebView. Adjacent appointments do not overlap.
int countOverlaps(List<Document> events, int start, int end) {
  return events.where((event) {
    final from = event['startMs'], to = event['endMs'];
    return from is int && to is int && to > from && from < end && to > start;
  }).length;
}

/// The journal, actions, checks and routing decisions must commit together.
/// Keeps the host DB version unchanged. Never replace a damaged or newer record.
class JourneyStore {
  JourneyStore(this.database);
  final Future<Database> Function() database;
  static const table = 'goal_action_workspace';
  static const receipts = 'goal_action_receipts';
  static Document decode(String body) {
    final doc = jsonDecode(body) as Document;
    if (doc['schema'] != 1 ||
        doc['goals'] is! List ||
        doc['feedback'] is! List) {
      throw const FormatException('Unknown goal workspace');
    }
    final ids = <String>{}, sources = <String>{};
    for (final g in (doc['goals'] as List).cast<Document>()) {
      if (!ids.add(g['id'] as String) ||
          g['act'] is! Map ||
          g['events'] is! List ||
          (g['steps'] as List).isEmpty ||
          (g['origin'] != null && !sources.add(g['origin'] as String))) {
        throw const FormatException('Invalid or duplicated journey');
      }
    }
    if (!ids.contains(doc['id'])) throw const FormatException('Unknown goal');
    return doc;
  }

  Future<(int, Document?)> read() async {
    final db = await database();
    await db.execute(
        'CREATE TABLE IF NOT EXISTS $table (slot INTEGER PRIMARY KEY CHECK(slot=1), revision INTEGER NOT NULL, body TEXT NOT NULL)');
    final rows = await db.query(table, where: 'slot=1');
    if (rows.isEmpty) return (0, null);
    return (
      rows.single['revision'] as int,
      decode(rows.single['body'] as String)
    );
  }

  Future<int> save(int revision, Document data) async {
    final raw = jsonEncode(data);
    decode(raw);
    return (await database()).transaction((tx) async {
      final values = {'revision': revision + 1, 'body': raw};
      if (revision == 0) {
        await tx.insert(table, {'slot': 1, ...values});
      } else if (await tx.update(table, values,
              where: 'slot=1 AND revision=?', whereArgs: [revision]) !=
          1) {
        throw StateError('Workspace changed');
      }
      // A deleted goal must not leave another copy of its returned text.
      if ((await tx.rawQuery(
              "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
              [receipts]))
          .isNotEmpty) {
        final ids = (data['goals'] as List).map((g) => g['id']).toSet();
        for (final row
            in await tx.query(receipts, columns: ['goal'], distinct: true)) {
          if (!ids.contains(row['goal']))
            await tx
                .delete(receipts, where: 'goal=?', whereArgs: [row['goal']]);
        }
      }
      return revision + 1;
    });
  }
}

/// Use opaque IDs in Android's public notification list. No goal title, personal
/// record or AI transcript is passed outside the app.
Map<String, DateTime> desiredAlerts(Document state, DateTime now) {
  final alerts = <String, DateTime>{};
  for (final g in (state['goals'] as List).cast<Document>()) {
    if (g['alerts'] != true ||
        (g['sourceWarning'] as String? ?? '').isNotEmpty ||
        g['demo'] == true ||
        const ['done', 'closed', 'paused'].contains(g['status'])) continue;
    void add(Document a, {bool recovery = false}) {
      final day = a[recovery ? 'restDay' : 'date'],
          time = a[recovery ? 'restAt' : 'time'];
      if (day == null || time == null || time == '') return;
      final date = DateTime.tryParse('${day}T$time');
      if (date == null || !date.isAfter(now)) return;
      alerts['goal-action/${g['id']}/${a['id']}/${date.millisecondsSinceEpoch}'] =
          date;
    }

    final a = g['act'] as Document;
    final slot = g['slot'];
    final blocked = slot is Map &&
        slot['act'] == a['id'] &&
        slot['block'] is String &&
        (slot['block'] as String).isNotEmpty;
    if (g['help'] != null) {
      add(g['help'] as Document, recovery: true);
    } else if (!blocked &&
        const ['active', 'wait'].contains(g['status']) &&
        g['hold'] == null &&
        a['started'] == null &&
        (a['need'] == null || a['need'] == '' || a['checked'] == true) &&
        !(g['follows'] as List? ?? []).any((f) =>
            f['trial'] != null &&
            (g['trials'] as List? ?? [])
                .any((t) => t['id'] == f['trial'] && t['act'] == a['id']))) {
      add(a);
    }
    for (final f in (g['follows'] as List? ?? []).cast<Document>()) {
      add(f);
    }
  }
  return alerts;
}
