import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:sqflite_common/sqlite_api.dart';
import '../journey_store.dart';
import 'contract.dart';

String _text(Object? value) => value is String ? value.trim() : '';
String _key(List<Object?> tuple) =>
    sha256.convert(utf8.encode(jsonEncode(tuple))).toString();
const _stale = '原目标、行动或来源已有变化，请回到知行重新核对。';

/// The native scope is reconstructed from the saved workspace. The WebView
/// sends identifiers, never an arbitrary record, prompt, SQL table or route.
class Exchange {
  Exchange(this.db);
  final Database db;
  static const table = JourneyStore.receipts;
  Future<void> _ensure() async {
    await db.execute('''CREATE TABLE IF NOT EXISTS $table(
      seq INTEGER PRIMARY KEY AUTOINCREMENT, goal TEXT NOT NULL, scope TEXT NOT NULL,
      module INTEGER NOT NULL, operation TEXT NOT NULL, source INTEGER, payload TEXT NOT NULL,
      title TEXT NOT NULL, created INTEGER NOT NULL)''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS ga_scope_idx ON $table(scope,module,seq)');
  }

  static Future<_Session> _read(DatabaseExecutor db, Document query) async {
    final rows = await db.query(JourneyStore.table, where: 'slot=1', limit: 1);
    if (rows.isEmpty) throw StateError(_stale);
    final root = JourneyStore.decode(rows.single['body'] as String);
    final g = (root['goals'] as List)
        .cast<Document>()
        .firstWhere((g) => g['id'] == root['id']);
    final a = g['act'] as Document;
    if (root['id'] != query['goal'] ||
        root['welcome'] == true ||
        g['demo'] == true ||
        !const ['active', 'blocked', 'wait', 'next'].contains(g['status']) ||
        g['rev'] != query['rev'] ||
        _text(g['fulfil']?['objectId']) != _text(query['objectId']) ||
        a['id'] != query['action'] ||
        a['name'] != query['name'] ||
        _text(g['sourceWarning']).isNotEmpty) throw StateError(_stale);
    return _Session(g, a);
  }

  Document _view(Document row) => {
        'id': row['seq'],
        'operation': row['operation'],
        'module': row['module'],
        'title': row['title'],
        'source': row['source'],
        'at': row['created'],
        ...jsonDecode(row['payload'] as String) as Document
      };

  Future<List<Document>> inbox(Document query) async {
    await _ensure();
    return db.transaction((tx) async {
      final session = await _read(tx, query);
      final rows = await tx.query(table,
          where: 'scope=? AND seq>?',
          whereArgs: [session.scope, query['since'] ?? 0],
          orderBy: 'seq',
          limit: 64);
      return rows.map(_view).toList();
    });
  }

  Future<WorkOrder> prepare(Document query, {BuildContext? context}) async {
    final module = query['module'] as int;
    final operation = query['operation'] as String? ??
        (module == 37
            ? '37.tree'
            : module == 49
                ? '49.2'
                : '$module.work');
    if (!operation.startsWith('$module.') ||
        !RegExp(r'^\d+\.(work|tree|\d+)$').hasMatch(operation))
      throw ArgumentError('Unknown operation');
    if (module < 1 || module > 63) throw ArgumentError('Invalid module');
    await _ensure();
    return db.transaction((tx) async {
      final session = await _read(tx, query);
      final g = session.goal, a = session.action;
      final shared = const {42, 52, 53, 58, 60}.contains(module);
      final investigation = const {'49.2', '49.7', '49.8'}.contains(operation);
      final previous = await tx.query(table,
          where: investigation
              ? "scope=? AND module=? AND operation IN ('49.2','49.7','49.8')"
              : shared
                  ? 'scope=? AND module=?'
                  : 'scope=? AND module=? AND operation=?',
          whereArgs: [
            session.scope,
            module,
            if (!shared && !investigation) operation
          ],
          orderBy: 'seq DESC',
          limit: 1);
      WorkResult? source;
      int sourceModule = 0;
      if (query['source'] != null) {
        final rows = await tx.query(table,
            where: 'scope=? AND seq=?',
            whereArgs: [session.scope, query['source']],
            limit: 1);
        if (rows.isEmpty) throw StateError(_stale);
        sourceModule = rows.single['module'] as int;
        source = WorkResult.fromJson(_view(rows.single));
      }
      final fact = (g['events'] as List)
          .cast<Document>()
          .where((e) =>
              e['act'] == a['id'] &&
              e['rev'] == g['rev'] &&
              e['withdrawn'] != true &&
              _text(e['objectId']) == _text(g['fulfil']?['objectId']) &&
              (e['result'] == true ||
                  e['fact'] == true ||
                  e['v2Import'] != null) &&
              _text(e['observed']).isNotEmpty)
          .firstOrNull;
      final need = _text(source?.data['need']);
      final at = g['at'];
      return WorkOrder(
        context: context, db: db, module: module, linkId: session.link(module),
        operation: operation,
        binding: {
          'goal': g['id'],
          'rev': g['rev'],
          'action': a['id'],
          'name': a['name'],
          'objectId': _text(g['fulfil']?['objectId'])
        },
        sourceId: source?.recordId ?? '', sourceText: source?.text ?? '',
        sourceModule: sourceModule, sourceData: source?.data ?? const {},
        goal: _text(g['title']), action: _text(a['name']),
        standard: _text(g['standard']),
        object: _text(g['fulfil']?['label']),
        stage: at is int && at >= 0 && at < (g['steps'] as List).length
            ? _text(g['steps'][at]['name'])
            : '',
        first: _text(source?.next).isEmpty ? _text(a['first']) : source!.next,
        need: need.isEmpty ? _text(a['need']) : need, proof: _text(a['proof']),
        // A suggestion is never forwarded as an observed outcome.
        fact: source?.kind == 'fact' ? source!.text : _text(fact?['observed']),
        date: _text(a['date']), time: _text(a['time']),
        previous: previous.isEmpty
            ? null
            : WorkResult.fromJson(_view(previous.single)),
        fingerprint: session.fingerprint,
      );
    });
  }

  Future<void> check(Document query, WorkOrder order) async {
    final state = await _read(db, query);
    if (state.fingerprint != order.fingerprint ||
        state.link(order.module) != order.linkId) throw StateError(_stale);
  }

  /// Once the module has saved, record against its *original* action even if
  /// the WebView was reloaded or the user switched goals while a child ran.
  Future<Document> record(
      Document query, WorkOrder order, String title, WorkResult result) async {
    if (result.text.trim().isEmpty) throw StateError('该功能尚未产生可带回的内容。');
    final scope = _key([
      query['goal'],
      query['rev'],
      _text(query['objectId']),
      query['action'],
      query['name']
    ]);
    if (_key([scope, order.module]) != order.linkId ||
        order.module != query['module']) throw StateError(_stale);
    final body = jsonEncode(result.toJson());
    return db.transaction((tx) async {
      final root = await tx.query(JourneyStore.table, where: 'slot=1');
      if (root.isEmpty ||
          !(JourneyStore.decode(root.single['body'] as String)['goals'] as List)
              .any((g) => g['id'] == query['goal'])) throw StateError(_stale);
      final source = query['source'];
      if (source != null &&
          (await tx.query(table,
                  where: 'seq=? AND scope=?', whereArgs: [source, scope]))
              .isEmpty) throw StateError(_stale);
      final last = await tx.query(table,
          where: 'scope=? AND module=? AND operation=?',
          whereArgs: [scope, order.module, order.operation],
          orderBy: 'seq DESC',
          limit: 1);
      if (last.isNotEmpty &&
          last.single['payload'] == body &&
          last.single['source'] == source) return _view(last.single);
      final row = <String, dynamic>{
        'goal': query['goal'],
        'scope': scope,
        'module': order.module,
        'operation': order.operation,
        'title': title,
        'source': source,
        'created': DateTime.now().millisecondsSinceEpoch,
        'payload': body
      };
      final seq = await tx.insert(table, row);
      return _view({...row, 'seq': seq});
    });
  }
}

class _Session {
  _Session(this.goal, this.action);
  final Document goal, action;
  String get scope => _key([
        goal['id'],
        goal['rev'],
        _text(goal['fulfil']?['objectId']),
        action['id'],
        action['name']
      ]);
  String link(int module) => _key([scope, module]);
  String get fingerprint => _key([
        scope,
        goal['status'],
        goal['title'],
        goal['standard'],
        goal['at'],
        goal['hold'],
        goal['slot'],
        goal['help'],
        action
      ]);
}
