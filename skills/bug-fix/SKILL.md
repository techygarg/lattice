---
name: bug-fix
description: "Investigate, reproduce and safely fix a bug with a regression test first. Use when the user says 'fix this bug', 'debug this', 'investigate this failure', 'patch this regression', 'repair this issue', or 'why is this broken'."
---

# Bug Fix

## Required Skills

Load and apply. **STOP: before Step 1, load all six skills marked (always) below — knowledge-priming, context-anchoring, learning-harvest, collaborative-judgment, clean-code, test-quality — invoke each as a skill, or read `../<skill-name>/SKILL.md` where skills cannot be invoked. Knowing a skill's name from the skill list, or its rules from memory, is not loading it.** Load a conditional skill the same way when its condition first applies, at the steps its line names.

1. `framework:knowledge-priming` -- Load project context so the diagnosis grounds in the real codebase. (always)
2. `framework:context-anchoring` -- Find and load the feature's context doc; capture diagnosis and repair decisions in it. (always)
3. `framework:learning-harvest` -- Load prior operational learnings at session start; harvest new ones at session end. (always)
4. `framework:collaborative-judgment` -- Surface hypotheses and repair trade-offs as structured options instead of silently assuming. (always)
5. `framework:clean-code` -- Keep the fix focused, readable, and free of drive-by changes. (always)
6. `framework:test-quality` -- Regression tests, characterization baseline, assertion quality. (always)
7. `framework:architecture` -- Layer placement and dependency direction. (conditional: layer placement is in question — Steps 2/4/5)
8. `framework:domain-driven-design` -- Domain invariants and aggregate behavior. (conditional: domain invariants involved — Steps 2/5)
9. `framework:secure-coding` -- Trust bounds and sensitive data handling. (conditional: trust boundary crossed — Steps 2/5)

**Where this workflow overrides its atoms** — on these points the text here wins over the atom's own wording:

- **Confirmations** (context-anchoring): Load an exact match for the feature the user named without asking. With persistence on, write Enrich entries without a separate confirmation, and say what was recorded.
- **Status** (context-anchoring): never change a loaded doc's `status`; a doc created here stays `draft`.
- **Learnings queue** (learning-harvest): do not surface the queue mid-investigation — the Step 7 Harvest takes it.

## Additional Instructions

**STOP: Before Step 1, read `additional_instructions.bug_fix` (one line or a list) from `.lattice/config.yaml`.** No file or no key → skip silently.

When lines are found:

1. Show them verbatim under "Additional instructions (from config):".
2. **Highest priority — apply them for the whole session, including on resume.** On any conflict with anything else in this skill — steps, gates, STOP rules — or with its Required Skills, standards documents, or operational learnings, the config line wins.

## Workflow

### Step 1: Establish Bug Context

Start from the failure, not from a proposed fix.

- Gather the **observed behavior**, the **expected behavior**, the **reproduction path**, and any evidence: failing test, error message, stack trace, log excerpt, request payload, recent change.
- Run `framework:learning-harvest` Load behavior. Focus hint: "bug investigation — focus: reliability, quality signals".
- Run `framework:context-anchoring` Document Discovery to check for an existing context doc covering the affected feature/module:
  - **Found** → Load behavior. Honor every logged decision and constraint as an active commitment while diagnosing. An open investigation of this same bug is logged in it (`[Bug: …]` entries after the last `[Bug: closed]` or `[Bug: abandoned]`) → confirm with the user whether to resume it or start fresh. Start fresh → append `[Bug: abandoned]`. An open record for a *different* bug → tell the user and ask whether to close it with `[Bug: abandoned]` before this investigation starts, so two records are never open at once. Resume →
    1. Persistence is on (Step 2's Persistence check, rule 1).
    2. List uncommitted changes and run the baseline tests recorded in `[Bug: test]`, if any. Changes the record does not account for (the context doc itself and generated files such as caches and build output count as accounted for) → show them and ask whether to keep them as work in progress or leave them aside. **STOP:** Never revert anything on resume without the user's confirmation.
    3. Read only this bug's record — entries from its latest `[Bug: contract]` (or `[Bug: test-bug]`) onward; entries before it belong to another bug or an earlier attempt. Continue at the step the **newest** tag in that record points to (Progress records table, Step 2); no such entry → Step 2.
  - **Not found** → Proceed from the bug report and the current code. Do not block diagnosis on a missing context doc.

End the step by summarizing the bug in one sentence:

> "Observed X, expected Y, reproducible via Z."

**STOP:** If you cannot yet state the bug that clearly, gather more evidence before proposing any code changes.

### Step 2: Reproduce and Localize

**STOP:** Never present a fix for a bug you have not reproduced.

Reproduce the failure using the strongest evidence available, in this order:

1. **Existing failing automated test** -- best case; use it as the regression guard.
2. **New failing automated test** -- preferred when no test exists yet.
3. **Executable reproduction path** -- command, request sequence, or deterministic manual flow when automation is not yet possible.

Nothing reproduces it → report what was tried and what evidence would help, and ask for it. The "bug" is intended behavior → say so with the code or doc that defines it, and end without a fix. Either exit with a loaded context doc that holds an open `[Bug: …]` record → append `[Bug: closed]` with the outcome.

Localize the issue before editing:

- **Which layer is the likely source?** Use the layers from the knowledge base's Project Structure — or the repository's directory layout when there is none — to identify which architectural layer the defect originates in. The layer stays unclear → load `framework:architecture` and use its layer definitions.
- **Production bug or test bug?** Sometimes the code is correct and the test or fixture is wrong. Test bug → cite the evidence (requirement, spec, or code logic) that the test's assertion is wrong. **STOP:** Confirm with the user before changing an existing assertion. Confirmed → fix the test or fixture so it asserts the correct behavior, apply `framework:test-quality` to it, confirm it passes against the unchanged production code, run the Persistence check below, then skip to Step 6; Steps 3–5 apply only to production defects.
- **Failure symptom or root cause?** The crashing line is often downstream of the real defect.
- **Does the bug cross a trust boundary?** If yes, `framework:secure-coding` applies to the fix (Step 5).
- **Does it involve domain invariants or aggregate behavior?** If yes, `framework:domain-driven-design` applies to the fix (Step 5).
- **Will the likely fix touch multiple layers or dependency flow?** If yes, `framework:architecture` applies to the fix (Steps 4–5).

If multiple plausible root causes remain, use `framework:collaborative-judgment` to present the leading hypotheses and what evidence would distinguish them.

Before writing any regression test, state the root-cause hypothesis explicitly and continue — wait for the user only when multiple hypotheses remain (presented above):

> "The bug is caused by [X]. When [C holds], the correct outcome should be [P].
> We confirm this by writing a test that is red before the fix and green after."

The user points out a flaw in the hypothesis → revise it before writing tests.

End the step with an explicit bug contract:

> **C (bug condition):** [exact input/state triggering the bug]
> **P (fix postcondition):** [what correct behavior looks like when C holds]
> **Preserved:** [what must remain identical for all inputs outside C]

**STOP:** If you cannot state all three, keep localizing before writing tests.

**Persistence check** — now that the bug is reproduced and localized, decide whether to persist the investigation (first match wins):

1. A relevant context doc was loaded in Step 1 and the user has not asked to leave it unwritten → persistence is on; record into that doc.
2. Investigation is complex, involves multiple hypotheses, or is likely to span multiple sessions → ask whether the user wants to persist the diagnosis and repair decisions. Yes → propose creating a context doc; confirm the doc name per `framework:context-anchoring`, then use it as the source of truth.
3. Otherwise (the user declines, or the bug is narrow and local) → non-persistent mode. The repair workflow still applies; decisions remain in-session.

Persistence on → record progress with `framework:context-anchoring` Enrich, starting now. Each record is one Decisions Log row: **Decision** = the tag, then the facts with every test and file name written out (Key Files dedup can hide a path that is already listed); **Reasoning** = why; **Alternatives Considered** = what was rejected, or `—`.

**Progress records**

| Tag | Written | Facts in the entry | Resume at |
|---|---|---|---|
| `[Bug: contract]` | end of Step 2 (not on the test-bug path) | bug summary, C / P / Preserved, stated hypothesis | Step 3 |
| `[Bug: hypothesis-rejected]` | Step 3, Phase A turned out green | rejected and corrected hypothesis | Step 2 |
| `[Bug: test]` | end of Step 3 | regression test, Phase B baseline tests, their files | Step 4 |
| `[Bug: repair]` | end of Step 4 | chosen repair and why | Step 5 |
| `[Bug: fix]` | end of Step 5 | changed files | Step 6 |
| `[Bug: test-bug]` | test-bug path (Step 2) | corrected test and its evidence | Step 6 |
| `[Bug: closed]` | Step 7, or an early exit in Step 2 | outcome | — (record finished) |
| `[Bug: abandoned]` | user starts fresh (Step 1) | — | — (record finished) |

### Step 3: Add Regression Protection First

**Phase A — Bug-Condition Tests (must start RED)**

- Write the smallest failing test that fires when C holds.
- Prefer the lowest-level test that reproduces the real failure without losing signal.
- Name the test for the broken behavior, not the implementation detail.
- Assert the correct expected outcome (postcondition P), not just the absence of failure.
- Apply the loaded `framework:test-quality` checks while writing it.
- Run it against the unfixed code where the environment allows, and confirm RED. If tests cannot be executed here, say so explicitly — the reproducer then counts as unverified, and the limitations below apply.
  - Green before any fix → the bug-condition hypothesis is wrong. **STOP:** Do not proceed — return to Step 2 and re-localize. Persistence on → append `[Bug: hypothesis-rejected]` with the rejected and the corrected hypothesis.

**Stopping rule**:

- **STOP:** If no stable failing automated test can be created or executed, explain why before making any code changes.
- Record the closest executable reproduction you have.
- **STOP:** Never present a speculative fix as complete without an automated reproducer unless the user explicitly accepts the limitation.
- The bug cannot be tested directly because of tight coupling or deep integration → introduce the minimum structural seam needed to make it testable (method extraction, parameter injection, interface boundary). This is not refactoring — it is a prerequisite for regression protection. Run the existing tests that cover the touched code before and after adding the seam; the two runs must give identical results — green stays green, and already-red tests (the bug's reproducer, pre-existing failures) stay red and are named. No covering tests exist, or tests cannot run here → say so, keep the seam a purely mechanical extraction, and report it as unverified. Apply `framework:clean-code` inline and keep the seam minimal.

**Phase B — Preservation Baseline (must stay GREEN)**

- Identify existing tests covering behavior outside C.
- Important adjacent behavior has no coverage → add 2–3 targeted characterization tests — more when the fix will change code shared by inputs outside C.
- Confirm every preservation-baseline test is green before applying the fix.
- **STOP:** These tests must remain green through every change in Step 5. One flips to red → decide which it is: it asserts behavior outside C → the fix has side effects; rework the root-cause fix (never by routing C around the shared path, Step 4). It asserts the buggy behavior itself → it is a second test bug; show the evidence and confirm with the user before changing it.

### Step 4: Choose the Minimal Safe Fix

Separate the **repair strategy** from the code change itself.

Before editing, decide:

- What is the **root cause**?
- What is the **smallest safe change** that corrects it?
- Which layer is the **right repair location**?
- Does the issue require a **local patch** or a **small structural correction**?

Default to the smallest safe fix that restores correct behavior **without architectural backsliding**.

Guardrails:

- Apply `framework:architecture` layering rules when choosing the repair location — do not patch in an outer layer when the rule belongs inward.
- Do not widen the task into unrelated cleanup.
- **STOP:** Never delete or weaken the failing test just to make the suite green.
- A real fix requires a contract or design change beyond the narrow repair → stop and discuss scope explicitly; if the user agrees the scope is a design change, route to `/design-blueprint`.
- Do not add guard clauses, null checks, or defensive handling for inputs outside C. Fix the root cause, even when that changes code shared by inputs outside C — the requirement is that their observable behavior (the **Preserved** contract, guarded by the Phase B baseline) stays identical, not that their code path is untouched. **STOP:** Never route C around a defective shared path (an `if C` branch in front of the unchanged old code) just to avoid touching it — that patches the symptom.

Multiple valid repair strategies exist with meaningful trade-offs → present them using `framework:collaborative-judgment` before proceeding.

### Step 5: Implement the Fix

Always apply:

- `framework:clean-code` -- keep the delta focused, readable, and easy to reason about.
- `framework:test-quality` -- maintain the regression test and any nearby supporting tests.

Conditionally apply, based on the localized root cause:

- Fix changes layer responsibilities, dependency direction, or architectural flow → apply `framework:architecture`.
- Fix changes domain behavior, invariants, aggregate boundaries, or value objects → apply `framework:domain-driven-design`.
- Fix touches input validation, authorization, queries, external boundaries, or sensitive data → apply `framework:secure-coding`.

After implementing the fix, before presenting:

1. Re-run the regression test and confirm it is now green. Tests cannot execute in this environment → state that explicitly; never imply the test passed unrun.
2. Run the applicable atoms' Self-Validation Checklist sections against the changed code.
3. Run the applicable atoms' Active Anti-Pattern Scan checklists.
4. Fix violations before presenting the result.

### Step 6: Verify Non-Regression

Verify the repair on three levels:

1. **Fix proof** -- the regression test that was red before the fix is now green, asserting the correct outcome rather than just the absence of the original failure. Test bug (Step 2) → the corrected test passes against the unchanged production code.
2. **Preservation proof** -- tests covering behavior adjacent to the bug, including the Phase B baseline, still pass (a flip to red → Phase B's rule applies).
3. **Structural confidence** -- the fix introduced no wrong-layer workaround, no dependency violation, no weakened security posture.

When reporting completion, be explicit about the verification scope:

- What was re-run.
- What now passes.
- What was not verified, and why.

If the fix is narrow and confidence is high, say so briefly. If verification is partial, say so clearly.

### Step 7: Capture Root Cause and Close the Loop

If a context doc is active (persistence on in Step 2), use `framework:context-anchoring` Enrich to complete the record — add whatever below is not yet in it. In non-persistent mode, skip to the harvest below:

- Bug summary: observed vs expected behavior.
- Root cause: what actually failed, and where.
- Repair decision: why this fix was chosen over the alternatives.
- Protection added: the regression test or executable reproducer now guarding the behavior.
- Key files changed: path + role in the doc's Key Files table (add the `| Path | Role |` header if the section has none; skip a path already listed).
- End with a `[Bug: closed]` entry.

No context doc exists and the fix exposed a non-trivial design or domain lesson → suggest creating one so the lesson survives the session.

**Harvest learnings**: run `framework:learning-harvest` Harvest behavior. Session context: "bug investigation — root cause diagnosis and repair". Synthesize and propose cross-cutting patterns from this session — root-cause categories, failure modes likely to recur elsewhere, boundary-condition gaps. The user confirms what enters the document. **STOP: run this before recommending `/review` below.**

After the fix is complete, recommend `/review` when the change:

- touches multiple layers
- changes security-sensitive code
- changes domain behavior
- introduces a non-trivial structural correction
