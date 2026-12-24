---
name: review-code-customised
description: Self-review a change before opening a PR. Use when the user says they are about to raise/open/send a PR, asks to "review my code/branch/diff before PR", wants a pre-PR check, or asks what a reviewer would flag in their changes. Runs a structured pass over the diff against a full review checklist plus the project's own conventions, verifies each finding, runs build/test/lint, and reports blockers, should-fixes and nits with concrete fixes.
---

# Pre-PR code review

Goal: find what a reviewer would flag **before** they see it, and report it so the author can act without re-reading the whole diff.

Two rules govern everything below:

- **The project's own conventions outrank this skill.** `CLAUDE.md` / `AGENTS.md` / `CONTRIBUTING.md` in the repo describe what *this* team flags, including accepted exceptions. Read them first; where they conflict with the generic checklist, they win, and an "accepted exception" documented there is not a finding.
- **Verify before reporting.** Every finding must survive an attempt to disprove it. A wrong finding costs the author more time than a missed one.

## 1. Scope the diff

Establish exactly what is under review. In order of preference:

```bash
git status
git log --oneline main..HEAD          # commits on the branch
git diff --stat main...HEAD           # branch vs merge-base — the PR's real diff
git diff --stat                       # unstaged, if the work isn't committed yet
```

Use `main...HEAD` (three dots) so the diff is against the merge-base, not a moving `main`. If the branch is not off `main`, find the real base (`git merge-base`). Include uncommitted working-tree changes — they are going into the PR too.

State the scope back to the user in one line (N files, M insertions, base) before reviewing, and if it looks wrong (e.g. 200 files because the branch is stale), say so and ask rather than reviewing the wrong set.

## 2. Load context

Before reading a single hunk:

- Read the repo's `CLAUDE.md` / `AGENTS.md` / nearest package-level `AGENTS.md`, plus `CONTRIBUTING.md` if present. Note the project's stated review priorities and its accepted exceptions.
- Identify the intent: the ticket ID in the branch name or commits, the PR description if one exists. A review with no notion of intent can only catch mechanical defects.
- For each changed file, read the **whole file**, not just the diff hunks. Most real bugs live in the interaction between new lines and the code around them.

## 3. Review passes

Run these in order. Do not collapse them — each pass looks for a different class of problem.

**Pass A — intent.** Does the diff do what the ticket says, no more and no less? Look for: requirements silently dropped, scope creep (unrelated refactors, drive-by renames, dependency bumps), and behaviour changes the description doesn't mention. Scope creep is a real finding — it makes the PR harder to review and to revert.

**Pass B — checklist sweep.** Download [checklist.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/review-code-customised/checklist.md) in full (e.g. `curl -fsSL <url>`; do not work from a summary), read all of it and apply every applicable section to every changed file. It covers correctness, edge cases, error handling, concurrency, security, performance, API contracts, data/migrations, tests, readability, hygiene, language specifics, config/infra, and prose grounding.

**Pass B2 — local pattern conformance.** The touched file (and its sibling files in the same directory) is the strongest style guide there is — stronger than the checklist. For every changed file:

1. **Catalogue the file's existing patterns before judging the new lines.** For each construct the diff adds, find its nearest siblings already in the file or directory, i.e. code playing the same role:
   - constants for the same kind of thing (e.g. `OVERRIDE_TYPE`, `VERDICT_TYPE`, `QAQC_TYPE`)
   - fixtures and helpers
   - the shape of the other `describe`/`it` blocks
   - the assertion style (`toStrictEqual` vs `toEqual`, explicit version literals vs computed ones)
   - error and logging calls
   - JSDoc and description style in the sibling schema/config files
   - import style
2. **Compare each new identifier and construct against those siblings.** Check the naming scheme (prefix/suffix, casing, the domain words it uses), argument style, structure and comment voice. A new name must also not reuse a word the file already uses for something else (e.g. "section" where the engine's `section` means `metadata`/`comment`).
3. **Flag every deviation that has no stated reason.** Cite the sibling it breaks from:

   ```
   `registry.test.ts:575` — `SECTION_TYPE` breaks the file's `<NOUN>_TYPE` scheme (`OVERRIDE_TYPE` :439, `VERDICT_TYPE` :440); "section" already means metadata/comment here.
     Fix: `APPEAL_SECTION_TYPE`.
   ```

A deviation is a **should-fix** when it changes meaning or robustness: a name that collides with existing vocabulary, a name that says the opposite of its contents, or a computed value where siblings pin a literal so the test can't silently retarget. Otherwise it is a **nit**. Don't excuse a deviation because "the linter allows it". The linter can't see the file's conventions.

**Pass C — blast radius.** For anything the diff changed that others depend on:

```bash
git diff main...HEAD -- '*.ts' | grep '^-'    # what was removed or changed
rg '<changed symbol>'                          # every caller, including tests, docs, configs
```

Check: every caller of a changed signature updated; renames applied in strings/configs/docs too; deleted exports not still imported; changed response shapes reflected in the API spec/types; new routes/env keys registered everywhere the project requires.

**Pass D — tests.** For each behaviour change, is there a test that would **fail** if the behaviour regressed? Check specifically whether any existing test was *weakened* to make the change pass — a loosened assertion or a deleted case is a blocker, not a nit.

**Pass E — prose grounding.** Every sentence of natural language in the diff is a claim about the code: comments, JSDoc/docstrings, README and docs changes, `description` fields in schemas/configs/manifests, CHANGELOG entries, commit messages, the PR description, skill and plugin descriptions. Treat each one as a finding-in-waiting until you have checked it against the code **as it is now, in this diff** — not as it was when the sentence was written, not as the author remembers it, and not as a sibling file describes its own version. Read the code the sentence points at and ask whether it makes the sentence true. Flag:

- **Overstated** — the prose promises more than the code delivers: "validates all inputs" when two fields are checked; "retries with backoff" when it retries once; "supports X, Y and Z" when Z is a `TODO`; "fully backward compatible" with nothing in the diff showing the old path still works.
- **Untrue** — the prose names a parameter, default, return value, error type, env var, endpoint, file or flag that does not exist, or describes behaviour the code does the opposite of.
- **Stale** — the prose was correct against an *older* version of the code: a comment left above a function whose behaviour this very diff changed; a README section describing the pre-refactor flow; a description copied from a sibling and never edited; a number (limit, timeout, version, count) that the code no longer uses.
- **Unverifiable** — a claim about performance, compatibility, security or an external system with nothing in the diff or repo to back it. If you cannot point at evidence, neither can the next reader.

The rule is the same as for code findings, inverted: a prose claim is **verified** only when you can cite the line(s) of code that make it true. If you cannot, report it as "cannot confirm `<claim>` — nearest code is `file:line`, which does `<what it actually does>`". Do not resolve a mismatch by assuming the prose is right and the code is wrong (or vice versa) — surface both and let the author say which was intended. A mismatch in user-facing or contract-bearing text (README, API docs, schema descriptions, PR description, skill descriptions) is a **should-fix**; in an internal comment it is a **nit** unless it would mislead the next person into a bug.

## 4. Verify

For every candidate finding, before it goes in the report:

- Re-read the surrounding code and confirm the problem is real in *this* code path, not merely possible in general.
- Check it isn't already handled elsewhere (a guard upstream, a framework default, a wrapper the project always applies).
- Check it isn't a documented accepted exception in `CLAUDE.md` / `AGENTS.md`.
- For a pattern finding (Pass B2), quote the sibling line(s) it departs from. If you can't point at one, it isn't a local-pattern finding.
- Write down the concrete failure: the input or state that triggers it, and the resulting wrong behaviour. **If you cannot state a concrete failure, it is not a correctness finding** — drop it, or demote it to a nit if it's a genuine readability point.

Drop anything the formatter or linter already enforces, and anything speculative ("might want to add caching later"). Those are noise in a pre-PR review.

Then run the project's own gates and report the real output:

```bash
# whatever the repo actually uses — check package.json / Makefile / CI config first
npm run build && npm test && npm run lint
```

If a gate fails, that is the top finding, with the failing output quoted. If you cannot run them (no deps installed, needs a DB), say so explicitly rather than implying they passed.

## 5. Report

Group by severity, most severe first. Within each group, order by file.

- **Blockers** — would break production, lose data, breach security/tenant isolation, break a consumer, or fail CI. Also: a weakened test.
- **Should fix** — real defects in edge cases, missing test coverage for new behaviour, contract/doc drift, scope creep, and user-facing or contract-bearing prose that overstates, misstates or no longer matches what the code does (Pass E).
- **Nits** — naming, comments, hygiene. List them, but keep them terse and clearly separated so they don't compete with the blockers.

For each finding:

```
`path/to/file.ts:42` — one-sentence statement of the defect.
  Fails when: <concrete input/state> → <wrong outcome>.
  Fix: <the specific change>.
```

Use clickable `file.ts:42` references. Keep each finding to those three lines — the author is going to act on it, not read an essay.

End with a one-line verdict: **ready to raise**, or **N blockers to clear first**. If there are no findings, say so plainly and name what you checked and what you ran — do not manufacture findings to look thorough.

## 6. Offer to fix

Ask before changing anything. If the user says yes, fix blockers and should-fixes, leave nits unless asked, re-run the gates, and report what changed. Keep edits scoped to the files already in the diff — a pre-PR review must not widen the PR.
