import 'package:flutter/widgets.dart';
import 'package:sqflite_common/sqlite_api.dart';

/// Only the selected goal's actionable fields cross the module boundary.
/// [linkId] stays stable for a single object, revision, action and module.
class WorkOrder {
  const WorkOrder({
    required this.db,
    required this.module,
    required this.goal,
    required this.action,
    this.context,
    this.linkId = '',
    this.sourceId = '',
    this.collectExcerpt,
    this.sourceText = '',
    this.binding = const {},
    this.sourceData = const {},
    this.sourceModule = 0,
    this.sourceSeq,
    this.sourceScope = '',
    this.reviewLink = '',
    this.attempt = '',
    this.fingerprint = '',
    this.operation = '',
    this.standard = '',
    this.object = '',
    this.stage = '',
    this.first = '',
    this.need = '',
    this.proof = '',
    this.fact = '',
    this.date = '',
    this.time = '',
    this.previous,
  });
  final Database db;
  final BuildContext? context;
  // Only native launches can collect a deliberate text selection for preview.
  final void Function(String)? collectExcerpt;
  final int module, sourceModule;
  final int? sourceSeq;
  // Native receipt scope and review subject; these never come from form data.
  final String sourceScope, reviewLink, attempt;
  String fromSource(String key) {
    final value = sourceData[key];
    return value is String ? value.trim() : '';
  }

  final Map<String, dynamic> binding, sourceData;
  final String sourceText, fingerprint;
  final String goal,
      action,
      linkId,
      sourceId,
      operation,
      standard,
      object,
      stage,
      first,
      need,
      proof,
      fact,
      date,
      time;
  final WorkResult? previous;
}

/// Options map values to their human-readable labels.
class WorkField {
  const WorkField(this.key, this.label,
      {this.initial = '',
      this.hint = '',
      this.options = const {},
      this.required = true,
      this.lines = 2});
  final String key, label, initial, hint;
  final Map<String, String> options;
  final bool required;
  final int lines;
}

/// A module provides a specific operation. It must not write before submit.
/// Return null on a cancelled child route. Throw StateError for user-facing errors.
class WorkTask {
  const WorkTask(
      {required this.title,
      required this.description,
      required this.fields,
      required this.submit,
      this.button = '核对并带回',
      this.writes = false});
  final String title, description, button;
  final bool writes;
  final List<WorkField> fields;
  final Future<WorkResult?> Function(Map<String, String> values) submit;
}

/// [kind] is one of fact, first, plan, condition, cue, review, insight, recovery.
/// Use [text] for what really happened or was suggested and [next] for a concrete action.
/// [recordId] must identify a real module record, when one exists.
/// [data] contains only small JSON-safe linkage fields (not sensitive transcripts).
class WorkResult {
  const WorkResult(
      {required this.text,
      this.kind = 'insight',
      this.next = '',
      this.recordId = '',
      this.data = const {}});
  final String text, kind, next, recordId;
  final Map<String, dynamic> data;
  Map<String, dynamic> toJson() => {
        'text': text,
        'kind': kind,
        'next': next,
        'recordId': recordId,
        'data': data
      };
  factory WorkResult.fromJson(Map<String, dynamic> json) => WorkResult(
      text: json['text'] as String,
      kind: json['kind'] as String,
      next: json['next'] as String,
      recordId: json['recordId'] as String,
      data: json['data'] as Map<String, dynamic>);
}
