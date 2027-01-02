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

  Future<WorkOrder> prepare(Document query,
      {BuildContext? context,
      bool original = false,
      void Function(String)? collectExcerpt}) async {
    final module = query['module'] as int;
    final operation = original
        ? '$module.original'
        : query['operation'] as String? ??
            (module == 37
                ? '37.tree'
                : module == 49
                    ? '49.2'
                    : '$module.work');
    if (!operation.startsWith('$module.') ||
        !original && !RegExp(r'^\d+\.(work|tree|\d+)$').hasMatch(operation))
      throw ArgumentError('Unknown operation');
    if (module < 1 || module > 63) throw ArgumentError('Invalid module');
    await _ensure();
    return db.transaction((tx) async {
      final session = await _read(tx, query);
      final g = session.goal, a = session.action;
      final shared = !original && const {42, 52, 53, 58, 60}.contains(module);
      final investigation = const {'49.2', '49.7', '49.8'}.contains(operation);
      final previous = await tx.query(table,
          where: investigation
              ? "scope=? AND module=? AND operation IN ('49.2','49.7','49.8')"
              : shared
                  ? 'scope=? AND module=? AND operation<>?'
                  : 'scope=? AND module=? AND operation=?',
          whereArgs: [
            session.scope,
            module,
            if (shared) '$module.original' else if (!investigation) operation
          ],
          orderBy: 'seq DESC',
          // One action can have several attempts. A user may revisit an
          // earlier observation after reflecting on a more recent one.
          limit: module == 42 ? null : 1);
      WorkResult? source;
      int sourceModule = 0;
      final sourceSeq = query['source'];
      var sourceScope = session.scope;
      if (sourceSeq != null) {
        if (sourceSeq is! int || sourceSeq < 1) throw StateError(_stale);
        // An old experiment can be checked only from its immediate successor.
        // The target cannot supply another goal's or another stage's source.
        final prior = session.priorTrialScope(operation, sourceSeq);
        if (prior != null) sourceScope = prior;
        if (session.isWithdrawn(sourceSeq)) throw StateError(_stale);
        final rows = await tx.query(table,
            where: 'scope=? AND seq=?',
            whereArgs: [sourceScope, sourceSeq],
            limit: 1);
        if (rows.isEmpty) throw StateError(_stale);
        sourceModule = rows.single['module'] as int;
        source = WorkResult.fromJson(_view(rows.single));
        if (sourceScope != session.scope &&
            (rows.single['operation'] != '35.1' ||
                sourceModule != 35 ||
                _text(source.data['reviewId']).isEmpty ||
                _text(source.data['trialId']).isEmpty ||
                source.recordId != source.data['trialId'] ||
                !session.matchesTrial(sourceSeq, source.data))) {
          throw StateError(_stale);
        }
      }
      final fact = session.latestOutcome;
      final observed = _text(source?.data['observed']);
      // Only an explicit observation for this exact later trial can prefill
      // its comparison. Never copy the failure that motivated the trial.
      final checkingTrial = sourceModule == 35 && operation == '46.7';
      final linkedOutcome = checkingTrial &&
          sourceScope != session.scope &&
          fact?['trialSource'] == sourceSeq &&
          fact?['result'] == true &&
          fact?['did'] == true &&
          fact?['actionName'] == a['name'] &&
          fact?['stage'] == session.stage &&
          fact?['v2Import'] == null &&
          fact?['source'] == null &&
          fact?['transfer'] == null;
      final observation = checkingTrial
          ? (linkedOutcome ? _text(fact?['observed']) : '')
          : source?.kind == 'fact'
              ? (observed.isEmpty ? source!.text : observed)
              : (sourceModule == 46 && module == 42)
                  ? observed
                  : _text(fact?['observed']);
      final attempt = source?.kind == 'fact'
          ? _key([session.scope, 'receipt', sourceSeq])
          : sourceModule == 46 && module == 42
              ? (_text(source?.data['attempt']).isEmpty
                  ? _key([session.scope, 'receipt', sourceSeq])
                  : _text(source?.data['attempt']))
              : session.attempt;
      WorkResult? previousResult;
      for (final row in previous) {
        final result = WorkResult.fromJson(_view(row));
        if (module == 42) {
          if (session.isWithdrawn(row['seq'] as int)) continue;
          // Legacy cards predate the attempt key. Only use one when the
          // latest known event was already present at the time of save.
          final eventTime = fact?['at'];
          final legacy = !result.data.containsKey('attempt') &&
              source == null &&
              eventTime is int &&
              eventTime <= (row['created'] as int);
          if (!legacy && _text(result.data['attempt']) != attempt) continue;
        }
        previousResult = result;
        break;
      }
      final need = _text(source?.data['need']);
      final at = g['at'];
      return WorkOrder(
        context: context, db: db, module: module, linkId: session.link(module),
        collectExcerpt: original ? collectExcerpt : null,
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
        sourceSeq: sourceSeq as int?, sourceScope: sourceScope,
        reviewLink: _key([sourceScope, 42]), attempt: attempt,
        goal: _text(g['title']), action: _text(a['name']),
        standard: _text(g['standard']),
        object: _text(g['fulfil']?['label']),
        stage: at is int && at >= 0 && at < (g['steps'] as List).length
            ? _text(g['steps'][at]['name'])
            : '',
        first: _text(source?.next).isEmpty ? _text(a['first']) : source!.next,
        need: need.isEmpty ? _text(a['need']) : need, proof: _text(a['proof']),
        // A suggestion is never forwarded as an observed outcome.
        fact: observation,
        date: _text(a['date']), time: _text(a['time']),
        previous: previousResult,
        fingerprint: session.fingerprint,
      );
    });
  }

  Future<void> check(Document query, WorkOrder order) async {
    final state = await _read(db, query);
    if (query['module'] != order.module ||
        query['operation'] != null && query['operation'] != order.operation ||
        query['source'] != order.sourceSeq ||
        (order.sourceSeq != null &&
            order.sourceScope != state.scope &&
            !state.matchesTrial(order.sourceSeq!, order.sourceData)) ||
        (order.sourceSeq != null &&
            (state.isWithdrawn(order.sourceSeq!) ||
                (state.priorTrialScope(order.operation, order.sourceSeq!) ??
                        state.scope) !=
                    order.sourceScope)) ||
        state.fingerprint != order.fingerprint ||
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
        order.module != query['module'] ||
        query['operation'] != null && query['operation'] != order.operation ||
        order.sourceSeq != query['source']) throw StateError(_stale);
    final body = jsonEncode(result.toJson());
    return db.transaction((tx) async {
      final root = await tx.query(JourneyStore.table, where: 'slot=1');
      if (root.isEmpty ||
          !(JourneyStore.decode(root.single['body'] as String)['goals'] as List)
              .any((g) => g['id'] == query['goal'])) throw StateError(_stale);
      final source = query['source'];
      if (source != null &&
          (await tx.query(table,
                  where: 'seq=? AND scope=?',
                  whereArgs: [source, order.sourceScope]))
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
  Iterable<Document> get events => (goal['events'] as List).cast<Document>();
  bool isWithdrawn(int seq) => events.any((e) =>
      e['withdrawn'] == true &&
      (e['transfer']?['id'] == seq || e['appliedReceipt'] == seq));

  String get stage {
    final index = goal['at'], steps = goal['steps'] as List;
    return index is int && index >= 0 && index < steps.length
        ? _text(steps[index]['name'])
        : '';
  }

  bool matchesTrial(int seq, Document data) {
    final r = events
        .where((e) => e['transfer']?['id'] == seq)
        .firstOrNull?['transfer'];
    return action['trialSource'] == seq &&
        action['first'] == data['response'] &&
        action['proof'] == data['check'] &&
        r?['module'] == 35 &&
        r['operation'] == '35.1' &&
        r['recordId'] == data['trialId'] &&
        r['data']?['reviewId'] == data['reviewId'] &&
        r['data']?['trialId'] == data['trialId'];
  }

  // A new result with no description must not inherit an older observation.
  Document? get latestOutcome => events
      .where((e) =>
          e['act'] == action['id'] &&
          e['rev'] == goal['rev'] &&
          (e['stage'] == null || e['stage'] == stage) &&
          (e['actionName'] == null || e['actionName'] == action['name']) &&
          (e['fieldAction']?['name'] == null ||
              e['fieldAction']['name'] == action['name']) &&
          e['withdrawn'] != true &&
          _text(e['objectId']) == _text(goal['fulfil']?['objectId']) &&
          (e['result'] == true || e['fact'] == true || e['v2Import'] != null))
      .firstOrNull;
  String get attempt {
    final e = latestOutcome;
    if (e == null) return '';
    if (e['appliedReceipt'] is int)
      return _key([scope, 'receipt', e['appliedReceipt']]);
    return _key([scope, 'event', e['id'], e['at'], e['kind'], e['observed']]);
  }

  String? priorTrialScope(String op, int seq) {
    if (op != '46.7' ||
        _text(action['previous']).isEmpty ||
        action['previous'] == action['id']) return null;
    final e = events.where((e) => e['transfer']?['id'] == seq).firstOrNull;
    if (e == null || e['act'] != action['previous']) return null;
    final at = goal['at'], steps = goal['steps'] as List;
    if (at is! int ||
        at < 0 ||
        at >= steps.length ||
        e['stage'] != steps[at]['name'] ||
        e['rev'] != goal['rev'] ||
        _text(e['objectId']) != _text(goal['fulfil']?['objectId']) ||
        _text(e['actionName']).isEmpty ||
        e['withdrawn'] == true ||
        e['transfer']['operation'] != '35.1') throw StateError(_stale);
    return _key([
      goal['id'],
      goal['rev'],
      _text(e['objectId']),
      e['act'],
      e['actionName']
    ]);
  }

  String get fingerprint => _key([
        scope,
        goal['status'],
        goal['title'],
        goal['standard'],
        goal['at'],
        stage,
        goal['hold'],
        goal['slot'],
        goal['help'],
        attempt,
        action
      ]);
}
