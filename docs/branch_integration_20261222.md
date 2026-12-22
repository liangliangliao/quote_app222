# Branch integration 2026-12-22

Baseline main: 3a1630975528560c2c54d9642fdd557f7d9b6127.
221 remote branches were inspected; 15 branch tips were not ancestors of main.
The integration uses the latest voice alarm branch as the base, including #207,
#209, #210, #211 and the current PRP plugin ancestor.

## Independent active changes
- claude/zhaojian-v1: retain official OpenAI endpoint check for credentials.
- codex/self-os-principles-v28: merge experience evidence, principles and safeguards.
- codex/tal-failure-change-v1.1: merge Tal reflection and change flows.
- fix/schopenhauer-concept-graphs: merge goal-directed concept paths and CI official Flutter engine mirror ordering.
- fix/schopenhauer-audit-economy-20261103: merge durable graph archive and grounded graph UI; preserve goal paths and grounds requests; keep both APK delivery document lists.

## Historical conflicting alternatives
- chore/manual-apk-build-ci-20261018 and its revert/restore-automatic-apk-build-20261018: record both histories, retain the current automatic push/PR and manual build workflow. The manual-only design was explicitly reversed.
- feature/will-mirror-v28-discovery: legacy implementation was explicitly retired by 483b987b and replaced by c94151a1. Do not resurrect removed Dart files, obsolete reminder state, or old CI. Preserve old audit/validation as reference.
- feature/prp-plugin-claude-v1: alternate first batch predates the currently active PRP v1.1.0 with the Tal integration. Keep the newer plugin API, runtime, settings and evidence records; preserve old audit and version notes as references rather than combining incompatible classes.
- codex/schopenhauer-epistemic-depth-20261102: conflicting older typed QuoteEpistemicPath and QuoteRelation.equivalent are superseded in the active schema by cognition.abstractions/concept_scopes, QuoteRelation.equal/partition/siblings, newer grounded graph and reader. Preserve older design note; do not reintroduce incompatible enum or replace current quote deduplication. The old exact data schema is not separately activated.

No source branches are deleted. Their commits remain accessible by merge ancestry.
Actual combined build/test status must be checked on the final resulting commit.
