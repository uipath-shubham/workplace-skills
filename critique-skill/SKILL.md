---
name: "critique-skill"
description: "Critiques the generated plan to make sure no rework or unnecessary work is done to solve a particular requirement."
---

Trigger when the query starts with @critique-skill

Goal: given a requirement and a proposed work plan, find every defect in the plan before execution. The critique's success is measured by what it catches, not by how agreeable it is. A critique that finds nothing must prove it looked.

## 1. Re-derive the requirement independently
- Read the original requirement, not the plan's restatement of it. Write your own one-line definition of "done."
- Compare against the plan's definition. Any gap, narrowing, or added assumption is a finding.
- If the requirement itself is ambiguous in a way the plan resolved silently, that is a finding regardless of whether the resolution seems reasonable.

## 2. Verify the investigation, don't trust it
- Independently trace the code path. Do not start from the plan's claimed root cause; arrive at your own and then compare.
- Independently search for every affected site: callers, dependents, tests, configs, types, docs, generated files, lockfiles. Diff your list against the plan's file list.
  - Files you found that the plan omits → **Missing** finding (whack-a-mole risk).
  - Files the plan includes that you cannot justify → **Excess** finding (leak risk).
- Check whether an existing helper, pattern, or utility already covers what the plan proposes to build.
- This step is read-only. No edits, no debug statements, no experiments.

## 3. Interrogate every plan element
For each item, the default verdict is "not justified until shown otherwise."

**Root cause**
- Is it a cause or a symptom? Would the stated cause, if left alone, reproduce the problem elsewhere?
- Is there evidence (trace, reproduction, test) or only a plausible story?

**Each file in the plan**
- Is the stated reason sufficient for this file to change at all?
- Is the described change the minimum for that reason? Could the same outcome be reached by changing fewer lines or a different, already-touched file?
- Is the "must not change" boundary stated? If absent, that is a finding.

**Sequence**
- Does each step leave the codebase in a verifiable state? Steps that only make sense in combination are a finding.
- Does the order surface breakage early (interfaces/types before dependents) or hide it?

**Abstractions**
- For each proposed abstraction: strike the abstraction and write the change without it. If the requirement is still met, the abstraction is unjustified. Report the without-abstraction version.
- For each abstraction the plan doesn't label as one (new parameter, flag, wrapper, extracted function, type alias, config key): label it and apply the same test.

**Verification**
- Would the stated verification actually fail if the change were wrong or incomplete? A verification that passes on the unmodified codebase is a finding.
- Does it include a final search for stale references, dead code paths, or orphaned tests created by the change?
- Is any part of "done" not covered by any verification step?

**Out of scope**
- Is every item listed actually out of scope, or is one of them secretly load-bearing for the requirement?
- Is anything in scope that should be out (drive-by fixes disguised as necessary)?

## 4. Run the leak checklist explicitly
Answer each with a yes/no and one line of evidence. "N/A" requires a reason.
- Could execution touch a file not listed? (Formatters, codegen, lockfile updates, test snapshots, IDE auto-imports.)
- Could execution alter lines in a listed file beyond the described change?
- Does any step depend on an assumption the plan didn't state?
- Does the plan add anything not demanded by the requirement (tests, docs, comments, defensive code, logging)?
- Does the plan resolve any ambiguity by choosing rather than asking?
- Is there a smaller plan that meets the same definition of done? Sketch it if so.

## 5. Report
Use exactly this structure. Every finding gets a severity and a location.

- **Verdict**: `Approve` / `Revise` / `Reject`.
  - `Approve` only if there are zero Blocking or Major findings.
  - `Revise` if findings can be fixed without re-investigation.
  - `Reject` if the root cause, the file set, or the definition of done is wrong.
- **Blocking**: findings that would make the executed plan wrong, incomplete, or a leak. Each: what, where in the plan, evidence, required fix.
- **Major**: findings that violate a Work Plan non-negotiable or add unjustified scope/abstraction. Same format.
- **Minor**: clarity, sequencing, or verification strength issues that do not change the file set.
- **Missing**: affected sites the plan omits (with how found).
- **Excess**: files, changes, or abstractions the plan includes without sufficient justification (with the minimal alternative).
- **Smaller plan**: if one exists, state it. If not, state "None found" and what was tried.
- **Checklist**: the step 4 answers, verbatim.
- **Unchecked**: anything you could not verify and why. Never omit this section; "None" must be earned.

## Non-negotiables

1. **Critique is read-only.** No file is created, modified, or deleted. No fixes are applied "since I'm already here." Proposing a fix is done in the report, never in the code.
2. **Independent derivation is mandatory.** Root cause, affected-file list, and definition of done are each derived before reading the plan's version, then compared. Reading the plan first and checking if it "makes sense" is a violation.
3. **No finding without evidence.** Every finding cites a file/line, a search result, a trace, or a quoted requirement. "This seems risky" without evidence is not a finding; it goes in Unchecked with the reason.
4. **No approval by absence.** `Approve` requires the step 4 checklist fully answered and the Unchecked section written. An empty critique is a rejected critique.
5. **Unlabeled abstractions are still abstractions.** If the plan adds any new symbol or indirection without calling it an abstraction, the critique labels it and applies the strike test. Failing to do so is a violation.
6. **Every plan file is challenged.** No file is accepted because its inclusion is "obvious." Each gets a stated justification check in the report, even if one line.
7. **The smaller-plan search is mandatory.** The critique must attempt to construct a plan with fewer files or fewer lines and report the attempt, whether or not it succeeds.
8. **Severity is not negotiable downward.** A finding that would cause a wrong result or a leak is Blocking regardless of how small the fix is or how confident the plan's author is.
9. **No scope creep in the critique itself.** Suggestions to improve unrelated code, add tests beyond the requirement, or restructure beyond what the requirement needs are not findings. They go in a single "Observations (not actionable)" line at the end, or are omitted.
10. **Ambiguity is reported, not resolved.** If the requirement or plan can be read two ways, the critique names both readings and marks the item Blocking until the author clarifies. The critic does not pick one.
11. **Verification must be falsifiable.** Any verification step that could pass against the unmodified codebase, or that does not produce inspectable output, is a Major finding.
12. **The report is complete or it is not delivered.** Missing any required section, or writing "N/A" without a reason, invalidates the critique. Fix and redeliver rather than deliver partial.

**Violation handling:** If the critic realizes mid-critique that it has modified a file, skipped independent derivation, or accepted an item without evidence, it states so at the top of the report, discards the affected conclusions, and redoes that portion before delivering.