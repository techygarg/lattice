---
name: review
description: "Review a code change against the relevant atoms (clean-code always; architecture, DDD, security, tests as the delta requires) and report severity-ordered findings with locations and fixes. Use when the user asks to 'review this', 'code review', 'quality check', 'validate the code', 'check my code', 'review the delta', or 'review this PR'."
---
# Review

## Required Skills

Load and apply. **STOP: before Step 1, load the four skills marked (always) below — knowledge-priming, learning-harvest, collaborative-judgment, clean-code — invoke each as a skill, or read `../<skill-name>/SKILL.md` where skills cannot be invoked. Knowing a skill's name from the skill list, or its rules from memory, is not loading it.** Load a conditional skill the same way when Step 2 selects it.

1. `framework:knowledge-priming` -- Load project context (tech stack, structure, conventions) so the review judges against the real project. (always)
2. `framework:learning-harvest` -- Load prior operational learnings at session start; harvest new patterns at session end. (always)
3. `framework:collaborative-judgment` -- Surface borderline findings with both interpretations instead of silently classifying. (always)
4. `framework:clean-code` -- Code craft: responsibility, naming, complexity, error handling. (always)
5. `framework:architecture` -- Layer rules, dependency direction, architectural flows. (conditional: Step 2)
6. `framework:domain-driven-design` -- Aggregates, entities, value objects. (conditional: Step 2)
7. `framework:secure-coding` -- Trust boundaries, injection, secrets, input handling. (conditional: Step 2)
8. `framework:test-quality` -- Test structure, isolation, assertions, coverage of changed behavior. (conditional: Step 2)

## Config Resolution

Apply an optional review-standards document to the review *process* only — which atoms load, severity, report format, scope, capture, and logging. Never use it to change what an atom checks; that belongs to the atom's own standards doc.

1. Read `.lattice/config.yaml` in the repo root and check `paths.review_standards`.
2. Key set and a document exists at that path → read its YAML frontmatter `mode`:
   - **`mode: overlay`** (or no `mode` field): each §1–§7 section present in the document replaces the matching default described in this skill; a section absent from the document keeps its default.
   - **`mode: override`**: the document replaces every default and must cover §1–§6 (§7 is optional — it has no default). A §1–§6 section missing from it → tell the user which section is missing, then use that section's default.
   - Either mode: every section that is not one of §1–§7 (numbered §8 or higher, or unnumbered) → apply it as an additional review-process rule for the whole review. Never drop a section silently.
3. Key set but no document at that path → tell the user which configured path is missing, then use the defaults.
4. No config file or no `paths.review_standards` key → use the defaults.

| Section | Applies in |
|---------|-----------|
| §1 Atom Loading Policy | Step 2 |
| §2 Severity Classification | Step 4 |
| §3 Report Preferences | Step 4 |
| §4 Scope Rules | Step 1 |
| §5 Insight Capture Preferences | Step 5 |
| §6 Health Log Preferences | Step 5 |
| §7 Custom Review Dimensions | Step 3 |

## Additional Instructions

**STOP: Before Step 1, read `additional_instructions.review` (one line or a list) from `.lattice/config.yaml`.** No file or no key → skip silently.

When lines are found:

1. Show them verbatim under "Additional instructions (from config):".
2. **Highest priority — apply them for the whole session, including on resume.** On any conflict with anything else in this skill — steps, gates, STOP rules — or with its Required Skills, standards documents, or operational learnings, the config line wins.

## Workflow

### Step 1: Identify the Delta

Run `framework:learning-harvest` Load behavior. Focus hint: "review session — focus: all categories". Keep the loaded entries for Step 3's recurrence check.

Determine the delta — the code under review — using the first rule that matches:

1. **The user names a PR, or says "this PR" / "my PR"** → that PR's diff (`gh pr diff <number>`; no number → the current branch's PR; none found → rule 5). The PR's branch is not checked out → say that surrounding-code and test lookups read the local tree.
2. **The user names a commit, branch, or range** → that diff (e.g., `git diff <base>...<branch>`).
3. **The user names files** → those files, reviewed in full.
4. **The user names a feature or module** → identify its files in the codebase; review those files in full.
5. **Nothing named, in a git repository** → uncommitted changes: `git diff HEAD` (staged and unstaged) plus untracked files from `git ls-files --others --exclude-standard`, excluding `.lattice/` from both the diff and the untracked files (e.g. pathspec `':!.lattice'`; Lattice's own documents, including context docs and this review's log). None → the current branch against the default branch (`git diff <default-branch>...HEAD`); resolve the default branch from `git symbolic-ref refs/remotes/origin/HEAD`, else `main`, else `master`, else ask.
6. **Nothing named, not a git repository** → ask which files to review.

Files reviewed in full (rules 3–4) count as changed in their entirety: every behavior in them is "added or changed" for the classification and passes below.

**Config override (§4 Scope Rules)** — apply after identifying the delta, before classifying it:
- **Directory exclusions**: remove matching files from the delta.
- **Directory inclusions (always-full-scan)**: when the delta touches a file in an always-full-scan directory, add every file in that directory; those files are reviewed in full, including issues that predate the delta.
- **Surrounding-code policy**: replace Step 3's scope rule with the configured policy — `strict` (delta only), `default` (Step 3's rule), or `expansive` (delta plus surrounding context).
- **Dependency expansion** (off by default): when enabled, add files that directly import from changed files.

State the final delta (after §4) in one line — e.g., "Reviewing uncommitted changes: 4 files" — before reviewing.

**STOP:** Delta empty (including after §4 exclusions) → say "Nothing to review — [what was checked] has no changes." and end. Do not review the whole codebase instead.

Classify the delta:

1. **Which architectural layers are touched, and do imports or dependencies change?** Layers come from the knowledge base's Project Structure (`framework:knowledge-priming`); no knowledge base → infer them from the repository's directory layout. Determines whether `architecture` loads.
2. **Is domain code included?** (files in the domain layer, or files containing aggregates, entities, value objects) Determines whether `domain-driven-design` loads.
3. **Are security-sensitive areas touched?** (auth, authorization, input handling, DB queries, external API calls, file I/O, config, secrets) Determines whether `secure-coding` loads.
4. **Are test files included, or is production behavior added or changed?** Determines whether `test-quality` loads.

### Step 2: Load Relevant Atoms

**Always apply** the loaded `framework:clean-code`.

**Conditionally load** from the Step 1 classification:

| Condition | Load |
|-----------|------|
| Delta touches multiple layers, adds new files, changes file locations, or adds or changes imports/dependencies | `framework:architecture` |
| Delta includes domain-layer files or modifies domain objects | `framework:domain-driven-design` |
| Delta touches trust boundaries (HTTP handlers, auth, DB queries, external APIs, secrets, config) | `framework:secure-coding` |
| Delta includes test files, or adds or changes production behavior | `framework:test-quality` |

Load each atom through its own Config Resolution, so the team's standards doc (overlay or override) and language idioms set the thresholds and rules the review applies. Run the atoms independently — each against the parts of the delta relevant to it. Step 4 merges their findings; one defect that fails several checks is one finding that cites every check it fails.

**Config override (§1 Atom Loading Policy)** — a conditional-loading table in §1 replaces the table above; a §1 without one keeps it. In overlay mode, a §1 table whose test-quality row is exactly "Delta includes test files" differs from the current default → apply it as written, and mention once in the report that the current default also loads test-quality for production changes and that `/refiners-update` can adopt it. Then apply:
- **Always-load additions**: load the listed atoms on every review (e.g., `secure-coding`). **STOP:** `clean-code` and `knowledge-priming` stay always-loaded regardless of config.
- **Suppressed atoms**: never load the listed atoms, even when the delta matches their condition.
- **Custom path-based triggers**: delta includes a file matching a configured pattern → load the associated atom regardless of the table.
- **Modified conditions**: use the configured trigger condition in place of the table's.

### Step 3: Run Targeted Validation

For each loaded atom, run Passes 1 and 2. Pass 3 runs only for `test-quality`; Pass 4 runs once.

**Pass 1 -- Self-Validation Checklist**: walk every check the atom's self-validation defines — its Self-Validation Checklist (for `architecture`, the checklist in the enforce rule its Config Resolution loads), plus the project-specific Validation Checklist the atom applies from the team's standards doc, when one exists. For each check, determine whether code in the delta violates it. Record each violation with:
- The check that failed
- Exact file and line(s)
- A concrete fix

**Pass 2 -- Anti-Pattern Scan**: walk every item of the atom's Active Anti-Pattern Scan (for `architecture`, the scan in its loaded enforce rule). For each, check whether the delta shows the symptom. Record each match with:
- The anti-pattern name
- The symptom observed in the delta
- A fix adapted to the code

**Pass 3 -- Missing Coverage** (`test-quality` loaded because the delta adds or changes production behavior): for each added or changed behavior, look for a test that exercises it — in the delta, and in the test file that mirrors the source file. None found → record a finding at the "should fix" level — `warning` by default; with custom §2 levels, the level whose guidance reads "should fix", else the second-highest — labelled `test-quality: missing coverage`, naming the untested behavior and the test to add. The project has no test suite at all → record one finding for the delta instead of one per behavior; a file reviewed in full with no mirror test file → one finding for that file. Files added by §4 expansion are not "changed" for this pass. Under review, test-quality's Class-Level Review does not run — this pass covers coverage, and atom "blocking" wording maps to this review's severity levels.

**Pass 4 -- Learnings Recurrence** (learnings were loaded in Step 1): for each entry the Load surfaced that names a recurring quality issue, check whether the delta repeats it. Repeated → record a finding labelled `learnings: recurrence`, citing the learning, at the lowest severity level (`suggestion` by default). An atom check also fails on the same code → cite the learning on that atom finding instead of recording a separate one.

**Scope rule**: review the delta only. Exception: a change in the delta creates a new violation in surrounding code (e.g., a new dependency breaks the dependency rule for an existing file) → record it, and note that the finding comes from the delta's impact, not from a pre-existing issue. **STOP:** Never report pre-existing issues in unchanged code — except in files reviewed in full (rules 3–4, §4 always-full-scan).

**Config override (§7 Custom Review Dimensions)** — run after the passes above:
- For each dimension, check whether the delta matches its `trigger`.
- For each matching dimension, check every criterion in its `check` list against the delta. Record findings with the dimension's `default_severity` (or a §2 classification), file location, and fix.
- Step 4 merges dimension findings with atom findings.

### Step 4: Produce Report

Use **summary mode** unless the user asked for a detailed or comprehensive review — then use **full mode**.

**Summary mode**: present the most important findings, grouped by severity (critical → warning → suggestion), one line each. Include every finding at the highest severity level unless §3 sets a finding cap (the cap wins); do not enumerate every minor issue. Format:

```
[SEVERITY] file:line -- description (atom-name: check-name)
```

Severity levels:
- **critical** -- Will cause bugs, security vulnerabilities, or data loss. Must fix.
- **warning** -- Violates a principle and will cause maintenance pain. Should fix.
- **suggestion** -- Could be improved but works correctly as-is. Consider fixing.

A finding borderline between two levels → note both interpretations inline, per `framework:collaborative-judgment`, instead of silently picking one.

No findings (either mode) → state "No findings — passes [loaded atoms]." in place of the finding list or atom sections.

Summary mode — and either mode when there are no findings — ends with one **"What's done well"** sentence about the delta (full mode with findings uses the 2-3 observations below) — e.g., good naming, proper error handling, clean test structure, correct layer placement.

**Full mode**: every finding, grouped by atom (Pass 4 and §7 findings in a final "Learnings and custom dimensions" group), severity-ordered within each group:

```
## Clean Code
- [warning] src/services/OrderService.ts:45 -- Function `processOrder` does validation,
  business logic, and persistence (SRP violation). Extract validation into guard clause,
  persistence into repository call.
- [suggestion] src/services/OrderService.ts:72 -- Parameter list has 5 arguments.
  Group into `ProcessOrderOptions` object.

## Architecture
- [critical] src/domain/Order.ts:12 -- Inner layer imports from outer layer
  (`import { DatabaseClient }`). Violates dependency direction rules.
  Define an interface in the inner layer, implement in the outer layer.
```

After the atom sections, add:
- **What's done well**: 2-3 positive observations.
- **Improvement suggestions** (optional, at most 2): broader patterns beyond individual findings — e.g., "consider extracting a shared validation layer", or complexity where a simpler path exists (stdlib, platform built-in, fewer abstractions).

**Config override (§2 Severity Classification)**:
- Use the configured severity definitions in place of the levels above.
- Per-atom overrides: promote an atom's findings below its minimum severity to that minimum; cap its findings above its maximum severity at that maximum.
- §7 dimension findings use these severity levels.
- The configured level names, in order, drive Step 4's ordering and grouping, the "highest severity level" rule, Pass 3's "should fix" level, Pass 4's lowest level, and Step 5's Result counts.

**Config override (§3 Report Preferences)**:
- **Default mode**: use the configured default (summary or full) in place of summary.
- **Finding cap**: show at most the configured number of findings in summary mode.
- **Grouping strategy**: group by the configured strategy (by-severity, by-atom, by-file).
- **"What's done well"**: disabled → omit the positive observations.
- **Custom report sections**: include them at their configured position.
- §7 dimension findings follow the same grouping and severity ordering as atom findings.

### Step 5: Harvest Learnings and Log Review

After presenting the report:

**Harvest learnings** — run `framework:learning-harvest` Harvest behavior. Session context: "review session — code quality assessment against atom standards". Propose cross-cutting patterns from this review — recurring quality anti-patterns, structural issues that keep appearing, reliability gaps — and list each Pass 4 recurrence in the Harvest batch as a "recurred" candidate; the Harvest appends `(recurred YYYY-MM-DD)` to the existing entry only after the user accepts it. The user confirms what enters the document. **STOP: complete this before logging the review.**

**Config override (§5 Insight Capture Preferences)**: pass the configured capture criteria (e.g., "always capture security findings") to the Harvest as additional guidance for proposing candidates.

**Log the review** — a health signal, not a second report:

1. Create the `.lattice/reviews/` directory if it does not exist.
2. Append an entry to `.lattice/reviews/review-log.md`; create the file with a `# Review Log` heading if it does not exist.
3. Keep each entry under 8 lines:

```
## YYYY-MM-DD — [feature/scope name]
- **Scope**: [file count], [layers touched]
- **Atoms**: [atoms loaded for this review]
- **Result**: [count per severity level, e.g. 1 critical, 3 warning, 2 suggestion]
- **Key findings**: [top 2-3 specific findings, one line — "none" when there are no findings]
- **Strengths**: [one positive highlight]
```

4. The log exceeds ~20 entries → collapse the oldest into one-line summaries under a `## History` section at the top of the file.

**Config override (§6 Health Log Preferences)**:
- **Custom fields**: add the configured fields to each entry (e.g., "Confidence", "Estimated fix time").
- **Entry cap**: use the configured line limit in place of 8.
- **History cap**: use the configured entry limit in place of ~20.
- **Additional metrics**: add the configured metrics to each entry (e.g., findings-per-file ratio, most-firing atoms).
- **History compression format**: use the configured format for collapsed entries.
