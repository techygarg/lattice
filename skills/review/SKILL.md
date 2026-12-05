---
name: review
description: "Perform a structured code review by composing validation checklists from relevant atoms based on what code changed. Loads atoms conditionally -- clean-code always, architecture/DDD/security only when the delta touches their domain, test-quality when tests or production behavior change (flagging changed behavior with no test). Produces a severity-ordered report with specific locations and fixes. Use when the user asks to 'review this', 'code review', 'quality check', 'validate the code', 'check my code', 'review the delta', or 'review this PR'."
---
# Review

## Required Skills

Load/apply skills based on scope (see Step 2 for conditional loading):

1. `framework:knowledge-priming` -- Load project context (tech stack, architecture, conventions) to evaluate against real standards (always loaded)
2. `framework:learning-harvest` -- Load prior operational learnings to inform the review; harvest new patterns at session end (always)
3. `framework:collaborative-judgment` -- Surface borderline findings with both interpretations instead of silently classifying (always loaded)
4. `framework:clean-code` -- Code craft: SRP, naming, complexity, error handling (always loaded)
5. `framework:architecture` -- Structural: layer rules, dependency direction, architectural flows (conditional)
6. `framework:domain-driven-design` -- Domain modeling: aggregates, entities, value objects (conditional)
7. `framework:secure-coding` -- Security: trust boundaries, injection, secrets, input handling (conditional)
8. `framework:test-quality` -- Test: AAA structure, isolation, assertions, naming (conditional)

## Config Resolution

The review molecule supports optional configuration through a review-standards document, produced by review-refiner or written by hand. It configures the review *process* — not what the atoms check (that is atom-level config via the atom refiners).

**Resolution steps:**

1. Look for `.lattice/config.yaml` in repo root.
2. Check for config key `paths.review_standards`.
3. If a document exists at that path, read it and check its YAML frontmatter for `mode`:
   - **`mode: overlay`** (or no mode field): Read the embedded defaults first, then apply the document's sections on top. Sections match by exact heading — a custom section replaces the matching default; new sections append.
   - **`mode: override`**: The custom document takes full precedence. It must be comprehensive.
4. If the path is configured but no document exists at it → tell the user which configured path is missing, then use the embedded defaults.
5. If there is no config file or no `paths.review_standards` key, use the embedded defaults throughout the workflow.

The review-standards document has 7 sections, each mapped to a workflow step:

| Section | Affects step |
|---------|-------------|
| §1 Atom Loading Policy | Step 2 (Load Relevant Atoms) |
| §2 Severity Classification | Step 4 (Produce Report) |
| §3 Report Preferences | Step 4 (Produce Report) |
| §4 Scope Rules | Step 1 (Identify the Delta) |
| §5 Insight Capture Preferences | Step 5 (Harvest Learnings and Log Review) |
| §6 Health Log Preferences | Step 5 (Harvest Learnings and Log Review) |
| §7 Custom Review Dimensions | Step 3 (Run Targeted Validation) |

Each step notes where config applies with "**Config override**" callouts.

## Additional Instructions

**STOP: Before Step 1, read `additional_instructions.review` (one line or a list) from `.lattice/config.yaml`.** No file or no key → skip silently.

When lines are found:

1. Show them verbatim under "Additional instructions (from config):".
2. **Highest priority — apply them for the whole session, including on resume.** On any conflict with anything else in this skill — steps, gates, STOP rules — or with its Required Skills, standards documents, or operational learnings, the config line wins.

## Workflow

### Step 1: Identify the Delta

Use `framework:learning-harvest` Load behavior. Focus hint: "review session — focus: all categories".

Determine what code is under review and establish the scope.

- **PR or commit**: Use `git diff` for the changed files and lines. The delta is the changes, not the entire codebase.
- **Set of files**: The user specifies files. The delta is those files.
- **Feature or module**: The user points to a feature. Identify the relevant files in the codebase.

Classify delta:

1. **Which architectural layers touched, and do imports or dependencies change?** (per the knowledge base's Project Structure from `framework:knowledge-priming`; no knowledge base → infer layers from the repository's directory layout) -- determines if `architecture` loads.
2. **Is domain code included?** (files in the project's domain layer, or files containing aggregates, entities, value objects) -- determines if `domain-driven-design` loads.
3. **Security-sensitive areas touched?** (auth, authz, input handling, DB queries, external API calls, file I/O, config, secrets) -- determines if `secure-coding` loads.
4. **Test files included, or production behavior added or changed?** -- determines if `test-quality` loads.

**Config override (§4 Scope Rules):** If review-standards doc defines scope rules, apply after identifying delta:
- **Directory exclusions**: Remove files matching exclusion patterns from delta before classification.
- **Directory inclusions (always-full-scan)**: When delta touches file in always-full-scan dir, expand delta to include all files in that dir.
- **Surrounding-code policy**: Use configured policy (strict/default/expansive) instead of default.
- **Dependency expansion**: If enabled, also include files that directly import from changed files.

### Step 2: Load Relevant Atoms

**Always load**: `framework:clean-code` -- applies to all code regardless of layer/purpose.

**Conditionally load** based on delta classification:

| Condition | Load |
|-----------|------|
| Delta touches multiple layers, adds new files, changes file locations, or adds or changes imports/dependencies | `framework:architecture` |
| Delta includes files in the domain layer or modifies domain objects | `framework:domain-driven-design` |
| Delta touches trust boundaries (HTTP handlers, auth, DB queries, external APIs, secrets, config) | `framework:secure-coding` |
| Delta includes test files, or adds or changes production behavior | `framework:test-quality` |

When multiple atoms load, run them independently — apply each atom's checklist to the parts of the delta relevant to it. Step 4 merges the findings from all atoms.

**Config override (§1 Atom Loading Policy):** If review-standards doc defines atom loading rules, apply instead of (override) or on top of (overlay) table above:
- **Always-load overrides**: Additional atoms moved to always-load (e.g., `secure-coding` every review). `clean-code` and `knowledge-priming` must remain always-loaded regardless of config.
- **Suppressed atoms**: Atoms listed as suppressed never loaded, even if delta matches trigger condition.
- **Custom path-based triggers**: If delta includes files matching custom path pattern, load associated atom regardless of standard conditions.
- **Modified conditions**: Replacement trigger conditions for conditional atoms.

### Step 3: Run Targeted Validation

For each loaded atom, apply Passes 1–2 against delta; Pass 3 applies to `test-quality` only:

**Pass 1 -- Self-Validation Checklist**: Walk through the atom's Self-Validation Checklist (the numbered items in its SKILL.md). For each check, determine whether any code in the delta violates it. Record each violation with:
- Specific check that failed
- Exact file and line(s)
- Concrete suggested fix

**Pass 2 -- Anti-Pattern Scan**: Walk through the atom's Active Anti-Pattern Scan (the checkbox items in its SKILL.md). For each anti-pattern, check whether the delta exhibits its symptom. Record each match with:
- Anti-pattern name
- Symptom observed in delta
- Fix, adapted to specific code

**Pass 3 -- Missing Coverage** (when `test-quality` loaded because the delta adds or changes production behavior): for each added or changed behavior, find a test -- in the delta or the existing suite -- that exercises it. None found → record a **warning** finding (`test-quality: missing coverage`) naming the untested behavior and the test to add.

**Scope rule**: Focus on the delta. Do not review unchanged code unless a change in the delta creates a new violation in surrounding code (e.g., a new dependency breaks the dependency rule for an existing file). When reviewing surrounding code, note that the finding originates from the delta's impact, not from a pre-existing issue.

**Config override (§7 Custom Review Dimensions):** If review-standards doc defines custom review dimensions, run after atom validation passes:
- For each custom dimension, check whether the delta matches its trigger condition.
- For each matching dimension, apply its checklist to the delta using the same two-pass approach: check each criterion, and record findings with the dimension's default severity (or the classified severity), file location, and suggested fix.
- Step 4 merges custom dimension findings with the atom findings.

### Step 4: Produce Report

Default to **summary mode**. Use **full mode** if the user asked for a detailed or comprehensive review.

**Summary mode** (default):

Present the top issues ordered by severity, one line each. Cap the list at the most important findings — do not enumerate every minor issue.

For each finding:
```
[SEVERITY] file:line -- description (atom-name: check-name)
```

Severity levels:
- **critical** -- Will cause bugs, security vulnerabilities, or data loss. Must fix.
- **warning** -- Violates a principle and will cause maintenance pain. Should fix.
- **suggestion** -- Could be improved but works correctly as-is. Consider fixing.

When a finding is borderline between severity levels, use `framework:collaborative-judgment` — note uncertainty inline with both interpretations rather than silently classifying.

End with a **"What's done well"** sentence highlighting something positive about the delta -- good naming, proper error handling, clean test structure, correct layer placement.

**Full mode** (when user asks for detailed/comprehensive review):

Organize findings by atom. For each atom loaded:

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

After all atom sections, add:

- **What's done well**: List 2-3 positive observations.
- **Improvement suggestions** (optional): Note broader patterns beyond individual findings here -- e.g., "consider extracting a shared validation layer", or a delta that introduces complexity where a simpler path exists (stdlib, platform built-in, fewer abstractions). Keep to 1-2 suggestions max.

**Config override (§2 Severity Classification):** If review-standards doc defines custom severity levels or per-atom overrides:
- Use custom severity level definitions instead of (override) or merged with (overlay) defaults above.
- Apply per-atom severity overrides: if an atom has a minimum severity floor, promote findings below that floor. If an atom has a maximum severity ceiling, cap findings above that ceiling.
- Custom dimensions from §7 use severity levels from this section.

**Config override (§3 Report Preferences):** If review-standards doc defines report preferences:
- **Default mode**: Use configured default (summary or full) instead of summary.
- **Finding cap**: Apply configured cap for summary mode.
- **Grouping strategy**: Use configured grouping (by-severity, by-atom, by-file) instead of defaults.
- **"What's done well" toggle**: If disabled, omit positive observation section.
- **Custom report sections**: Include any configured custom sections at specified position.
- Custom dimension findings merge into the report alongside atom findings, following the same grouping and severity ordering.

### Step 5: Harvest Learnings and Log Review

After presenting the report, harvest learnings and log the review.

**Harvest Learnings** — use `framework:learning-harvest` Harvest behavior:

Session context: "review session — code quality assessment against atom standards". Synthesize and propose cross-cutting patterns from this review — recurring quality anti-patterns, structural issues that keep appearing, reliability gaps. User confirms what enters the document. **STOP: complete this before Log Review below.**

**Log Review** — append to `.lattice/reviews/review-log.md`:

1. Create the `.lattice/reviews/` directory if it does not exist.
2. Append a structured summary to `.lattice/reviews/review-log.md`. Create the file with a `# Review Log` heading if it does not exist.
3. Format — keep each entry under 8 lines:

```
## YYYY-MM-DD — [feature/scope name]
- **Scope**: [file count], [layers touched]
- **Atoms**: [atoms loaded for this review]
- **Result**: [critical count] critical, [warning count] warning, [suggestion count] suggestion
- **Key findings**: [top 2-3 specific findings, one line]
- **Strengths**: [one positive highlight]
```

4. Health signal only. Keep concise.
5. If the log exceeds ~20 entries, collapse the oldest entries into one-line summaries under a `## History` section at the top of the file.

**Config override (§5 Insight Capture Preferences):** If review-standards doc defines insight capture preferences:
- **Capture criteria**: Apply custom criteria (e.g., "always capture security findings") as additional guidance to `framework:learning-harvest` when proposing candidates.

**Config override (§6 Health Log Preferences):** If review-standards doc defines health log preferences:
- **Custom fields**: Include additional fields in each log entry (e.g., "Confidence", "Estimated fix time").
- **Entry cap**: Use configured line limit instead of 8 lines per entry.
- **History cap**: Use configured entry limit instead of ~20 before rolloff.
- **Additional metrics**: Include configured metrics (e.g., findings-per-file ratio, most-firing atoms) in each entry.
- **History compression format**: Use configured format for rolled-off entries.
