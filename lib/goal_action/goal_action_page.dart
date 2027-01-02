import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../behavior_tracking/behavior_tracking_external_sources.dart';
import '../data/db.dart';
import '../evidence_growth/evidence_growth_action_prediction_page.dart';
import '../services/notification_service.dart';
import '../utils/simple_bus.dart';
import 'capability_advice.dart';
import 'field_links.dart';
import 'originals/registry.dart';
import 'ports/exchange.dart';
import 'ports/registry.dart';
import 'journey_store.dart';
import 'journey_services.dart';
import 'practice_links.dart';

class GoalActionPage extends StatefulWidget {
  const GoalActionPage({super.key, required this.active});
  final bool active;
  @override
  State<GoalActionPage> createState() => _GoalActionPageState();
}

class _GoalActionPageState extends State<GoalActionPage>
    with WidgetsBindingObserver {
  final store = JourneyStore(AppDatabase.instance);
  final services = JourneyServices(originalPages: originalEntries);
  WebViewController? controller;
  int revision = 0;
  bool workOpen = false;
  bool loaded = false, busy = false, failed = false;
  Future<void> updates = Future.value();
  Document? saved;
  int generation = 0;
  // Grant identity changes even when the same goal is re-enabled. An old
  // request may not trigger a second service call under a later permission.
  final _guideConsent = <String, ({Object ticket, bool judge})>{};
  final _guideRunning = <Object>{};
  bool _foreground = true;
  bool _current(String id, [Document? scope]) {
    if (!widget.active || !_foreground || saved?['id'] != id) return false;
    final rows = (saved?['goals'] as List? ?? const []).whereType<Document>();
    final target = rows.where((g) => g['id'] == id).firstOrNull;
    if (target == null ||
        target['demo'] == true ||
        {'paused', 'ended', 'closed', 'done'}.contains(target['status']))
      return false;
    if (scope == null) return true;
    return scope['action'] == target['act']?['id'] &&
        scope['name'] == target['act']?['name'] &&
        scope['rev'] == target['rev'] &&
        (scope['objectId'] ?? '') == (target['fulfil']?['objectId'] ?? '');
  }

  List<String>? _choices(Document m) {
    final ids = m['allowed'];
    if (ids == null) return null;
    if (ids is! List ||
        ids.length > 400 ||
        ids.any((v) => v is! String || v.length > 18)) {
      throw const FormatException('Invalid operation choices');
    }
    return ids.cast<String>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.journeyLink.addListener(_follow);
    if (widget.active) _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService.journeyLink.removeListener(_follow);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant GoalActionPage old) {
    super.didUpdateWidget(old);
    if (loaded && !widget.active && old.active) _send('visibility', false);
    if (widget.active && !old.active) {
      if (controller == null && !failed) {
        _load();
      } else if (loaded) {
        _refresh();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (loaded && widget.active) {
      if (_foreground) {
        _refresh();
      } else {
        _send('visibility', false);
      }
    }
  }

  void _refresh() {
    _send('visibility', widget.active && _foreground);
    _send('refresh', null);
    _follow();
    updates = updates.then((_) => _sync(true));
  }

  Future<void> _sync(bool force) async {
    try {
      if (saved != null) await services.syncAlerts(saved!, force: force);
    } catch (_) {
      _send('warn', '本机记录已保存，但系统提醒更新失败。请检查通知权限和系统限制。');
    }
  }

  void _follow() {
    final link = NotificationService.journeyLink.value;
    if (mounted && widget.active && loaded && link != null) {
      NotificationService.journeyLink.value = null;
      _send('open', link);
    }
  }

  Future<void> _send(String kind, Object? data) async {
    if (!mounted || controller == null) return;
    try {
      final arg = base64.encode(utf8.encode(jsonEncode([kind, data])));
      await controller!.runJavaScript("window.receiveHost('$arg')");
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> _load() async {
    if (busy) return;
    busy = true;
    loaded = false;
    final epoch = ++generation;
    _guideConsent.clear();
    try {
      await updates;
      final snapshot = await store.read();
      revision = snapshot.$1;
      saved = snapshot.$2;
      if (!mounted) return;
      final web = WebViewController();
      await web.setJavaScriptMode(JavaScriptMode.unrestricted);
      await web.setNavigationDelegate(
          NavigationDelegate(onNavigationRequest: (request) {
        final u = Uri.tryParse(request.url);
        return u != null &&
                u.scheme == 'file' &&
                u.path.endsWith('/flutter_assets/assets/goal_action/index.html')
            ? NavigationDecision.navigate
            : NavigationDecision.prevent;
      }, onWebResourceError: (error) {
        if (error.isForMainFrame == true && mounted && generation == epoch)
          setState(() => failed = true);
      }));
      await web.addJavaScriptChannel('GoalHost', onMessageReceived: (message) {
        if (mounted && generation == epoch) _message(message.message, epoch);
      });
      if (!mounted) return;
      setState(() => controller = web);
      await web.loadFlutterAsset('assets/goal_action/index.html');
      Future.delayed(const Duration(seconds: 15), () {
        if (mounted && generation == epoch && !loaded)
          setState(() => failed = true);
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      busy = false;
    }
  }

  Future<void> _message(String raw, int epoch) async {
    var command = '';
    String? request;
    try {
      final m = jsonDecode(raw) as Document;
      command = m['cmd'] as String;
      request = m['request'] as String?;
      if (command == 'ready') {
        if (loaded) return;
        await _send('originals', originalEntries);
        if (!mounted || generation != epoch) return;
        await _send('bootstrap', saved);
        if (!mounted || generation != epoch) return;
        setState(() => loaded = true);
        _refresh();
        return;
      }
      if (command == 'save') {
        updates = updates.then((_) async {
          try {
            final doc = m['doc'] as Document;
            revision = await store.save(revision, doc);
            saved = doc;
            await _send('saved', m['seq']);
            await _sync(false);
          } catch (_) {
            await _send('saveError', m['seq']);
          }
        });
        return;
      }
      if (command == 'guideDisable') {
        _guideConsent.remove(m['goal'] as String);
        if (mounted && epoch == generation)
          await _send('reply', {'request': request, 'result': true});
        return;
      }
      if (!widget.active || !loaded) {
        if (request != null && epoch == generation)
          await _send('reply', {'request': request, 'result': null});
        return;
      }
      Object? result;
      switch (command) {
        case 'records':
          result = await services.records(m['kind'] as String,
              origin: m['origin'] as String?);
        case 'sourceFeedback':
          await updates;
          if (!mounted || generation != epoch) return;
          result = await services.writeSourceFeedback(m);
        case 'original':
        case 'work':
        case 'workInbox':
          await updates;
          final exchange = Exchange(await AppDatabase.instance());
          if (!mounted || generation != epoch || !widget.active) return;
          if (command == 'workInbox') {
            result = await exchange.inbox(m);
          } else if (!workOpen) {
            workOpen = true;
            try {
              if (command == 'original') {
                bool current() =>
                    mounted &&
                    generation == epoch &&
                    widget.active &&
                    (m['standalone'] == true ||
                        _current(m['goal'] as String, m));
                if (current()) {
                  result = await openOriginal(context, exchange, m, current);
                }
              } else {
                result = await openWork(context, exchange, m);
              }
            } finally {
              workOpen = false;
            }
          }
        case 'fieldV2':
          await updates;
          if (!mounted || generation != epoch) return;
          result = await fieldLinks(m, context: context);
        case 'fieldCalendar':
          final start = m['start'] as int, end = m['end'] as int;
          if (end <= start ||
              end - start > const Duration(days: 3).inMilliseconds) {
            throw ArgumentError('Invalid appointment interval');
          }
          if (await BehaviorTrackingNativeBridge.hasCalendarPermission() ||
              await BehaviorTrackingNativeBridge.requestCalendarPermission()) {
            final events =
                await BehaviorTrackingNativeBridge.queryCalendarEvents(
                    DateTime.fromMillisecondsSinceEpoch(start),
                    DateTime.fromMillisecondsSinceEpoch(end));
            result = countOverlaps(events, start, end);
          }
        case 'permission':
          result = await services.requestAlerts();
        case 'copy':
          await Clipboard.setData(ClipboardData(text: m['text'] as String));
          result = true;
        case 'capabilityGraph':
          result = (await CapabilityAdviceCatalog.load()).graph;
        case 'guideEnable':
          final enableGoal = m['goal'] as String;
          final preview = m['question'] as String;
          if (enableGoal.isEmpty || preview.length > 8000)
            throw ArgumentError();
          await updates;
          if (!mounted || generation != epoch || !_current(enableGoal))
            throw StateError('Goal changed');
          var judge = false;
          final accepted = await showDialog<bool>(
              context: context,
              builder: (c) => StatefulBuilder(
                  builder: (c, updateDialog) => AlertDialog(
                          title: const Text('为这个目标开启 AI 引路？'),
                          content: SingleChildScrollView(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                const Text(
                                    '本次会话中，目标、步骤、本人反馈或专项结果变化后，应用会把当前行动摘要和功能目录发送给已配置的模型。选择和执行由你确认。可随时关闭，暂停或结束时自动关闭。'),
                                CheckboxListTile(
                                    value: judge,
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('同时用 JEV 复核适用性'),
                                    subtitle: const Text(
                                        '可选。每次会另发本次摘要与候选做法给已配置的 JEV 服务，可能产生费用。'),
                                    onChanged: (v) =>
                                        updateDialog(() => judge = v == true)),
                                const Text('本次将发送的行动摘要',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Text(preview),
                              ])),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: const Text('保留本地处理')),
                            FilledButton(
                                onPressed: () => Navigator.pop(c, true),
                                child: const Text('同意开启'))
                          ])));
          if (accepted == true &&
              mounted &&
              generation == epoch &&
              _current(enableGoal)) {
            _guideConsent[enableGoal] = (ticket: Object(), judge: judge);
            result = true;
          } else {
            result = false;
          }
        case 'guide':
          final gid = m['goal'] as String;
          await updates;
          final grant = _guideConsent[gid];
          bool valid() =>
              mounted &&
              generation == epoch &&
              _current(gid, m) &&
              grant != null &&
              identical(_guideConsent[gid]?.ticket, grant.ticket);
          if (grant == null || !valid() || !_guideRunning.add(grant.ticket))
            throw StateError('Guide unavailable');
          try {
            result = await services.guide(m['question'] as String,
                allowed: _choices(m),
                judgeCapabilities: grant.judge,
                stillAllowed: valid);
          } finally {
            _guideRunning.remove(grant.ticket);
          }
          if (!valid()) result = null;
        case 'ai':
          final prompt = m['question'] as String;
          final problem = m['problem'] == true;
          final focused = !problem && m['focus'] == true;
          bool isFresh() =>
              mounted &&
              widget.active &&
              generation == epoch &&
              _foreground &&
              (!focused || _current(m['goal'] as String, m));
          if (focused) {
            await updates;
            if (!isFresh()) throw StateError('Goal changed');
          }
          var judgeCapabilities = false;
          final allowed = await showDialog<bool>(
              context: context,
              builder: (c) => StatefulBuilder(
                  builder: (c, setDialogState) => AlertDialog(
                          title: const Text('发送给当前配置的 AI？'),
                          content: SingleChildScrollView(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(
                                    '只发送下列内容、求解指令${problem ? "" : "和App静态操作目录"}。请检查是否有不想分享的信息。\n\n$prompt'),
                                if (!problem)
                                  CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      value: judgeCapabilities,
                                      title: const Text('另用 JEV 复核适用性（可选）'),
                                      subtitle: const Text(
                                          '会另发本次问题和候选摘要给已配置的 JEV 服务。评分仅供比较做法。'),
                                      onChanged: (v) => setDialogState(
                                          () => judgeCapabilities = v == true)),
                              ])),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: const Text('取消')),
                            FilledButton(
                                onPressed: () => Navigator.pop(c, true),
                                child: const Text('确认发送'))
                          ])));
          if (allowed == true && isFresh()) {
            if (focused) {
              result = await services.guide(prompt,
                  judgeCapabilities: judgeCapabilities,
                  allowed: _choices(m) ?? const <String>[],
                  stillAllowed: isFresh);
            } else {
              result = await services.advise(prompt, problem,
                  judgeCapabilities: judgeCapabilities && !problem,
                  allowed: problem ? null : _choices(m),
                  stillAllowed: isFresh);
            }
          }
        case 'mirror':
          result = await mirrorChoice(context);
        case 'tal':
          result = await reviewWithTal(context, m);
        case 'talResult':
          await sendTalResult(m);
          result = true;
        case 'forecast':
          result = await Navigator.of(context).push(MaterialPageRoute<String>(
              builder: (_) => EvidenceGrowthActionPredictionPage(
                  dao: services.growth,
                  initialAction: m['action'] as String,
                  initialNotes: m['notes'] as String)));
        case 'home':
          SimpleBus.navHome();
          return;
        default:
          return;
      }
      if (mounted && epoch == generation)
        await _send('reply', {'request': request, 'result': result});
    } catch (e) {
      if (mounted && epoch == generation)
        await _send('reply', {
          'request': request,
          'error': (command == 'work' || command == 'original') &&
                  e is StateError &&
                  e.message.length < 170 &&
                  RegExp('[一-龥]').hasMatch(e.message)
              ? e.message
              : (command == 'ai' || command == 'guide')
                  ? 'AI 方案暂不可用。请检查设置和网络，或重新生成。仍可使用本地路线。'
                  : '暂时无法读取或打开，原记录已保留，请稍后重试。'
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (controller == null && !widget.active) return const SizedBox.shrink();
    return PopScope<Object?>(
        canPop: !widget.active,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && widget.active) {
            if (loaded && !failed) {
              _send('back', null);
            } else {
              SimpleBus.navHome();
            }
          }
        },
        child: SafeArea(
            bottom: false,
            child: failed
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('知行暂时未能打开，未清除本地记录。'),
                    FilledButton(
                        onPressed: () {
                          setState(() {
                            failed = false;
                            controller = null;
                          });
                          _load();
                        },
                        child: const Text('重新加载'))
                  ]))
                : Stack(children: [
                    if (controller != null)
                      Positioned.fill(
                          child: WebViewWidget(
                              key: ObjectKey(controller),
                              controller: controller!)),
                    if (!loaded)
                      const Center(child: CircularProgressIndicator())
                  ])));
  }
}
