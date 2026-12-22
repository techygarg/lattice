# Changelog

For Lattice users and maintainers: what changed in each release, whether it breaks anything, and what you may notice after upgrading. Earlier releases are described on the [GitHub releases page](https://github.com/techygarg/lattice/releases).

## 2.5.0

### Breaking changes

**None.** No config migration is needed. Existing `.lattice/config.yaml` files, standards documents, requirement specs, context docs and `additional_instructions` lines keep working as they are.

The two changes below alter what the workflows *do* — they load more of your standards and hold the code to contracts you fixed — but they remove no option, rename nothing and invalidate no file. The [upgrade notes](#what-you-may-notice-after-upgrading) list what you may see differently.

### Highlights

- **Workflows now load the atoms they are built from.** An agent loads only the skill you invoke — not the atoms that skill lists under Required Skills. In recorded runs, `/code-forge` loaded none of its 7 required atoms and `/bug-fix` none of its 6, so your clean-code, architecture and test-quality standards were not applied in those workflows; `/review` and `/requirement-forge` loaded theirs only some of the time. Every molecule now opens with the same loading rule: load each atom marked *always* before Step 1 — invoke it as a skill, or read `../<skill-name>/SKILL.md` on hosts that cannot invoke skills — and each conditional atom when its condition first applies. In the release eval for this version, every stage loaded every atom it marks *always*, in every run (requirement-forge 4/4, design-blueprint 14/14, code-forge 14/14, review 8/8, bug-fix 12/12, over two runs each).
  - All nine molecules use one wording: `code-forge`, `bug-fix`, `review`, `requirement-forge`, `design-blueprint`, `refactor-safely`, `architecture-compass`, `lattice-init`, `refiners-update`.
  - `code-forge` loads `test-quality` up front (it always writes tests); it was previously loaded only "before the first test", and was sometimes skipped.
  - Workflow steps that loaded an atom a second time (`/review` Step 2, `/requirement-forge` Step 1a) now apply the already-loaded atom.
  - `/bug-fix` finds the defect's layer from your knowledge base's project structure, and loads `architecture` when that leaves the layer unclear.
- **Contracts you fix stay fixed, from spec to code.** An interface, signature, schema, payload or set of error codes you give as fixed is now a *pinned contract*.
  - `/requirement-forge` names it in the feature frame you confirm, asks when it is unclear whether a contract is fixed or only an example, and copies it verbatim into one `### Pinned contracts` block under Technical Constraints. Previously the spec template told it to leave out method shapes, so a given signature could be dropped or paraphrased before design.
  - `/design-blueprint` keeps every pinned contract unchanged at Level 4. A change is a deviation it presents for your explicit approval, and the requirement doc's pinned block is never edited in place — the change is recorded as a `Design override` line.
  - `/code-forge` checks the code against each pinned contract before reporting the feature done. A change you approved — a `[Level 4]` decision in the context doc or a `Design override` line — is accepted.
  - In the eval feature with a pinned contract, the generated code passed the contract's 25-test oracle in all 7 runs since this change, against 2 of 7 before it.
- **Docs and contributor guidance** describe the loading rule (`PROJECT.md`, `CONTRIBUTING.md`, the dev skills) and pinned contracts (`docs/how-it-works.md`, `docs/practical-guide.md`).

### What you may notice after upgrading

- **A few skill loads at the start of each workflow.** That is the molecule loading your standards. It adds input tokens to every session — roughly 10k for a stage that loads six or seven atoms; most of it is cached after the first call. In the release eval on Sonnet, a feature through all four stages cost $1.80–$2.38 per run, against about $1.70 on 2.4.0, and a bug fix $0.28–$0.37, against about $0.24. With two runs each, part of that gap is run-to-run noise. To skip an atom in one workflow, add an `additional_instructions` line for that molecule — config lines outrank the loading rule.
- **Your team's standards now apply in `/code-forge`, `/bug-fix` and `/refactor-safely`.** Thresholds, overlays and Validation Checklists from your clean-code, architecture, DDD and test-quality documents now shape generated code, so you may see stricter code or new compliance notes where these workflows previously ran on the model's own habits.
- **`/requirement-forge` may ask one more question**: whether a contract in your request or documents is fixed or only an example.
- **`/code-forge` will not report a feature done while the code differs from a pinned contract** with no approved change on record. It fixes the code or asks you to agree the change.
- **Specs written before 2.5.0** have no `### Pinned contracts` block; `/code-forge` skips the pinned-contract check for them. `/design-blueprint` still keeps a contract you name as fixed during design.
- **Custom install layouts**: on hosts without skill invocation, a molecule reads each atom from `../<skill-name>/SKILL.md`, the side-by-side layout `tools/install.sh` creates. If you copied skills into separate folders, keep them side by side.
