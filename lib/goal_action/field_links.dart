import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../action_mind/action_mind_dao.dart';
import '../action_mind/action_mind_models.dart';
import '../behavior_tracking/behavior_tracking_dao.dart';
import '../behavior_tracking/behavior_tracking_models.dart';
import '../data/db.dart';
import '../woop_action_engine/woop_action_dao.dart';
import '../woop_action_engine/woop_action_engine_home_page.dart';
import '../woop_action_engine/woop_action_models.dart';
import 'journey_store.dart';

// Binding rows contain only IDs, fingerprints and timestamps.
const _table = 'goal_action_field_links';
const _targets = {
  'card': 'woop_action_cards',
  'plan': 'action_mind_plans',
  'log': 'woop_action_plan_logs',
  'review': 'action_mind_reviews',
  'observation': BehaviorTrackingDao.tableName,
};
String _hash(Object? data) =>
    sha256.convert(utf8.encode(jsonEncode(data))).toString();
String _str(Object? value) => value is String ? value.trim() : '';
String _summary(List<Object?> fields) =>
    fields.map(_str).where((s) => s.isNotEmpty).toSet().join(' · ');

class _Conflict implements Exception {
  final String message;
  const _Conflict(this.message);
}

const _stale = _Conflict('原行动或关联记录有变化，请返回后重新核对。');

/// Atomic native record and binding, using DAO schema + serializers.
/// Never call DAO methods using a global DB handle inside a transaction.
Future<Document?> fieldLinks(Document m,
    {BuildContext? context, Database? database}) async {
  try {
    final db = database ?? await AppDatabase.instance();
    final op = m['op'];
    if (op == 'pick') {
      await db.transaction((tx) => _scope(tx, m));
      if (context == null || !context.mounted) return null;
      return _pick(context, db, m['module'] as int);
    }
    if (!const ['inspect', 'publish', 'return', 'openCard'].contains(op))
      throw ArgumentError();
    await db.execute('''CREATE TABLE IF NOT EXISTS $_table (
      goal TEXT NOT NULL, action TEXT NOT NULL, kind TEXT NOT NULL,
      event TEXT NOT NULL, native INTEGER NOT NULL, scope TEXT NOT NULL,
      created INTEGER NOT NULL, PRIMARY KEY(goal,action,kind,event),
      UNIQUE(kind,native))''');
    if (op == 'publish' || op == 'return') {
      if (m['confirm'] != true) throw const _Conflict('请先核对要分享的字段。');
      if (m['card'] == true || m['log'] == true)
        await WoopActionDao().ensureTables(db: db);
      if (m['plan'] == true || m['review'] == true)
        await ActionMindDao().ensureTables(db: db);
      if (m['observation'] == true)
        await BehaviorTrackingDao().ensureTables(db);
    }
    final session = await db.transaction((tx) async {
      final state = await _scope(tx, m);
      await state.read();
      if (op == 'publish' || op == 'return') {
        if (m['token'] != state.token) throw _stale;
        if (op == 'publish') {
          await state.publish(m);
        } else {
          await state.record(m);
        }
        await state.read();
      }
      return state;
    });
    if (op == 'openCard') {
      final card = session.rows['card'];
      if (context == null ||
          !context.mounted ||
          card == null ||
          m['token'] != session.token) throw _stale;
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) =>
              WoopActionCardDetailPage(card: WoopActionCard.fromDb(card))));
      return null;
    }
    return session.view();
  } on _Conflict catch (e) {
    return {'conflict': e.message};
  }
}

Future<_Scope> _scope(Transaction tx, Document m) async {
  final r = await tx.query(JourneyStore.table, where: 'slot=1', limit: 1);
  if (r.isEmpty) throw _stale;
  final root = JourneyStore.decode(r.first['body'] as String);
  final id = root['id'];
  if (id != m['goal']) throw _stale;
  final g =
      (root['goals'] as List).cast<Document>().firstWhere((g) => g['id'] == id);
  final a = g['act'] as Document;
  if (g['demo'] == true ||
      !const ['active', 'blocked', 'next', 'wait'].contains(g['status']) ||
      g['rev'] != m['rev'] ||
      _str(g['fulfil']?['objectId']) != _str(m['objectId']) ||
      a['id'] != m['action'] ||
      a['name'] != m['name']) throw _stale;
  final key = _str(m['event']);
  final e = key.isEmpty
      ? null
      : (g['events'] as List)
          .cast<Document>()
          .where((e) =>
              e['id'] == key &&
              e['result'] == true &&
              e['rev'] == g['rev'] &&
              e['withdrawn'] != true &&
              _str(e['objectId']) == _str(m['objectId']))
          .firstOrNull;
  if (key.isNotEmpty && e == null) throw _stale;
  final original = e?['fieldAction'];
  if (original != null &&
      (original is! Document ||
          original['id'] != e?['act'] ||
          original['name'] != e?['what'])) throw _stale;
  return _Scope(tx, g, original ?? a, e, r.first['revision'] as int);
}

class _Scope {
  _Scope(this.tx, this.g, this.a, this.event, this.revision);
  final Transaction tx;
  final Document g, a;
  final Document? event;
  final int revision;
  final Map<String, Map<String, Object?>> rows = {};
  final Set<String> removed = {}, different = {};
  final List<Document> feedback = [];
  String get gid => g['id'] as String;
  String get aid => (event?['act'] ?? a['id']) as String;
  String get eid => _str(event?['id']);
  String get signature => _hash([
        g['rev'],
        _str(g['fulfil']?['objectId']),
        g['title'],
        g['standard'],
        a['name'],
        a['first'],
        a['proof'],
        a['ifThen'],
        a['date'],
        a['time']
      ]);
  String get token => _hash([
        gid,
        aid,
        eid,
        revision,
        signature,
        rows,
        removed.toList(),
        different.toList(),
        feedback
      ]);
  bool get sameAction =>
      aid == a['id'] && (event == null || event?['what'] == a['name']);
  bool get canPublish =>
      event == null &&
      g['status'] == 'active' &&
      g['hold'] == null &&
      (a['need'] == null || a['need'] == '' || a['checked'] == true) &&
      !(g['slot']?['act'] == aid && _str(g['slot']?['block']).isNotEmpty) &&
      g['help'] == null;
  String get cue => _str(a['ifThen']?['when']);
  String get response => _str(a['ifThen']?['response']);
  String get schedule => _summary([a['date'], a['time']]);
  String get actual => _summary([event?['kind'], event?['observed']]);
  // The source page may revise the same row in place. Preserve the old
  // attempt's history without ascribing that result to a different plan.
  bool _matches(String kind, Map<String, Object?> row) {
    if (kind == 'card') {
      return row['title'] == _str(a['name']) &&
          row['wish'] == _str(g['title']) &&
          row['outcome'] == _str(a['proof']) &&
          row['plan_if'] == cue &&
          row['plan_then'] == response;
    }
    if (kind == 'plan') {
      return row['action'] == _str(a['name']) &&
          row['standard_action'] == _str(a['proof']) &&
          row['minimum_action'] ==
              (response.isEmpty ? _str(a['first']) : response) &&
          row['trigger'] == (schedule.isEmpty ? cue : schedule) &&
          row['obstacle_plan'] == _str(a['ifThen']?['text']);
    }
    return true;
  }

  Future<void> read() async {
    rows.clear();
    removed.clear();
    different.clear();
    feedback.clear();
    final links = await tx.query(_table,
        where: "goal=? AND action=? AND (event='' OR event=?)",
        whereArgs: [gid, aid, eid],
        orderBy: 'kind');
    for (final link in links) {
      final kind = link['kind'] as String;
      final t = _targets[kind]!;
      final native = await tx.query(t,
          where: 'id=?', whereArgs: [link['native']], limit: 1);
      if (native.isEmpty ||
          native.first['deleted_at_ms'] != null ||
          native.first['created_at_ms'] != link['created']) {
        removed.add(kind);
      } else if (link['event'] == '' &&
          (!sameAction ||
              signature != link['scope'] ||
              !_matches(kind, native.first))) {
        different.add(kind);
      } else {
        rows[kind] = native.first;
      }
    }
    if (event == null) {
      if (rows.containsKey('card')) {
        await _collect(
            'woop_action_plan_logs', 'card_id', rows['card']!['id'], 'log');
        await _collect(
            'woop_action_reviews', 'card_id', rows['card']!['id'], 'woop');
      }
      if (rows.containsKey('plan'))
        await _collect(
            'action_mind_reviews', 'plan_id', rows['plan']!['id'], 'review');
    }
  }

  Future<void> _collect(
      String table, String key, Object? id, String kind) async {
    // Outbound observations must not appear as new inbound feedback.
    final records = await tx.rawQuery('''SELECT t.* FROM $table t
      WHERE t.$key = ? AND NOT EXISTS(SELECT 1 FROM $_table l WHERE l.kind=? AND l.native=t.id)
      ORDER BY t.created_at_ms DESC,t.id DESC LIMIT 5''', [id, kind]);
    for (final r in records) {
      final source = kind == 'review'
          ? '行动心理复盘'
          : kind == 'log'
              ? 'WOOP 执行日志'
              : 'WOOP 复盘';
      final fact = switch (kind) {
        'log' => _summary([
            r['result'] == 'done'
                ? '已记录执行预案'
                : r['result'] == 'missed'
                    ? '预案未触发或未执行'
                    : '预案效果待核对',
            r['action_text'],
            r['note']
          ]),
        'review' =>
          _summary([r['completed'] == 1 ? '已标记执行' : '未标记完成', r['gap']]),
        _ => _summary([r['actual_event'], r['plan_worked']]),
      };
      final change =
          _str(kind == 'review' ? r['next_if_then'] : r['next_adjustment']);
      if (fact.isNotEmpty || change.isNotEmpty)
        feedback.add({
          'source': source,
          'key': '$kind-${r['id']}-${r['created_at_ms']}',
          'text': fact,
          'change': change,
          'at': r['created_at_ms']
        });
    }
  }

  Document view() => {
        'token': token,
        'publish': canPublish,
        'removed': removed.toList(),
        'different': different.toList(),
        for (final kind in rows.keys) kind: rows[kind]!['id'],
        'feedback': feedback,
        'completed': rows['plan']?['status'] == 'completed',
        'cardActive': rows['card']?['status'] == 'active',
        'planActive': rows['plan']?['status'] == 'active',
        'cue': cue,
        'response': response,
        'trigger': schedule,
        'actual': actual,
        if (event != null) ...{
          'what': event!['what'],
          'did': event!['did'] == true,
          'kind': event!['kind'],
          'at': event!['at']
        }
      };
  Future<void> _add(String kind, Map<String, Object?> data) async {
    if (removed.contains(kind) ||
        different.contains(kind) ||
        rows.containsKey(kind)) throw _stale;
    final id = await tx.insert(_targets[kind]!, data);
    await tx.insert(_table, {
      'kind': kind,
      'goal': gid,
      'action': aid,
      'event': eid,
      'native': id,
      'created': data['created_at_ms'],
      'scope': signature
    });
  }

  Future<void> publish(Document m) async {
    if (!canPublish || m['card'] != true && m['plan'] != true) throw _stale;
    final now = DateTime.now().millisecondsSinceEpoch;
    final name = _str(a['name']);
    if (name.isEmpty) throw _stale;
    if (m['card'] == true) {
      if (cue.isEmpty || response.isEmpty)
        throw const _Conflict('请先设置遇到障碍时的预案。');
      await _add(
          'card',
          WoopActionCard(
                  createdAtMs: now,
                  updatedAtMs: now,
                  source: 'zhixing',
                  title: name,
                  wish: _str(g['title']),
                  outcome: _str(a['proof']),
                  obstacle: cue,
                  planIf: cue,
                  planThen: response,
                  firstAction: response,
                  modelLabel: '本人选择 · 知行',
                  fromFallback: false)
              .toDbMap());
    }
    if (m['plan'] == true) {
      final first = _str(a['first']);
      if (schedule.isEmpty && cue.isEmpty)
        throw const _Conflict('先给行动安排日期或触发条件。');
      final plan = ActionMindPlan(
          createdAtMs: now,
          updatedAtMs: now,
          trigger: schedule.isNotEmpty ? schedule : cue,
          action: name,
          minimumAction: response.isNotEmpty ? response : first,
          obstaclePlan: _str(a['ifThen']?['text']),
          standardAction: _str(a['proof']));
      await _add('plan', plan.toJson()..remove('id'));
    }
  }

  Future<void> record(Document m) async {
    final e = event;
    if (e == null || !['observation', 'log', 'review'].any((k) => m[k] == true))
      throw _stale;
    final ms = e['at'] as int;
    final at = DateTime.fromMillisecondsSinceEpoch(ms);
    if (m['observation'] == true) {
      if (e['did'] != true) throw const _Conflict('尚未发生的行为不会记入行为观察。');
      final record = BehaviorTrackingRecord.blank(primaryLayer: '行为层面')
          .copyWith(
              createdAtMs: ms,
              updatedAtMs: ms,
              recordDateMs:
                  DateTime(at.year, at.month, at.day).millisecondsSinceEpoch,
              category: '知行',
              title: _str(e['what']),
              behavior: _str(e['what']),
              outcome: _str(e['observed']),
              completionState: _str(e['kind']),
              source: 'zhixing');
      await _add('observation', record.toMap()..remove('id'));
    }
    if (m['log'] == true) {
      final card = rows['card'];
      if (card == null ||
          card['status'] != 'active' ||
          !const ['done', 'missed'].contains(m['execution'])) throw _stale;
      await _add(
          'log',
          WoopActionPlanLog(
                  cardId: card['id'] as int,
                  createdAtMs: ms,
                  triggerText: cue,
                  actionText: response,
                  result: m['execution'] as String,
                  note: actual)
              .toDbMap());
    }
    if (m['review'] == true) {
      final plan = rows['plan'];
      if (plan == null || plan['status'] != 'active') throw _stale;
      final completed = e['did'] == true && e['kind'] == '做完了';
      final review = ActionMindReview(
          planId: plan['id'] as int,
          createdAtMs: ms,
          completed: completed,
          gap: actual);
      await _add(
          'review',
          review.toJson()
            ..remove('id')
            ..['completed'] = completed ? 1 : 0);
      if (completed)
        await tx.update(
            'action_mind_plans',
            {
              'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
              'status': 'completed'
            },
            where: 'id=?',
            whereArgs: [plan['id']]);
    }
  }
}

// The native picker keeps unselected observations, self-labels and ratings
// outside the WebView. Only the displayed subset of one item is returned.
Future<List<Document>> nativeObservations(Database db, int module) async {
  if (module == 22) {
    final records =
        await BehaviorTrackingDao(database: () async => db).recent(limit: 120);
    return [
      for (final r in records)
        if (r.source != 'zhixing' &&
            _summary([r.behavior, r.outcome, r.title]).isNotEmpty)
          {
            'source': '行为观察',
            'key': 'record-${r.id}-${r.createdAtMs}',
            'at': r.recordDateMs,
            'text': _summary([r.title, r.behavior, r.outcome]),
            'change': ''
          }
    ];
  }
  String? raw;
  if (module == 35) {
    final home = await getApplicationDocumentsDirectory();
    final f =
        File('${home.path}${Platform.pathSeparator}change_lab_state_v1.json');
    if (await f.exists()) raw = await f.readAsString();
  } else if (module == 40) {
    final r = await db.query('notify_config',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['self_evidence.state.v1'],
        limit: 1);
    if (r.isNotEmpty) raw = r.first['value'] as String?;
  } else {
    throw ArgumentError();
  }
  if (raw == null || raw.isEmpty) return [];
  final data = jsonDecode(raw) as Document;
  final entries = data[module == 35 ? 'taskRuns' : 'cards'] as List?;
  final out = <Document>[];
  for (final r in (entries ?? []).whereType<Document>()) {
    final text = module == 35
        ? _summary([r['actionText'], r['afterText']])
        : _str(r['behavior']);
    final at =
        DateTime.tryParse(_str(r[module == 35 ? 'createdAt' : 'created_at']));
    if (text.isEmpty || at == null) continue;
    out.add({
      'source': module == 35 ? '改变实验室' : '自我证据',
      'key': '$module-${at.microsecondsSinceEpoch}',
      'at': at.millisecondsSinceEpoch,
      'text': text,
      'change': module == 35 ? _str(r['actionText']) : ''
    });
  }
  out.sort((a, b) => (b['at'] as int).compareTo(a['at'] as int));
  return out.take(120).toList();
}

Future<Document?> _pick(BuildContext context, Database db, int module) async {
  final choices = await nativeObservations(db, module);
  if (!context.mounted) return null;
  return showModalBottomSheet<Document>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
          child: SizedBox(
              height: MediaQuery.sizeOf(c).height * .72,
              child: Column(children: [
                ListTile(
                    title: Text('从${const {
                      22: '行为观察',
                      35: '改变实验室',
                      40: '自我证据'
                    }[module]}选取一条'),
                    subtitle: const Text('只带回你点选的这段内容，回到知行后再决定是否保存。'),
                    trailing: IconButton(
                        onPressed: () => Navigator.pop(c),
                        icon: const Icon(Icons.close),
                        tooltip: '关闭')),
                Expanded(
                    child: choices.isEmpty
                        ? const Center(child: Text('暂无可选记录'))
                        : ListView.separated(
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemCount: choices.length,
                            itemBuilder: (_, i) {
                              final choice = choices[i];
                              final at = DateTime.fromMillisecondsSinceEpoch(
                                  choice['at'] as int);
                              return ListTile(
                                  title: Text(choice['text'] as String),
                                  subtitle: Text(MaterialLocalizations.of(c)
                                      .formatMediumDate(at)),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => Navigator.pop(c, choice));
                            }))
              ]))));
}
