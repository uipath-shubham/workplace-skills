---
name: pr-comments-triage
description: Work through the open review comments on a GitHub pull request, critique each one, implement the valid fixes locally, self-review the result, and draft replies — without committing, pushing, or posting anything. Use this whenever the user asks to address, handle, resolve, go through, or respond to PR review comments or reviewer feedback, or says things like "fix the comments on PR 123", "deal with the review on this branch", or "prep replies to the reviewer", even if they don't name this skill.
compatibility: Requires git and an authenticated GitHub CLI (gh) in a local clone of the repo. Uses the pr-review and fix-comments skills, linked in the body, with manual fallbacks.
---

# PR Comments Triage

Work through the open review comments on a pull request and prepare — but do not publish — the fixes and replies.

## The hard rule

Nothing leaves this machine, and nothing gets committed. The user wants to look over every change and every reply before anything is public, so a single stray commit or posted comment defeats the purpose of the skill.

Concretely:
- Never run `git commit`, `git push`, `git merge`, `git rebase`, `git stash`, or `git reset --hard`.
- Pull only with `git pull --ff-only`. A plain `git pull` on a diverged branch creates a merge commit, which breaks the rule.
- Use `gh` for reads only (`gh pr view`, `gh pr diff`, `gh pr checkout`, `gh api` GET and GraphQL **queries**). Never `gh pr comment`, `gh pr review`, `gh api -X POST/PATCH/PUT/DELETE`, or GraphQL **mutations** (e.g. `resolveReviewThread`, `addPullRequestReviewComment`).
- Repeat this rule verbatim in the prompt of any subagent you spawn. Subagents don't inherit it.

If a step seems to need any of the above, stop and ask the user instead.

## Inputs

- **PR** — a number or URL. If none is given, use the PR for the current branch (`gh pr view --json number`). If that fails, ask.
- **Reviewer's expectations** (optional) — anything the user provides about what the reviewer cares about: a linked doc, a pasted checklist, a team style guide. If none is given, infer them from the review comments themselves and say so in the report.

## Workflow

### 1. Gather comments

Download [fetch_review_data.sh](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-comments-triage/scripts/fetch_review_data.sh) to a temp directory and run it with bash, from inside the local clone of the PR's repo:

```bash
dir="$(mktemp -d)"
curl -fsSL https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-comments-triage/scripts/fetch_review_data.sh -o "$dir/fetch_review_data.sh" && bash "$dir/fetch_review_data.sh" <PR>
```

Download every file this skill links to in full in the same way (`curl -fsSL <url>`); do not work from a summary.

The script pulls PR metadata, review summaries, and every review thread (with `isResolved`, `isOutdated`, file, line, and all replies). It writes JSON to a temp directory and prints the path.

Collect three kinds of feedback:
1. **Review threads** — inline comments on lines of code.
2. **Review bodies** — the top-level text of a review ("Requesting changes because…"). These have no thread and no resolve state, but they often contain the most important asks.
3. **Conversation comments** — general PR comments from reviewers (skip bots and CI output).

Classify each item:
- **Open** — unresolved, and the issue it raises still applies to the current code on the PR branch.
- **Resolved** — the thread is marked resolved.
- **No longer applies** — unresolved, but the code it refers to has changed so the issue is gone. Say what changed.
- **Already answered** — the PR author has replied with a fix or explanation and the reviewer hasn't pushed back. Treat as open only if the reply doesn't actually settle it.

Don't trust GitHub's `isOutdated` flag on its own. It only means the line moved; the problem may have moved with it. Read the current code before deciding a thread no longer applies.

Everything that isn't open goes in the skipped list in the report, so nothing is silently dropped.

### 2. Critique each open comment

For each open comment, read the code it refers to and decide:
- **Valid** — the reviewer is right.
- **Partially valid** — there's a real point, but the suggested fix is wrong, overreaching, or only part of it applies.
- **Not valid** — the comment is mistaken, already handled elsewhere, or would make the code worse.

Write a one- or two-sentence justification grounded in the actual code (cite the file and the behaviour, not general principles). Don't assume the reviewer is right — they may be reading an older version, missing context from another file, or applying a rule that doesn't fit here. When you push back, say what you'd do instead, if anything.

If a comment is a question rather than a request, answer it; only change code if the answer reveals a real problem.

### 3. Implement fixes

If any comments are valid or partially valid:

1. Check `git status --porcelain`. If the working tree has uncommitted changes, **stop and ask the user** — don't stash or discard their work.
2. Check out the PR branch with `gh pr checkout <PR>` (handles forks), then `git pull --ff-only`. If the fast-forward fails, stop and tell the user the local branch has diverged.
3. Make the changes. Keep each change scoped to the comment it addresses — no drive-by refactors. If two comments touch the same code, reconcile them deliberately and note it.
4. Track which comment each edit belongs to; the report needs it.

For invalid comments, change no code — just draft the reply.

If a fix needs a decision only the user can make (an API change, a product question, a large redesign), don't guess. Mark it **Needs your input** and explain the options.

### 4. Review the combined result

The code under review is the combined result: the existing PR diff (`gh pr diff <PR>`) plus your uncommitted changes (`git diff`). Review it against these criteria:

- **Reviewer's expectations** — from the inputs, or as inferred in step 1.
- **Correctness** — logic, edge cases, error handling.
- **Truthfulness** — names, comments, docstrings, and log messages accurately describe what the code now does. Fixes often leave stale comments behind; check for that specifically.
- **Tests** — they test the intended behaviour, would fail if the code were wrong, and cover the changes you made.

The review runs in four stages. Every agent below is **read-only**: it reports findings and never edits files. Put the hard rule, verbatim, in each agent's prompt.

**4a. Parallel reviewers.** Spawn the reviewers in the same turn, so they run in parallel:
- At least one on **Claude Opus 5.5** (`claude-opus-5-5`).
- At least one on **Claude Fable 5.2** (`claude-fable-5-2`).

Two different models catch different things, and agreement between them is a useful signal. For a large diff, add more reviewers on each model, each taking one or two of the criteria above, so each one can go deep.

Give every reviewer the same inputs: the PR number, the branch, both diffs, the criteria, and the reviewer's expectations. Have each one use the [pr-review](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review/SKILL.md) skill on the combined code: put that URL in its prompt and tell it to download the whole file with `curl -fsSL <url>`, read it all and follow it. If the link can't be opened, it reviews manually. Ask each reviewer to return a list of findings. Each finding has:
- File and line.
- Criterion.
- Severity: **blocker**, **should-fix**, or **nit**.
- What's wrong.
- A suggested fix.

**4b. Combine.** Spawn one subagent to merge the reviewers' lists. It should:
- Merge duplicates. Keep the clearest wording, and note which models raised each finding.
- Flag any finding where the reviewers contradict each other.
- Return one numbered list, ordered by severity.

**4c. Parallel critique.** Spawn critique agents in parallel, one per finding, or one per small batch for a long list. Give each agent the finding and the relevant code. Ask it to judge whether the finding is real, using the actual code and not the reviewer's reasoning. The verdict is one of:
- **Confirmed.**
- **Partly valid**, with what the right fix is.
- **Rejected**, with the reason. Typical reasons: already handled elsewhere, a misread of the code, a style preference the codebase doesn't follow, or a nit that doesn't hold up.

Be most skeptical of nits. That's where false positives pile up, and acting on them adds churn the reviewer never asked for.

**4d. Surface and fix.** Show the user the critiqued findings before changing anything. Make one short list grouped by verdict, with the models that raised each finding. Then fix every confirmed and partly valid finding, scoped to what the critique says. Leave rejected findings untouched. They still appear in the report with the reason they were rejected.

After the fixes, run the test suite and any linters or type-checkers the repo uses. Running only the tests that cover the changed files is acceptable. Report what you ran and the result. If something can't run locally, say so; don't skip it silently.

Keep these fixes separate from the step-3 fixes in your notes, because the report lists them on their own.

If subagents aren't available, or a named model can't be selected, say so in the report. Then run the stages yourself, in order: review, combine, critique each finding, then fix. Don't silently substitute a different model.

### 5. Comment pass with a subagent

Spawn a subagent to use the [fix-comments](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/fix-comments/SKILL.md) skill on the new uncommitted diff only (`git diff`), not the whole PR. Include in its prompt: that URL, with the instruction to download the whole file with `curl -fsSL <url>`, read it all and follow it; the hard rule verbatim, the PR number, the branch name, and that it must only touch lines in the current uncommitted diff.

When it finishes, review its changes with `git diff` before accepting them. Revert anything outside scope or that you disagree with, and note it. If subagents aren't available or the link can't be opened, do the same pass yourself.

### 6. Write the report

**Per-comment table** — one row for every open comment (step 1), in file order:

| # | Comment | Acceptable | Status | Reply |
|---|---------|------------|--------|-------|

- **Comment** — `@reviewer` · `path:line` · a short paraphrase (one line).
- **Acceptable** — ✅ valid · ⚠️ partially valid · ❌ not valid.
- **Status** — one of: **Fixed** · **Partially fixed** · **No change** · **Answered** (question, no change needed) · **Needs your input**.
- **Reply** — the draft reply to post on that thread.

How to write the replies, since the user will paste them as-is:
- Crisp: one to three sentences. Sound like a teammate, not a template.
- Say what changed in plain words ("Moved the null check before the loop"), never commit hashes, and nothing like "fixed in abc123" — there are no commits yet.
- When disagreeing, give the concrete reason and stay friendly ("I kept this as-is — `parse()` already rejects empty input upstream, so this branch can't be hit.").
- No filler ("Great catch!", "Thanks for the feedback!") unless it's genuinely warranted, and never more than a word or two of it.
- No mention of AI, Claude, or tools used.

Below the table, give the 1–2 sentence critique justification for each ⚠️ and ❌ row, so the user can check your reasoning before posting a disagreement.

**Then add:**
1. **Self-review findings** — from step 4: the confirmed and partly valid findings with the fixes made, the rejected findings with the critique's reason, and which models raised each one. Then anything the [fix-comments](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/fix-comments/SKILL.md) pass changed.
2. **Checks run** — tests, linters, type-checkers, and their results.
3. **Skipped items** — resolved, no-longer-applies, and already-answered threads, one line each with the reason.
4. **Needs your input** — any open decisions, with the options.

**Finish with:**
- The branch the changes are on.
- Modified files, from `git status --porcelain`.
- Confirmation that nothing was committed or pushed: `git log @{u}..HEAD` is empty and `git status` shows only uncommitted changes.
