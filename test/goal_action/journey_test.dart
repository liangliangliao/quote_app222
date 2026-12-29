import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/goal_action/journey_store.dart';
import 'package:quote_app/goal_action/journey_services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Document sample() => {
      'schema': 1,
      'id': 'g1',
      'feedback': [],
      'goals': <Document>[
        {
          'id': 'g1',
          'status': 'active',
          'events': [],
          'alerts': true,
          'steps': ['first'],
          'act': <String, dynamic>{
            'id': 'a1',
            'name': 'private content',
            'date': '2031-01-02',
            'time': '09:30'
          },
          'origin': 'mentor-4'
        }
      ]
    };

void main() {
  sqfliteFfiInit();

  test('blocked travel silences only its own action; stale origin silences all',
      () {
    final doc = sample(), g = doc['goals'][0] as Document;
    final slot = {'act': 'a1', 'block': 'limit'};
    g['slot'] = slot;
    g['follows'] = [
      {'id': 'f1', 'date': '2031-01-05', 'time': '15:00'}
    ];
    Map<String, DateTime> reminders() => desiredAlerts(doc, DateTime(2031));
    expect(reminders().keys.single, startsWith('goal-action/g1/f1/'));
    slot['block'] = '';
    expect(reminders(), hasLength(2));
    g['sourceWarning'] = 'current source changed';
    expect(reminders(), isEmpty);
    g.remove('sourceWarning');
    g['slot'] = {'act': 'old', 'block': 'unknown'};
    expect(reminders(), hasLength(2));
  });

  test('calendar counts intervals and excludes touching or invalid events', () {
    expect(
        countOverlaps([
          {'startMs': 1, 'endMs': 10},
          {'startMs': 5, 'endMs': 15},
          {'startMs': 20, 'endMs': 25},
          {'startMs': 5, 'endMs': 25},
          {'startMs': 15, 'endMs': 15},
          {'startMs': 15, 'endMs': null},
        ], 10, 20),
        2);
  });

  test(
      'reopen retains state, stale writes and duplicate imports cannot overwrite user data',
      () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    await db.execute('CREATE TABLE existing (id TEXT PRIMARY KEY)');
    await db.insert('existing', {'id': 'original'});
    final store = JourneyStore(() async => db);
    expect((await store.read()).$1, 0);
    final doc = sample();
    expect(await store.save(0, doc), 1);
    final other = JourneyStore(() async => db);
    expect((await other.read()).$2, doc);
    expect(await other.save(1, {...doc, 'use': false}), 2);
    await expectLater(store.save(1, doc), throwsStateError);
    final duplicate = sample();
    duplicate['goals'].add({...doc['goals'][0] as Document, 'id': 'g2'});
    await expectLater(store.save(2, duplicate), throwsFormatException);
    expect((await other.read()).$2!['use'], false);
    expect((await db.query('existing')).single['id'], 'original');
  });

  test('reminders target specific upcoming actions only and respect stops', () {
    final doc = sample(), g = doc['goals'][0] as Document;
    Map<String, DateTime> reminders() => desiredAlerts(doc, DateTime(2031));
    expect(reminders().keys.single, startsWith('goal-action/g1/a1/'));
    expect(reminders().values.single, DateTime(2031, 1, 2, 9, 30));
    final original = reminders().keys.single;
    g['act']['time'] = '10:30';
    expect(reminders().keys, isNot(contains(original)));
    for (final status in ['paused', 'done', 'closed', 'blocked', 'next']) {
      g['status'] = status;
      expect(reminders(), isEmpty);
    }
    g['status'] = 'active';
    g['act']['need'] = 'permission';
    expect(reminders(), isEmpty);
    g['act']['checked'] = true;
    expect(reminders(), hasLength(1));
    g['hold'] = {'key': 'declined'};
    expect(reminders(), isEmpty);
    g['follows'] = [
      {'id': 'f1', 'date': '2031-01-05', 'time': '15:00'}
    ];
    expect(reminders().keys.single, startsWith('goal-action/g1/f1/'));
    g['alerts'] = false;
    expect(reminders(), isEmpty);
  });
  test(
      'invalid AI text is rejected, actionable routes are parsed without applying them',
      () {
    expect(() => JourneyServices.parseAdvice('{"routes":[]}'),
        throwsFormatException);
    final advice = JourneyServices.parseAdvice(
        '{"routes":[{"name":"A","why":"B","cost":"C","first":"D","proof":"E","items":["F"]}]}');
    expect(advice['routes'][0]['first'], 'D');
  });
}
