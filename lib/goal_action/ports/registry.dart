import 'package:flutter/material.dart';

import '../journey_store.dart';
import 'conditions.dart';
import 'contract.dart';
import 'core.dart';
import 'discover.dart';
import 'exchange.dart';
import 'growth.dart';
import 'work_page.dart';

Future<WorkTask?> resolveWork(WorkOrder o) async {
  if (o.module == 37 || o.module == 49) return conditionsTask(o);
  if (o.module >= 42 && o.module != 51) return discoverTask(o);
  if ((o.module <= 18 && o.module != 8 && o.module != 9) ||
      (o.module >= 23 && o.module <= 36)) return growthTask(o);
  return coreTask(o);
}

Future<Document?> openWork(
    BuildContext context, Exchange exchange, Document query) async {
  final order = await exchange.prepare(query, context: context);
  final task = await resolveWork(order);
  if (task == null) throw StateError('该功能暂不可用，请返回选择其他方式。');
  if (!context.mounted) return null;
  return Navigator.of(context).push<Document>(MaterialPageRoute(
      settings: RouteSettings(name: 'zhixing/${order.operation}'),
      builder: (_) => WorkPage(
          order: order,
          task: task,
          check: () => exchange.check(query, order),
          record: (r) => exchange.record(query, order, task.title, r))));
}
