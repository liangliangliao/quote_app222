import 'semantic_contract.dart';
import 'dart:convert';
import '../models/quote_insight.dart';
import 'concept_analysis.dart';
import 'aligned_analysis_case.dart';
import 'semantic_graph_wire.dart';

class ScopeSource {
  final String id, text, title, origin;
  const ScopeSource(this.id, this.text,
      {this.title = '', this.origin = 'quote'});
  Map<String, dynamic> toJson() =>
      {'id': id, 'text': text, 'title': title, 'origin': origin};
}

class ScopeReference {
  final String source, excerpt;
  const ScopeReference(this.source, this.excerpt);
  Map<String, dynamic> toJson() => {'source': source, 'excerpt': excerpt};
}

enum EpistemicViewKind {
  circles('含义圈'),
  grounds('四重根据'),
  abstraction('直观与抽象'),
  hierarchy('概念树'),
  connections('关系与直观'),
  paths('概念路径'),
  judgment('判断力');

  const EpistemicViewKind(this.label);
  final String label;
}

/// One step on a concept path: a concept, and what it shares with the
/// previous concept (why the two lie next to each other).
class PathStep {
  final String label, link;
  const PathStep(this.label, this.link);
  Map<String, dynamic> toJson() => {'label': label, 'link': link};
}

/// A route of overlapping concepts from a shared starting concept to an end.
///
/// Two kinds share one shape. `contrast`: the same start can run to different
/// or opposite verdicts (善/恶), after Schopenhauer's travel map. `means`: one
/// of many routes to a goal the reader chose, so that every road leads to the
/// same Rome. Adjacent concepts only share a part: a route is an interpretation
/// made for a purpose, not a causal chain.
class ConceptPath {
  final String id, title, startId, start, verdict, criterion, status;
  final String kind, goalId, goalLink, layer, note;
  final List<PathStep> steps;
  const ConceptPath(this.id, this.title, this.startId, this.start, this.steps,
      {this.verdict = '',
      this.criterion = '',
      this.status = 'interpretation',
      this.kind = 'contrast',
      this.goalId = '',
      this.goalLink = '',
      this.layer = '',
      this.note = ''});
  bool get isMeans => kind == 'means';
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'start_id': startId,
        'start': start,
        'steps': steps.map((s) => s.toJson()).toList(),
        'verdict': {'label': verdict, 'criterion': criterion},
        'status': status,
        'kind': kind,
        'goal_id': goalId,
        'goal_link': goalLink,
        'layer': layer,
        'note': note,
      };
}

/// An end the reader wants to reach (a purpose, a direction, a value such as
/// 善). Reader-defined goals are kept with the reading; a goal can have many
/// routes.
class PathGoal {
  final String id, label, criterion, origin;
  const PathGoal(this.id, this.label,
      {this.criterion = '', this.origin = 'user'});
  Map<String, dynamic> toJson() =>
      {'id': id, 'label': label, 'criterion': criterion, 'origin': origin};
}

/// Reads one path entry. Lenient about form, strict about integrity: a shared
/// start (anchored to a core concept when possible) and at least two distinct
/// adjacent concepts are required, nothing else.
ConceptPath parseConceptPath(
    dynamic entry, int index, Iterable<SemanticConcept> concepts) {
  final m = insightObject(entry);
  final nodes = {for (final c in concepts) c.id: c};
  final byLabel = concepts
      .where((n) => n.kind == 'concept' && n.label == insightText(m, 'start'))
      .toList();
  final core =
      concepts.where((n) => n.kind == 'concept' && n.role == 'core').toList();
  final anchor = nodes[insightText(m, 'start_id')] ??
      (byLabel.length == 1
          ? byLabel.single
          : core.isNotEmpty
              ? core.first
              : null);
  final startLabel = anchor?.label ?? insightText(m, 'start');
  if (startLabel.isEmpty) throw const FormatException('概念路径缺少共同的出发点');
  final steps = <PathStep>[];
  final seen = <String>{startLabel};
  for (final raw in m['steps'] is List ? m['steps'] as List : const []) {
    final step = raw is Map ? insightObject(raw) : <String, dynamic>{'label': raw};
    final label = insightText(step, 'label');
    if (label.isEmpty || label.runes.length > 30 || !seen.add(label)) continue;
    steps.add(PathStep(label, insightText(step, 'link')));
    if (steps.length == 12) break;
  }
  if (steps.length < 2) throw const FormatException('概念路径至少需要两个相邻概念');
  final verdict = m['verdict'] is Map
      ? insightObject(m['verdict'])
      : <String, dynamic>{'label': m['verdict']};
  final id = insightText(m, 'id'), title = insightText(m, 'title');
  return ConceptPath(id.isEmpty ? 'path${index + 1}' : id,
      title.isEmpty ? '路径${index + 1}' : title, anchor?.id ?? '', startLabel, steps,
      verdict: insightText(verdict, 'label'),
      criterion: insightText(verdict, 'criterion'),
      status: insightText(m, 'status') == 'example' ? 'example' : 'interpretation',
      kind: insightText(m, 'kind') == 'means' ? 'means' : 'contrast',
      goalId: insightText(m, 'goal_id'),
      goalLink: insightText(m, 'goal_link'),
      layer: insightText(m, 'layer'),
      note: insightText(m, 'note'));
}

/// Request context also participates in cache and pending-request identity.
class SemanticContext {
  final String purpose, conditions, conceptId, conceptLabel, conceptDefinition;
  // Canonical identities are supplied for incremental requests. They are not
  // regenerated by the model and remain authoritative when parsing a patch.
  final List<SemanticConcept> existingConcepts;
  final List<ConceptHierarchyEdge> existingHierarchy;
  final List<ConceptMeaningLink> existingLinks;
  final List<SemanticRelation> existingRelations;
  final List<String> requestedViews;
  final String inquiry;
  final List<AlignedAnalysisCase> existingCases;
  final String reviewFeedback;
  final Map<String, dynamic>? previousAnalysis;
  const SemanticContext(
      {this.purpose = '',
      this.conditions = '',
      this.conceptId = '',
      this.conceptLabel = '',
      this.conceptDefinition = '',
      this.existingConcepts = const [],
      this.existingHierarchy = const [],
      this.existingLinks = const [],
      this.existingRelations = const [],
      this.requestedViews = const [], this.inquiry = '', this.existingCases = const [],
      this.reviewFeedback = '', this.previousAnalysis});
  SemanticContext withViews(List<String> views) => SemanticContext(purpose:purpose, conditions:conditions,
      conceptId:conceptId, conceptLabel:conceptLabel, conceptDefinition:conceptDefinition,
      existingConcepts:existingConcepts, existingHierarchy:existingHierarchy, existingLinks:existingLinks,
      existingRelations:existingRelations, requestedViews:views, inquiry:inquiry, existingCases:existingCases,
      reviewFeedback:reviewFeedback, previousAnalysis:previousAnalysis);
  SemanticContext withInquiry(String value) => SemanticContext(purpose: purpose,
      conditions: conditions, conceptId: conceptId, conceptLabel: conceptLabel,
      conceptDefinition: conceptDefinition, existingConcepts: existingConcepts,
      existingHierarchy: existingHierarchy, existingLinks: existingLinks,
      existingRelations: existingRelations, requestedViews: requestedViews, inquiry: value, existingCases: existingCases,
      reviewFeedback:reviewFeedback, previousAnalysis:previousAnalysis);
  SemanticContext withReview(String feedback, Map<String,dynamic>? previous) => SemanticContext(
      purpose:purpose,conditions:conditions,conceptId:conceptId,conceptLabel:conceptLabel,
      conceptDefinition:conceptDefinition,existingConcepts:existingConcepts,existingHierarchy:existingHierarchy,
      existingLinks:existingLinks,existingRelations:existingRelations,requestedViews:requestedViews,
      inquiry:inquiry,existingCases:existingCases,reviewFeedback:feedback,previousAnalysis:previous);
  Map<String,dynamic> cacheJson() => toJson()..remove('review_request');
  Map<String, dynamic> toJson() => {
        'purpose': purpose,
        'conditions': conditions,
        'concept_id': conceptId,
        'concept_label': conceptLabel,
        'concept_definition': conceptDefinition,
        if (requestedViews.isNotEmpty) 'requested_views': requestedViews,
        if (inquiry.isNotEmpty) 'inquiry': inquiry,
        if (reviewFeedback.isNotEmpty) 'review_request': {'feedback':reviewFeedback,'previous_analysis':previousAnalysis},
        if (existingCases.isNotEmpty) 'existing_cases': existingCases.map((c) => c.toJson()).toList(),
        if (existingConcepts.isNotEmpty)
          'existing_concepts': existingConcepts
              .map((c) => {
                    'id': c.id,
                    'label': c.label,
                    'definition': c.definition,
                    'kind': c.kind,
                    'status': c.status,
                    'universe': c.universe,
                    'role': c.role, 'core_id': c.coreId,
                    'selection_reason': c.selectionReason,
                    'sources':
                        c.references.map((r) => r.source).toSet().toList(),
                  })
              .toList(),
        if (existingHierarchy.isNotEmpty)
          'existing_hierarchy': existingHierarchy
              .map((e) => {
                    'parent': e.parent,
                    'child': e.child,
                    'kind': e.kind,
                  })
              .toList(),
        if (existingRelations.isNotEmpty)
          'existing_relations': existingRelations
              .map((r) => {
                    'node_ids': r.nodeIds,
                    'part_ids': r.partIds,
                    'universe_id': r.universeId,
                    if (r.intersectionId.isNotEmpty) 'intersection_id': r.intersectionId,
                    'relation_type': r.scope?.relation.name,
                  })
              .toList(),
        if (existingLinks.isNotEmpty)
          'existing_links': existingLinks
              .map((e) => {
                    'from': e.from,
                    'to': e.to,
                    'kind': e.kind,
                  })
              .toList(),
      };
}

class AnalysisIssue {
  final String path, message;
  final bool retryable;
  final Map<String, dynamic>? originalItem;
  const AnalysisIssue(this.path, this.message,
      {this.retryable = true, this.originalItem});
  Map<String, dynamic> toJson() => {
        'path': path,
        'message': message,
        'retryable': retryable,
        if (originalItem != null) 'original_item': originalItem
      };
}

/// A contextual concept or an individual experience, never a taxonomy DB row.
class SemanticConcept {
  final String id, label, definition, kind, status, universe;
  final String observed, retained, omitted, counterExample;
  final String role, coreId, selectionReason;
  bool get textTaxonomy => RegExp(r'隐喻性?表达|表达情形|表述情形|被描述为|被称为|被表述为').hasMatch(label);
  final List<ScopeReference> references;
  const SemanticConcept(
      {required this.id,
      required this.label,
      required this.definition,
      this.kind = 'concept',
      this.status = 'interpretation',
      this.universe = '',
      this.observed = '',
      this.retained = '',
      this.omitted = '',
      this.counterExample = '',
      this.role = 'core', this.coreId = '', this.selectionReason = '',
      this.references = const []});
  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'definition': definition,
        'kind': kind,
        'status': status,
        'universe': universe,
        'role': role, 'core_id': coreId, 'selection_reason': selectionReason,
        'observed': observed,
        'retained': retained,
        'omitted': omitted,
        'counter_example': counterExample,
        'references': references.map((r) => r.toJson()).toList(),
      };
}

class ConceptHierarchyEdge {
  final String parent, child, kind, explanation;
  final String differentia, basisKind;
  final List<ScopeReference> references;
  const ConceptHierarchyEdge(
      this.parent, this.child, this.kind, this.explanation, this.references,
      {this.differentia = '', this.basisKind = 'source_assertion'});
  Map<String, dynamic> toJson() => {
        'parent': parent,
        'child': child,
        'kind': kind,
        'explanation': explanation,
        if (differentia.isNotEmpty) 'differentia': differentia,
        'basis_kind': basisKind,
        'references': references.map((r) => r.toJson()).toList(),
      };
}

/// A relation between meanings, kept distinct from class membership and from
/// the five extensional circle forms. A metaphor never becomes a subtype.
class ConceptMeaningLink {
  static const kinds = {
    'metaphor',
    'contrast',
    'predication',
    'condition',
    'cause',
    'sequence',
    'preference',
    'analogy',
    'association',
    'part_of',
    'constraint',
  };
  final String from, to, kind, explanation, status;
  final List<ScopeReference> references;
  const ConceptMeaningLink(this.from, this.to, this.kind, this.explanation,
      this.status, this.references);
  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        'kind': kind,
        'explanation': explanation,
        'status': status,
        'references': references.map((r) => r.toJson()).toList(),
      };
}

class JudgmentInsight {
  final String placement,
      question,
      common,
      difference,
      decisive,
      conditions,
      basis,
      unknown;
  final List<ScopeReference> references;
  const JudgmentInsight(
      {required this.placement,
      required this.question,
      this.common = '',
      this.difference = '',
      this.decisive = '',
      this.conditions = '',
      this.basis = '',
      this.unknown = '',
      this.references = const []});
  Map<String, dynamic> toJson() => {
        'placement': placement,
        'question': question,
        'common': common,
        'difference': difference,
        'decisive': decisive,
        'conditions': conditions,
        'basis': basis,
        'unknown': unknown,
        'references': references.map((r) => r.toJson()).toList(),
      };
}

class SemanticRelation {
  final String placement, statement, status, outcome;
  final ConceptScope? scope;
  final List<ScopeReference> references;
  final List<String> nodeIds, partIds;
  final String universeId, intersectionId;
  const SemanticRelation(
      this.placement, this.statement, this.status, this.scope, this.references,
      {this.outcome = '',
      this.nodeIds = const [],
      this.partIds = const [],
      this.universeId = '', this.intersectionId = ''});
  SemanticVerification get verification => PropositionConsistency.check(
      statement, references.map((r) => r.excerpt).join('\n'));
  Map<String, dynamic> toJson() => {
        'verification': verification.toJson(),
        'placement': placement,
        'statement': statement,
        'status': status,
        'outcome': outcome,
        'scope': scope?.toJson(),
        'node_ids': nodeIds,
        'part_ids': partIds,
        'universe_id': universeId,
        if (intersectionId.isNotEmpty) 'intersection_id': intersectionId,
        'references': references.map((r) => r.toJson()).toList(),
      };
}

class GroundDiagram {
  final String kind, from, to, link, status, position, temporalRelation;
  final List<ScopeReference> references;
  final List<String> premises, experienceIds;
  const GroundDiagram(
      this.kind, this.from, this.to, this.link, this.status, this.references,
      {this.position = '', this.temporalRelation = 'unspecified',this.premises=const [],this.experienceIds=const []});
  bool get textualProjection => (kind == 'evidence' && RegExp(r'原句措辞|原文措辞').hasMatch(from)) ||
      (['time','space'].contains(kind) && RegExp(r'原句|句中|所给出.*背景|时间背景|向内.*发现').hasMatch('$from $to'));
  String get limitation => switch (kind) {
        'time' || 'space' => '这里记录继起或位置线索；时间戳与地点不构成时间、空间先验形式的证明。',
        'cause' => '区分原句提出的因果条件与已经证实的原因；先后不证明因果。',
        'evidence' => '这里是相信或提出判断的根据，与对象变化的原因分别核对。',
        'motive' => '动机只依据明确报告；材料未明示时保持未知，不推断潜意识。',
        _ => ''
      };
  String get root => switch (kind) {
        'cause' => '生成根据 · 因果与条件',
        'evidence' => '认识根据 · 判断的依据',
        'time' || 'space' => '存在根据 · 时间与空间',
        'motive' => '行动根据 · 动机',
        _ => ''
      };
  Map<String, dynamic> toJson() => {
        'kind': kind,
        if (position.isNotEmpty) 'spatial_relation': position,
        if (kind == 'time') 'temporal_relation': temporalRelation,
        'from': from,
        'to': to,
        'link': link,
        'status': status,
        'references': references.map((r) => r.toJson()).toList(),
        if(premises.isNotEmpty)'premises':premises,
        if(experienceIds.isNotEmpty)'experience_ids':experienceIds,
      };
}

/// Read old identities without ever exposing endpoints or their hashes in UI.
String readableModelName(String raw) {
  final text = raw.trim();
  if (text.startsWith('[')) {
    try {
      final parts = jsonDecode(text);
      if (parts is List &&
          parts.length >= 2 &&
          parts[0] is String &&
          parts[1] is String) {
        return readableModelName('${parts[0]} / ${parts[1]}');
      }
    } catch (_) {
      return '';
    }
    return '';
  }
  if (text.contains('://') || text.length > 160 || text.contains('['))
    return '';
  final parts = text.split(RegExp(r'\s*/\s*'));
  return parts.length > 1 && parts.first.toLowerCase() == 'azure'
      ? 'Azure / ${parts.last}'
      : text;
}

class SemanticScope {
  static const version = 6;
  final List<SemanticRelation> relations;
  final List<GroundDiagram> grounds;
  final List<SemanticConcept> concepts;
  final List<ConceptHierarchyEdge> hierarchy;
  final List<ConceptMeaningLink> meaningLinks;
  final List<JudgmentInsight> judgments;
  final List<AnalysisIssue> issues;
  final EpistemicViewKind? recommendedView;
  final String model;
  final int sourceVersion;
  final String materialKind;
  final String analysisPurpose, selectionStrategy, analysisSummary;
  final List<AlignedAnalysisCase> alignedCases;
  final List<SemanticProposition> propositions;
  final List<ConceptPath> paths;
  final List<PathGoal> goals;
  bool get legacy => sourceVersion < version;
  const SemanticScope(this.relations, this.grounds,
      {this.model = '',
      this.sourceVersion = version,
      this.materialKind = 'unknown',
      this.analysisPurpose = '', this.selectionStrategy = '', this.alignedCases = const [],this.analysisSummary='',
      this.propositions = const [],
      this.paths = const [],
      this.goals = const [],
      this.concepts = const [],
      this.hierarchy = const [],
      this.meaningLinks = const [],
      this.judgments = const [],
      this.issues = const [],
      this.recommendedView});

  bool get hasContent =>
      analysisSummary.isNotEmpty ||
      alignedCases.isNotEmpty || propositions.isNotEmpty ||
      relations.isNotEmpty ||
      grounds.isNotEmpty ||
      paths.isNotEmpty ||
      concepts.isNotEmpty ||
      meaningLinks.isNotEmpty ||
      judgments.isNotEmpty;
  bool get needsRepair => issues.any((e) => e.retryable);
  List<GroundDiagram> get meaningfulGrounds => grounds.where((g) => !g.textualProjection).toList();
  List<SemanticConcept> conceptsForSource(String source) {
    final ids = {source, for (final c in alignedCases)
      if (c.alignment.any((a) => a['source'] == source)) c.id};
    return concepts.where((n) => n.kind == 'concept' && n.role != 'perspective' && !n.textTaxonomy &&
        n.references.any((r) => ids.contains(r.source))).toList();
  }
  List<ConceptHierarchyEdge> get classEdges {
    final ids = concepts.where((c) => c.role != 'perspective' && !c.textTaxonomy).map((c) => c.id).toSet();
    return hierarchy.where((e) => e.kind == 'subtype' && ids.contains(e.parent) && ids.contains(e.child)).toList();
  }
  List<SemanticRelation> get scopeRelations => relations.where((r) => r.scope != null).toList();
  List<EpistemicViewKind> get availableViews => [
        if (scopeRelations.isNotEmpty) EpistemicViewKind.circles,
        if (meaningfulGrounds.isNotEmpty) EpistemicViewKind.grounds,
        if (alignedCases.isNotEmpty || concepts.any((c)=>c.kind!='concept') || concepts.any((c) =>
            [c.observed, c.retained, c.omitted].any((s) => s.isNotEmpty)))
          EpistemicViewKind.abstraction,
        if (classEdges.isNotEmpty || hierarchy.any((e) => ['mediation', 'grounding', 'instance'].contains(e.kind))) EpistemicViewKind.hierarchy,
        if (hierarchy.isNotEmpty || meaningLinks.isNotEmpty || relations.any((r) => r.scope == null && r.nodeIds.length == 2)) EpistemicViewKind.connections,
        if (paths.isNotEmpty) EpistemicViewKind.paths,
        if (propositions.isNotEmpty ||
            judgments.isNotEmpty ||
            relations.any((r) => r.scope == null))
          EpistemicViewKind.judgment,
      ];
  EpistemicViewKind? get primaryView {
    final views = availableViews;
    if (recommendedView != null && views.contains(recommendedView))
      return recommendedView;
    return views.contains(EpistemicViewKind.circles)
        ? EpistemicViewKind.circles
        : views.contains(EpistemicViewKind.judgment)
            ? EpistemicViewKind.judgment
            : views.firstOrNull;
  }

  /// Malformed items are isolated; a wholly unusable reply is still an error.
  static SemanticScope parse(dynamic raw, List<ScopeSource> sources,
      {String model = '', List<SemanticConcept> knownConcepts = const [], List<ConceptHierarchyEdge> knownHierarchy = const []}) {
    final map = GroundedGraphWire.normalize(insightObject(raw),known:{for(final c in knownConcepts)c.id:c.toJson()},sources:{for(final s in sources)s.id:s.text});
    final originalTexts = {for (final s in sources) s.id: s.text};
    final alignedCases = <AlignedAnalysisCase>[];
    final caseIssues = <AnalysisIssue>[];
    for (final rawCase in map['aligned_cases'] is List ? map['aligned_cases'] as List : const []) {
      try {
        final value = AlignedAnalysisCase.parse(rawCase, originalTexts);
        if (alignedCases.any((c) => c.id == value.id)) throw const FormatException('相关案例身份重复');
        alignedCases.add(value);
      } on FormatException catch (error) {
        caseIssues.add(AnalysisIssue('aligned_cases', '${error.message}'));
      }
    }
    sources = [...sources, for (final c in alignedCases) ScopeSource(c.id, c.text, title:c.title, origin:'teaching_case')];

    final inputVersion =
        (map['source_schema_version'] ?? map['schema_version']) is int
            ? (map['source_schema_version'] ?? map['schema_version']) as int
            : 1;
    final ids = sources.map((s) => s.id).toSet();
    final issues = <AnalysisIssue>[...caseIssues];
    final known = {for (final c in knownConcepts) c.id: c};
    final nodes = <String, SemanticConcept>{...known};
    final parsedNodeIds = <String>{};
    final relations = <SemanticRelation>[];
    final hierarchy = <ConceptHierarchyEdge>[];
    final meaningLinks = <ConceptMeaningLink>[];
    final grounds = <GroundDiagram>[];
    final judgments = <JudgmentInsight>[];
    final propositions = <SemanticProposition>[];
    final propositionIds = <String>{};
    final referenceTable = <String, ScopeReference>{};
    for (final entry
        in map['evidence'] is List ? map['evidence'] as List : const []) {
      final evidence = insightObject(entry);
      final id = insightText(evidence, 'id'),
          source = insightText(evidence, 'source'),
          excerpt = insightText(evidence, 'excerpt');
      if (id.isEmpty ||
          referenceTable.containsKey(id) ||
          excerpt.isEmpty ||
          !sources.any((s) => s.id == source && s.text.contains(excerpt))) {
        issues.add(const AnalysisIssue('evidence', '引用表存在重复身份或不对应原文的摘录'));
      } else {
        referenceTable[id] = ScopeReference(source, excerpt);
      }
    }
    List<dynamic> items(String key, int limit) {
      final raw = map[key];
      if (raw is! List) return [];
      if (raw.length > limit)
        issues.add(AnalysisIssue(key, '响应超过本视图可接收的 $limit 项；其余项目未载入，请按分支展开。'));
      return raw.take(limit).toList();
    }

    void attempt(String path, void Function() parse) {
      try {
        parse();
      } on FormatException catch (e) {
        final match = RegExp(r'^([a-z_]+)\[(\d+)\]$').firstMatch(path);
        final list = match == null ? null : map[match.group(1)];
        final index = match == null ? -1 : int.parse(match.group(2)!);
        final original = list is List && index >= 0 && index < list.length
            ? insightObject(list[index])
            : null;
        issues.add(AnalysisIssue(path, e.message, originalItem: original));
      }
    }

    List<ScopeReference> refs(dynamic raw) {
      final result = <ScopeReference>[];
      for (final value in raw is List ? raw : const []) {
        final refId = value is String
            ? value
            : value is Map
                ? value['ref']
                : null;
        if (refId is String) {
          final ref = referenceTable[refId];
          if (ref == null) throw const FormatException('引用表中没有该依据身份');
          result.add(ref);
          continue;
        }
        final m = insightObject(value),
            id = insightText(insightObject(value), 'source');
        final excerpt = insightText(m, 'excerpt');
        if (excerpt.isEmpty ||
            !sources.any((s) => s.id == id && s.text.contains(excerpt))) {
          throw const FormatException('图形引用与所选原文不符，请重新分析');
        }
        result.add(ScopeReference(id, excerpt));
      }
      if (result.isEmpty) throw const FormatException('图形缺少原文依据');
      return result;
    }

    void placement(String p, List<ScopeReference> references) {
      if (!(ids.contains(p) || (ids.length > 1 && p == 'cross'))) {
        throw const FormatException('概念图分析对象与本次选择不符');
      }
      if (p == 'cross'
          ? references.map((r) => r.source).toSet().length < 2
          : !references.every((r) => r.source == p)) {
        throw const FormatException('关系须对应本句；跨材料关系须分别引用参与材料');
      }
    }

    void coverSources(List<String> endpoints, List<ScopeReference> references) {
      final used = references.map((r) => r.source).toSet();
      if (!endpoints.every(
          (id) => nodes[id]!.references.any((r) => used.contains(r.source)))) {
        throw const FormatException('连线依据须覆盖两端概念的来源；跨材料连线须分别引用参与材料');
      }
    }

    // The endpoints already locate their own source text. When a model cites
    // only one side of a cross-material link or relation, add the missing
    // side's own locating excerpt instead of dropping the whole connection.
    // References only locate the analysed objects; they never prove the link.
    List<ScopeReference> completed(
        List<String> endpoints, List<ScopeReference> references,
        {String only = ''}) {
      final result = [...references];
      for (final id in endpoints) {
        final own = (nodes[id]?.references ?? const <ScopeReference>[])
            .where((r) => only.isEmpty || r.source == only)
            .toList();
        final used = result.map((r) => r.source).toSet();
        if (own.isNotEmpty && !own.any((r) => used.contains(r.source))) {
          result.add(own.first);
        }
      }
      return result;
    }

    List<ScopeReference> linkRefs(String from, String to, dynamic raw) {
      // Version 6 permits locating a missing side from its canonical node.
      final supplied = refs(raw);
      final references = inputVersion >= 6 ? completed([from, to], supplied) : supplied;
      coverSources([from, to], references);
      return references;
    }

    List<String> strings(dynamic v) =>
        v is List ? v.whereType<String>().toList() : [];
    for (final entry in items('propositions', 80).indexed) {
      attempt('propositions[${entry.$1}]', () {
        final m = insightObject(entry.$2);
        final evidenceId = insightText(m, 'evidence_ref');
        if (evidenceId.isNotEmpty && !referenceTable.containsKey(evidenceId)) {
          throw const FormatException('命题引用了无效的依据身份');
        }
        var evidence = referenceTable[evidenceId]?.excerpt ??
            insightText(m, 'evidence');
        final conclusion = insightText(m, 'conclusion');
        if ((evidence.isEmpty || !sources.any((s) => s.text.contains(evidence))) &&
            conclusion.isNotEmpty &&
            originalTexts.length == 1) {
          // With one original sentence, that sentence is the locator.
          evidence = originalTexts.values.single;
          issues.add(AnalysisIssue('propositions[${entry.$1}].evidence',
              '命题未逐条定位原文，暂以整句作依据。',
              retryable: false));
        }
        if (evidence.isEmpty ||
            !sources.any((s) => s.text.contains(evidence)) ||
            conclusion.isEmpty) {
          throw const FormatException('命题缺少可定位的原文或结论');
        }
        final check = PropositionConsistency.check(conclusion, evidence,
            subject: insightText(m, 'subject'),
            predicate: insightText(m, 'predicate'),
            quantifier: insightText(m, 'quantifier'),
            polarity: insightText(m, 'polarity'),
            condition: insightText(m, 'condition'),
            modality: insightText(m, 'modality'));
        final id = insightText(m, 'id').isEmpty
            ? 'p:${insightHash([evidence, conclusion])}'
            : insightText(m, 'id');
        if (!propositionIds.add(id)) throw const FormatException('不同命题须使用独立身份');
        propositions.add(SemanticProposition(
            id: id,
            subject: insightText(m, 'subject'),
            predicate: insightText(m, 'predicate'),
            quantifier: insightText(m, 'quantifier'),
            polarity: insightText(m, 'polarity'),
            condition: insightText(m, 'condition'),
            modality: insightText(m, 'modality'),
            conclusion: conclusion,
            evidence: evidence,
            origin: insightText(m, 'origin'),
            verification: check));
        if (check.status == VerificationStatus.contradicted ||
            check.reason.contains('强化了')) {
          issues.add(AnalysisIssue(
              'propositions[${entry.$1}].consistency', check.reason,
              retryable: false));
        }
      });
    }
    for (final entry in items('concepts', 180).indexed) {
      attempt('concepts[${entry.$1}]', () {
        final m = insightObject(entry.$2),
            id = insightText(insightObject(entry.$2), 'id');
        final kind = insightText(m, 'kind'), status = insightText(m, 'status');
        if (known[id] case final existing?) {
          if (!parsedNodeIds.add(id) ||
              ['label', 'definition', 'kind', 'universe'].any((key) =>
                  m.containsKey(key) && m[key] != existing.toJson()[key])) {
            throw const FormatException('展开结果改变了已有概念身份或含义，已保留原概念');
          }
          return;
        }
        if (id.isEmpty ||
            !parsedNodeIds.add(id) ||
            insightText(m, 'label').isEmpty ||
            insightText(m, 'definition').isEmpty ||
            !['concept', 'experience', 'formal'].contains(kind) ||
            !['text_claim', 'interpretation', 'definition', 'example']
                .contains(status)) {
          throw const FormatException('概念需要独立身份、含义及材料或示例标记');
        }
        final references = refs(m['references']);
        if (kind == 'experience' && status != 'example' &&
            references.any((r) => alignedCases.any((c) => c.id == r.source))) {
          throw const FormatException('相关教学案例中的事件须标为模拟示例，不能作为原句或用户的经历');
        }
        nodes[id] = SemanticConcept(
            id: id,
            label: insightText(m, 'label'),
            definition: insightText(m, 'definition'),
            kind: kind,
            status: status,
            universe: insightText(m, 'universe'),
            role: insightText(m, 'role').isEmpty ? 'core' : insightText(m, 'role'),
            coreId: insightText(m, 'core_id'), selectionReason: insightText(m, 'selection_reason'),
            observed: insightText(m, 'observed'),
            retained: insightText(m, 'retained'),
            omitted: insightText(m, 'omitted'),
            counterExample: insightText(m, 'counter_example'),
            references: references);
      });
    }
    for (final node in nodes.values.toList()) {
      if (node.role == 'perspective' && (node.coreId.isEmpty || !nodes.containsKey(node.coreId) || nodes[node.coreId]!.role == 'perspective')) {
        issues.add(AnalysisIssue('concepts.${node.id}.projection', '共同尺度中的范围概念须回指本次选取的核心概念。', originalItem: node.toJson()));
        nodes.remove(node.id);
      }
    }
    for (final entry in items('hierarchy', 256).indexed) {
      attempt('hierarchy[${entry.$1}]', () {
        final m = insightObject(entry.$2),
            parent = insightText(insightObject(entry.$2), 'parent');
        final child = insightText(m, 'child'), kind = insightText(m, 'kind');
        // Preserve an explicitly typed non-hierarchical link even if a gateway
        // puts it in the hierarchy array. Do not draw it as a class relation.
        if (ConceptMeaningLink.kinds.contains(kind) &&
            nodes.containsKey(parent) &&
            nodes.containsKey(child) &&
            parent != child &&
            insightText(m, 'explanation').isNotEmpty) {
          meaningLinks.add(ConceptMeaningLink(
              parent,
              child,
              kind,
              insightText(m, 'explanation'),
              'interpretation',
              linkRefs(parent, child, m['references'])));
          return;
        }
        if (!nodes.containsKey(parent) ||
            !nodes.containsKey(child) ||
            parent == child ||
            nodes[parent]!.kind != 'concept' ||
            !['subtype', 'mediation', 'grounding', 'instance'].contains(kind) ||
            (['instance', 'grounding'].contains(kind)) !=
                (['experience', 'formal'].contains(nodes[child]!.kind)) ||
            insightText(m, 'explanation').isEmpty) {
          throw const FormatException('链路须区分下位限定、概念依赖和直观依据，且连接已知节点');
        }
        bool reaches(String at, Set<String> seen) =>
            at == parent ||
            (seen.add(at) &&
                hierarchy
                    .where((e) => e.parent == at)
                    .any((e) => reaches(e.child, seen)));
        if (reaches(child, {})) throw const FormatException('概念层级出现循环');
        if (kind == 'subtype') {
          if (inputVersion >= 5 && !const ['source_assertion', 'analytic_definition', 'teaching_example'].contains(insightText(m, 'basis_kind'))) throw const FormatException('类属关系须标明原句主张、分析性定义或教学模拟');
          if (inputVersion >= 5 && (insightText(m, 'differentia').isEmpty || nodes[parent]!.universe.isEmpty || nodes[parent]!.universe != nodes[child]!.universe)) throw const FormatException('类属层级须在同一论域逐步增加明确规定；阶段、方式、类比不能直接串成上下位');
          String term(String label) => PropositionConsistency.normalize(label)
              .replaceFirst(RegExp(r'^(?:一个|某个|这个|一种|某种|一类|这类)'), '');
          if (term(nodes[parent]!.label) == term(nodes[child]!.label) ||
              PropositionConsistency.normalize(nodes[parent]!.definition) ==
                  PropositionConsistency.normalize(nodes[child]!.definition)) {
            throw const FormatException(
                '同义改写或仅增加“一个”等词没有新增类属判准，不能作为下位概念；个别对象应按实例说明');
          }
        }
        hierarchy.add(ConceptHierarchyEdge(
            parent,
            child,
            kind,
            insightText(m, 'explanation'),
            linkRefs(parent, child, m['references']),
            differentia: insightText(m, 'differentia'), basisKind: insightText(m, 'basis_kind').isEmpty ? 'source_assertion' : insightText(m, 'basis_kind')));
      });
    }
    for (final entry in items('meaning_links', 256).indexed) {
      attempt('meaning_links[${entry.$1}]', () {
        final m = insightObject(entry.$2);
        final from = insightText(m, 'from'), to = insightText(m, 'to');
        final kind = insightText(m, 'kind'), status = insightText(m, 'status');
        if (!nodes.containsKey(from) ||
            !nodes.containsKey(to) ||
            from == to ||
            !ConceptMeaningLink.kinds.contains(kind) ||
            !['text_claim', 'interpretation', 'definition', 'unknown']
                .contains(status) ||
            insightText(m, 'explanation').isEmpty) {
          throw const FormatException('含义连线须连接已知概念，说明关系类型、依据与解释状态');
        }
        meaningLinks.add(ConceptMeaningLink(
            from,
            to,
            kind,
            insightText(m, 'explanation'),
            status,
            linkRefs(from, to, m['references'])));
      });
    }
    String legacyNode(String label, String criterion, String universe, String p,
        List<ScopeReference> references) {
      final id = 'legacy:${insightHash([p, universe, label, criterion])}';
      nodes.putIfAbsent(
          id,
          () => SemanticConcept(
              id: id,
              label: label,
              definition: criterion,
              universe: universe,
              references: references));
      return id;
    }

    for (final entry in items('relations', 80).indexed) {
      attempt('relations[${entry.$1}]', () {
        final m = insightObject(entry.$2);
        var p = insightText(m, 'placement');
        var references = refs(m['references']);
        final endpoints =
            strings(m['node_ids']).where(nodes.containsKey).toList();
        if (ids.length > 1 && endpoints.length == 2) {
          // Placement follows where the two concepts actually live. Only the
          // locating references are repaired; the relation itself is kept.
          final shared = [
            for (final source in ids)
              if (endpoints.every((id) =>
                  nodes[id]!.references.any((r) => r.source == source)))
                source
          ];
          if (shared.isEmpty) {
            p = 'cross';
          } else if (p != 'cross' && !shared.contains(p)) {
            p = shared.contains(references.first.source)
                ? references.first.source
                : shared.first;
          }
          if (p == 'cross') {
            references = completed(endpoints, references);
            if (references.map((r) => r.source).toSet().length < 2 &&
                shared.isNotEmpty) {
              p = shared.contains(references.first.source)
                  ? references.first.source
                  : shared.first;
            }
          }
          if (p != 'cross') {
            final own = references.where((r) => r.source == p).toList();
            references =
                own.isNotEmpty ? own : completed(endpoints, const [], only: p);
          }
        }
        if (references.isEmpty) throw const FormatException('图形缺少原文依据');
        placement(p, references);
        final scopeMap = insightObject(m['scope']);
        if (insightText(scopeMap, 'basis').isEmpty &&
            scopeMap['basis_ref'] is String) {
          scopeMap['basis'] =
              referenceTable[scopeMap['basis_ref']]?.excerpt ?? '';
        }
        ConceptScope? scope;
        var declaredIds = strings(m['node_ids']);
        // Identity comes from the concept nodes. A reply that names the two
        // sets but forgets node_ids is matched by exact, unique label.
        if (scopeMap.isNotEmpty && declaredIds.length != 2) {
          final byLabel = <String>[];
          for (final key in ['set_a', 'set_b']) {
            final matches = nodes.values
                .where((n) =>
                    n.kind == 'concept' && n.label == insightText(scopeMap, key))
                .toList();
            if (matches.length == 1) byLabel.add(matches.single.id);
          }
          if (byLabel.length == 2 && byLabel.toSet().length == 2) {
            declaredIds = byLabel;
            m['node_ids'] = byLabel;
          }
        }
        if (scopeMap.isNotEmpty &&
            declaredIds.length == 2 &&
            declaredIds.every(nodes.containsKey)) {
          // Sets named in the opposite order of node_ids are swapped back so
          // the region texts keep describing the set they were written for.
          if (nodes[declaredIds[0]]!.label == insightText(scopeMap, 'set_b') &&
              nodes[declaredIds[1]]!.label == insightText(scopeMap, 'set_a')) {
            declaredIds = declaredIds.reversed.toList();
            m['node_ids'] = declaredIds;
          }
          for (var i = 0; i < 2; i++) {
            final node = nodes[declaredIds[i]]!, suffix = i == 0 ? 'a' : 'b';
            final written = insightText(scopeMap, 'criterion_$suffix');
            if (inputVersion >= 3 &&
                written.isNotEmpty &&
                PropositionConsistency.normalize(written) !=
                    PropositionConsistency.normalize(node.definition)) {
              if (inputVersion < 6) throw FormatException('成员判准与概念「${node.label}」的原定义不一致');
              issues.add(AnalysisIssue('relations[${entry.$1}].criterion_$suffix',
                  '成员判准已统一为概念「${node.label}」的原定义，模型改写的判准未采用。',
                  retryable: false));
            }
            scopeMap['set_$suffix'] = node.label;
            scopeMap['criterion_$suffix'] = node.definition;
          }
        }
        if (scopeMap.isNotEmpty) {
          // The client owns canonical identities, locators and protocol
          // constants, so a formal slip does not discard a whole circle. What
          // the model claims about the regions is still checked below.
          if (insightText(scopeMap, 'relation_scope').isEmpty) {
            scopeMap['relation_scope'] = 'extension';
          }
          if (declaredIds.length == 2 && declaredIds.every(nodes.containsKey)) {
            final shared = {for (final id in declaredIds) nodes[id]!.universe};
            if (shared.length == 1 && shared.single.isNotEmpty) {
              final canonical = shared.single;
              final written = insightText(scopeMap, 'universe');
              // Allow an expanded label only when it retains the entire canonical
              // wording in order. Leave other domains for the consistency check.
              var offset = 0;
              for (final unit in written.codeUnits) {
                if (offset < canonical.length && unit == canonical.codeUnitAt(offset)) offset++;
              }
              if (written.isEmpty || (inputVersion >= 6 && offset == canonical.length)) {
                scopeMap['universe'] = canonical;
              }
            }
          }
          if (insightText(scopeMap, 'justification').isEmpty) {
            scopeMap['justification'] = insightText(m, 'statement');
          }
          final located = references.map((r) => r.excerpt).join('\n');
          final basis = insightText(scopeMap, 'basis');
          if (scopeMap['illustration'] != true &&
              (basis.runes.length < 2 || !located.contains(basis))) {
            scopeMap['basis'] = references.first.excerpt;
          }
          final gaps = MeaningCircleContract.gaps(scopeMap);
          if (gaps.isNotEmpty) throw FormatException(gaps.join('；'));
          scope = ConceptScope.parse(
              scopeMap, references.map((r) => r.excerpt).join('\n'));
          if (scope != null &&
              [QuoteRelation.subset, QuoteRelation.superset]
                  .contains(scope.relation) &&
              PropositionConsistency.normalize(scope.criterionA) ==
                  PropositionConsistency.normalize(scope.criterionB)) {
            throw const FormatException('同一论域中的相同成员判准不能支持有独有成员的真包含');
          }
          if (scope == null ||
              scope.relation == QuoteRelation.disjoint ||
              scope.setA == scope.setB) {
            throw const FormatException('概念关系必须对应第九节五种图式及明确判准');
          }
          final needed = switch (scope.relation) {
            QuoteRelation.equal => [scope.intersection],
            QuoteRelation.subset => [scope.intersection, scope.onlyB],
            QuoteRelation.superset => [scope.intersection, scope.onlyA],
            QuoteRelation.overlap => [
                scope.intersection,
                scope.onlyA,
                scope.onlyB
              ],
            QuoteRelation.siblings => [
                scope.onlyA,
                scope.onlyB,
                scope.otherMember
              ],
            _ => <String>[]
          };
          if (needed.any((s) => s.isEmpty))
            throw const FormatException('图形缺少对应区域的成员与范围依据');
          if (scope.relation == QuoteRelation.partition &&
              (scope.parts.length < 2 ||
                  scope.parts
                      .any((p) => p.criterion.isEmpty || p.example.isEmpty))) {
            throw const FormatException('穷尽划分需要各个子类的判准和实例');
          }
        }
        var statement = insightText(m, 'statement');
        var status = insightText(m, 'status');
        // Preserve the distinction between a supplied definition and a claim about the source.
        if (scope?.basisKind == 'analytic_definition') {
          if (status == 'text_claim') throw const FormatException('分析性范围不能冒充原句主张');
          if (status == 'interpretation') status = 'definition';
        }
        if (statement.isEmpty && scope != null) statement = scope.justification;
        if (statement.isEmpty ||
            !['text_claim', 'interpretation', 'definition', 'unknown']
                .contains(status) ||
            (scope != null && status == 'unknown')) {
          throw const FormatException('图形缺少判断的理由或认识状态');
        }
        final consistency = PropositionConsistency.check(
            statement, references.map((r) => r.excerpt).join('\n'));
        if (scope?.illustration != true && scope?.basisKind != 'analytic_definition' &&
            (consistency.status == VerificationStatus.contradicted ||
                consistency.reason.contains('强化了'))) {
          scope = null;
          status = 'unknown';
          statement = '$statement\n${consistency.reason}';
          issues.add(AnalysisIssue(
              'relations[${entry.$1}].consistency', consistency.reason,
              retryable: false));
        }
        var nodeIds = strings(m['node_ids']);
        var partIds = strings(m['part_ids']);
        var universeId = insightText(m, 'universe_id');
        final intersectionId = insightText(m, 'intersection_id');
        if (scope != null) {
          if (inputVersion >= 5 && nodeIds.isEmpty) throw const FormatException('新版含义圈须引用明确的概念身份，不能从标题暗中补造节点');
          if (inputVersion >= 5 && nodeIds.length == 2 && nodeIds.every(nodes.containsKey) && nodeIds.any((id) => nodes[id]!.universe != scope!.universe)) throw const FormatException('范围关系须采用节点所定义的同一论域');
          if (nodeIds.isEmpty) {
            nodeIds = [
              legacyNode(
                  scope.setA, scope.criterionA, scope.universe, p, references),
              legacyNode(
                  scope.setB, scope.criterionB, scope.universe, p, references)
            ];
            if (scope.parts.isNotEmpty ||
                scope.relation == QuoteRelation.siblings) {
              universeId = legacyNode(scope.universe, scope.universe,
                  scope.universe, p, references);
              partIds = [
                for (final part in scope.parts)
                  legacyNode(
                      part.term, part.criterion, scope.universe, p, references)
              ];
            }
          }
          if (nodeIds.length != 2 ||
              nodeIds.toSet().length != 2 ||
              nodeIds.any((id) =>
                  !nodes.containsKey(id) || nodes[id]!.kind != 'concept') ||
              nodes[nodeIds[0]]!.label != scope.setA ||
              nodes[nodeIds[1]]!.label != scope.setB ||
              partIds.length != scope.parts.length ||
              partIds.toSet().length != partIds.length ||
              partIds.any((id) =>
                  !nodes.containsKey(id) || nodes[id]!.kind != 'concept') ||
              partIds.indexed.any((part) =>
                  nodes[part.$2]!.label != scope!.parts[part.$1].term) ||
              ((scope.parts.isNotEmpty ||
                      scope.relation == QuoteRelation.siblings) &&
                  !nodes.containsKey(universeId))) {
            throw const FormatException('关系节点身份与概念、子类或上位范围不一致');
          }
          if (inputVersion >= 5) {
            bool subclass(String parent, String child, Set<String> seen) =>
                parent == child || (seen.add(parent) &&
                [...knownHierarchy, ...hierarchy].where((e) => e.kind == 'subtype' && e.parent == parent)
                    .any((e) => subclass(e.child, child, seen)));
            final aAboveB = subclass(nodeIds[0], nodeIds[1], {});
            final bAboveA = subclass(nodeIds[1], nodeIds[0], {});
            if (([QuoteRelation.overlap, QuoteRelation.siblings].contains(scope.relation) && (aAboveB || bAboveA)) ||
                (scope.relation == QuoteRelation.subset && aAboveB) ||
                (scope.relation == QuoteRelation.superset && bAboveA)) {
              throw const FormatException('含义范围判断与已列类属限定冲突，不能同时画成包含和部分相交或互斥');
            }
          }
        }
        if (scope == null &&
            nodeIds.isNotEmpty &&
            (nodeIds.length != 2 ||
                nodeIds.toSet().length != 2 ||
                nodeIds.any((id) => !nodes.containsKey(id)))) {
          throw const FormatException('非外延关系的连线须引用两个不同的已知概念身份');
        }
        if (nodeIds.length == 2) coverSources(nodeIds, references);
        if (intersectionId.isNotEmpty && (scope?.relation != QuoteRelation.overlap || !nodes.containsKey(intersectionId) || nodeIds.contains(intersectionId) || nodes[intersectionId]!.kind != 'concept')) throw const FormatException('命名交集须引用独立概念身份，且对应部分相交的共同范围');
        if (intersectionId.isNotEmpty) {
          bool below(String parent, Set<String> seen) => parent == intersectionId || (seen.add(parent) &&
              [...knownHierarchy, ...hierarchy].where((e) => e.kind == 'subtype' && e.parent == parent).any((e) => below(e.child, seen)));
          if (nodes[intersectionId]!.universe != scope!.universe || !nodeIds.every((id) => below(id, {}))) throw const FormatException('命名交集须属于同一论域，并同时保留两个上位概念的规定');
        }
        final outcome = scope != null
            ? 'drawable'
            : insightText(m, 'outcome') == 'needs_context' ||
                    status == 'unknown'
                ? 'needs_context'
                : 'non_extensional';
        relations.add(SemanticRelation(p, statement, status, scope, references,
            nodeIds: nodeIds,
            partIds: partIds,
            universeId: universeId,
            intersectionId: intersectionId,
            outcome: outcome));
      });
    }
    for (final entry in items('grounds', 64).indexed) {
      attempt('grounds[${entry.$1}]', () {
        final m = insightObject(entry.$2),
            kind = insightText(insightObject(entry.$2), 'kind');
        final status = insightText(m, 'status'),
            position = insightText(m, 'spatial_relation');
        if (!['evidence', 'cause', 'time', 'space', 'motive'].contains(kind) ||
            !['text_claim', 'interpretation', 'unknown', 'example'].contains(status) ||
            ['from', 'to', 'link'].any((k) => insightText(m, k).isEmpty)) {
          throw const FormatException('根据图须区分认识根据、因果、时间、空间与动机');
        }
        if (kind == 'space' &&
            ![
              'left',
              'right',
              'above',
              'below',
              'inside',
              'outside',
              'unspecified'
            ].contains(position)) {
          throw const FormatException('空间图缺少原文中对象的相对位置');
        }
        final temporal = insightText(m, 'temporal_relation');
        if (inputVersion >= 6 && kind == 'time' && !['before','after','during','simultaneous'].contains(temporal)) {
          throw const FormatException('时间根据须区分具体事件的先后、同时或处于同一时段；季节意象和句中背景不能直接画成先后箭头');
        }
        if (inputVersion >= 6 && ['time','space'].contains(kind) && map['material_kind'] == 'metaphor' &&
            RegExp(r'原句|句中|所给出|时间背景|向内.*发现').hasMatch('${m['from']} ${m['to']}')) {
          throw const FormatException('诗性措辞不能硬套成时间或空间根据；请使用意义高度对应的相关案例及其具体事件');
        }
        if (status == 'example' && !refs(m['references']).any((r) => alignedCases.any((c) => c.id == r.source))) {
          throw const FormatException('教学案例根据须引用已明确标注的相关案例');
        }
        final experienceIds = strings(m['experience_ids']);
        if (experienceIds.any((id) => !nodes.containsKey(id) || !['experience','formal'].contains(nodes[id]!.kind))) {
          throw const FormatException('认识根据的直观内容须引用已有的具体经验或形式构造');
        }
        grounds.add(GroundDiagram(
            kind,
            insightText(m, 'from'),
            insightText(m, 'to'),
            insightText(m, 'link'),
            status,
            refs(m['references']),
            position: position, temporalRelation: temporal.isEmpty ? 'unspecified' : temporal,
            premises:strings(m['premises']),experienceIds:experienceIds));
      });
    }
    for (final entry in items('judgments', 64).indexed) {
      attempt('judgments[${entry.$1}]', () {
        final m = insightObject(entry.$2),
            p = insightText(insightObject(entry.$2), 'placement');
        final references = refs(m['references']);
        placement(p, references);
        if (insightText(m, 'question').isEmpty ||
            [insightText(m, 'difference'), insightText(m, 'basis')]
                .every((s) => s.isEmpty)) {
          throw const FormatException('判断力分析须指出当前问题及区分或根据');
        }
        judgments.add(JudgmentInsight(
            placement: p,
            question: insightText(m, 'question'),
            common: insightText(m, 'common'),
            difference: insightText(m, 'difference'),
            decisive: insightText(m, 'decisive'),
            conditions: insightText(m, 'conditions'),
            basis: insightText(m, 'basis'),
            unknown: insightText(m, 'unknown'),
            references: references));
      });
    }
    final badRelations = <int>{};
    final containment = <String, List<(String, int)>>{};
    final proper = <(String, String, int)>[];
    String vertex(SemanticRelation r, String id) => '${r.scope!.universe}::$id';
    for (final indexed in relations.indexed) {
      final r = indexed.$2, scope = r.scope;
      if (scope == null || r.nodeIds.length != 2) continue;
      final a = vertex(r, r.nodeIds[0]), b = vertex(r, r.nodeIds[1]);
      void edge(String from, String to) =>
          containment.putIfAbsent(from, () => []).add((to, indexed.$1));
      if (scope.relation == QuoteRelation.equal) {
        edge(a, b);
        edge(b, a);
      }
      if (scope.relation == QuoteRelation.subset) {
        edge(a, b);
        proper.add((a, b, indexed.$1));
      }
      if (scope.relation == QuoteRelation.superset) {
        edge(b, a);
        proper.add((b, a, indexed.$1));
      }
      for (var j = 0; j < indexed.$1; j++) {
        final other = relations[j], previous = other.scope;
        if (previous == null ||
            other.nodeIds.length != 2 ||
            previous.universe != scope.universe ||
            other.nodeIds.toSet().difference(r.nodeIds.toSet()).isNotEmpty)
          continue;
        final types = {scope.relation, previous.relation};
        if ((types.contains(QuoteRelation.overlap) &&
                types.any((t) => [
                      QuoteRelation.subset,
                      QuoteRelation.superset,
                      QuoteRelation.equal,
                      QuoteRelation.siblings
                    ].contains(t))) ||
            (types.contains(QuoteRelation.siblings) &&
                types.any((t) => [
                      QuoteRelation.subset,
                      QuoteRelation.superset,
                      QuoteRelation.equal
                    ].contains(t)))) {
          badRelations.addAll([indexed.$1, j]);
        }
      }
    }
    for (final (a, b, index) in proper) {
      final queue = <(String, List<int>)>[(b, [])], seen = <String>{};
      for (var i = 0; i < queue.length; i++) {
        final (at, path) = queue[i];
        if (at == a) {
          badRelations.addAll([index, ...path]);
          break;
        }
        if (!seen.add(at)) continue;
        for (final (next, relation) in containment[at] ?? <(String, int)>[]) {
          queue.add((next, [...path, relation]));
        }
      }
    }
    for (final index in badRelations) {
      final r = relations[index];
      const reason = '这些外延断言在同一论域不能同时成立；请核对包含方向或互斥/交叉判准，尚不能判断应采纳哪条。';
      issues.add(
          AnalysisIssue('relations[$index]', reason, originalItem: r.toJson()));
      relations[index] = SemanticRelation(
          r.placement, '${r.statement}\n$reason', 'unknown', null, r.references,
          nodeIds: r.nodeIds,
          partIds: r.partIds,
          universeId: r.universeId,
          intersectionId: r.intersectionId,
          outcome: 'needs_context');
    }
    // Concept paths are interpretations made for a purpose, so they carry no
    // source citation of their own; they start from the quote's core concept.
    final paths = <ConceptPath>[];
    for (final entry in items('paths', 60).indexed) {
      attempt('paths[${entry.$1}]',
          () => paths.add(parseConceptPath(entry.$2, entry.$1, nodes.values)));
    }
    final goals = <PathGoal>[];
    for (final entry in items('goals', 12).indexed) {
      attempt('goals[${entry.$1}]', () {
        final m = insightObject(entry.$2);
        final label = insightText(m, 'label');
        if (label.isEmpty || label.runes.length > 40) {
          throw const FormatException('目的或终点的名称需为 1 到 40 个字');
        }
        if (goals.any((g) => g.label == label)) return;
        final id = insightText(m, 'id');
        goals.add(PathGoal(id.isEmpty ? 'goal${goals.length + 1}' : id, label,
            criterion: insightText(m, 'criterion'),
            origin: insightText(m, 'origin') == 'model' ? 'model' : 'user'));
      });
    }
    // Persist diagnostics so a partial cached response can still be repaired.
    for (final raw in items('issues', 60)) {
      final m = insightObject(raw),
          message = insightText(insightObject(raw), 'message');
      if (message.isNotEmpty &&
          !issues.any((i) => i.path == insightText(m, 'path'))) {
        issues.add(AnalysisIssue(insightText(m, 'path'), message,
            retryable: m['retryable'] != false,
            originalItem: m['original_item'] is Map
                ? insightObject(m['original_item'])
                : null));
      }
    }
    final recommendation = insightText(map, 'recommended_view');
    final result = SemanticScope(relations, grounds,
        alignedCases: alignedCases,
        paths: paths,
        goals: goals,
        analysisPurpose: insightText(map, 'analysis_purpose'),
        selectionStrategy: insightText(map, 'selection_strategy'),
        analysisSummary: insightText(map, 'analysis_summary'),
        sourceVersion:
            (map['source_schema_version'] ?? map['schema_version']) is int
                ? (map['source_schema_version'] ?? map['schema_version']) as int
                : 1,
        materialKind: const [
          'fact',
          'definition',
          'metaphor',
          'argument',
          'experience'
        ].contains(map['material_kind'])
            ? '${map['material_kind']}'
            : 'unknown',
        propositions: propositions,
        concepts: nodes.values.toList(),
        hierarchy: hierarchy,
        meaningLinks: meaningLinks,
        judgments: judgments,
        issues: issues,
        model: readableModelName(model),
        recommendedView: EpistemicViewKind.values
            .where((k) => k.name == recommendation)
            .firstOrNull);
    if (!result.hasContent)
      throw FormatException(issues.firstOrNull?.message ?? '分析未返回可用内容，请重新分析');
    return result;
  }

  /// A repaired item replaces its previous version; untouched valid items survive.
  /// The same reading with different concept paths and goals; nothing else
  /// changes, so adding routes never disturbs the concepts, circles or grounds.
  SemanticScope withPaths({List<ConceptPath>? paths, List<PathGoal>? goals}) =>
      SemanticScope(relations, grounds,
          model: model,
          sourceVersion: sourceVersion,
          materialKind: materialKind,
          alignedCases: alignedCases,
          paths: paths ?? this.paths,
          goals: goals ?? this.goals,
          analysisPurpose: analysisPurpose,
          selectionStrategy: selectionStrategy,
          propositions: propositions,
          concepts: concepts,
          hierarchy: hierarchy,
          meaningLinks: meaningLinks,
          judgments: judgments,
          issues: issues,
          recommendedView: recommendedView);

  SemanticScope merge(SemanticScope other) {
    List<T> combine<T>(List<T> a, List<T> b, String Function(T) key) {
      final map = {for (final v in a) key(v): v};
      for (final v in b) {
        map[key(v)] = v;
      }
      return map.values.toList();
    }

    return SemanticScope(
        combine(
            relations,
            other.relations,
            (r) =>
                '${r.placement}:${r.nodeIds.isEmpty ? r.statement : r.nodeIds.join('|')}'),
        combine(grounds, other.grounds, (g) => '${g.kind}:${g.from}:${g.to}'),
        model: other.model.isEmpty ? model : other.model,
        sourceVersion: sourceVersion < other.sourceVersion
            ? sourceVersion
            : other.sourceVersion,
        materialKind:
            other.materialKind == 'unknown' ? materialKind : other.materialKind,
        alignedCases: combine(alignedCases, other.alignedCases, (c) => c.id),
        paths: combine(paths, other.paths, (p) => p.id),
        goals: combine(goals, other.goals, (g) => g.id),
        analysisPurpose: other.analysisPurpose.isEmpty ? analysisPurpose : other.analysisPurpose,
        selectionStrategy: other.selectionStrategy.isEmpty ? selectionStrategy : other.selectionStrategy,
        analysisSummary: other.analysisSummary.isEmpty ? analysisSummary : other.analysisSummary,
        propositions: combine(propositions, other.propositions, (p) => p.id),
        concepts: combine(concepts, other.concepts, (c) => c.id),
        hierarchy: combine(hierarchy, other.hierarchy,
            (e) => '${e.parent}:${e.kind}:${e.child}'),
        meaningLinks: combine(meaningLinks, other.meaningLinks,
            (e) => '${e.from}:${e.kind}:${e.to}'),
        judgments: combine(
            judgments, other.judgments, (j) => '${j.placement}:${j.question}'),
        issues: combine(issues, other.issues, (i) => '${i.path}:${i.message}'),
        recommendedView: other.recommendedView ?? recommendedView);
  }

  Map<String, dynamic> toJson() => {
        'schema_version': version,
        'source_schema_version': sourceVersion,
        'material_kind': materialKind,
        'analysis_purpose': analysisPurpose, 'selection_strategy': selectionStrategy,'analysis_summary':analysisSummary,
        'aligned_cases': alignedCases.map((c) => c.toJson()).toList(),
        'propositions': propositions.map((p) => p.toJson()).toList(),
        'recommended_view': recommendedView?.name,
        'concepts': concepts.map((c) => c.toJson()).toList(),
        'hierarchy': hierarchy.map((e) => e.toJson()).toList(),
        'meaning_links': meaningLinks.map((e) => e.toJson()).toList(),
        'judgments': judgments.map((j) => j.toJson()).toList(),
        'relations': relations.map((r) => r.toJson()).toList(),
        'grounds': grounds.map((g) => g.toJson()).toList(),
        'paths': paths.map((p) => p.toJson()).toList(),
        'goals': goals.map((g) => g.toJson()).toList(),
        'issues': issues.map((e) => e.toJson()).toList(),
      };
}
