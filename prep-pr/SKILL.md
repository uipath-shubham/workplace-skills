---
name: prep-pr
description: Final pass before a commit or PR. Removes version numbers, dates and open-ended "to be done" statements from the change, runs unslop on its prose, then drafts a one-paragraph commit message and a PR body.
user-invocable: true
disable-model-invocation: true
---

Do not commit, push, or open a PR. This skill edits the working tree and drafts text; the user commits.

## 1. Scope

The change is everything not yet on the base branch: `git diff origin/<base>` (committed and uncommitted) plus untracked files. Read every touched file in full, not just the diff lines.

## 2. Scan, in parallel

Run these two at the same time, each as its own sub-agent:

**a. Open-ended text scan.** Flag:
- **Version numbers and dates in prose, comments, docs and test names**: "as of v2.3", "added in 1.4", "since Nov 2026", "updated 2026-11-12", "(new in this release)". Leave alone: real versions in manifests, lockfiles, dependency pins, migrations, changelogs and test fixtures, and dates the code actually uses.
- **Statements that say work is unfinished or unchecked**: TODO, FIXME, XXX, HACK, TBD, WIP, "to be done", "not yet implemented", "will be added later", "for now", "temporary", "placeholder", "needs to be verified", "to check", "pending", "should probably", and the same idea in other words. Check strings, docs and test names as well as comments.

**b. Unslop.** The sub-agent uses the [unslop](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/unslop/SKILL.md) skill: give it that URL and tell it to download the file in full (e.g. `curl -fsSL <url>`), not work from a summary, read all of it and follow it. It runs its audit-only mode on every comment, doc paragraph and other prose in the change.

Neither sub-agent edits files. Each returns its hits as file:line, the quoted text and the reason.

## 3. Correct

Fix every hit from both scans:
- The work is done, or the statement is stale: delete it, or rewrite it to say what is true now.
- A version or date that carries a real why: keep the why and drop the number ("needed because the v2 API drops X" becomes "needed because the API drops X").
- The work really is outstanding: remove it from the change and record it for **Follow-up work** in the PR body. Never delete one silently, and never do the outstanding work as part of this skill.
- An unslop hit: rewrite the text the way the [unslop](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/unslop/SKILL.md) skill says to (download and read it in full yourself first, as in step 2b).

## 4. Re-run

Run both scans from step 2 again, in parallel. Repeat until both come back empty, at most 3 passes. If anything is left, list it with its file:line and why it stayed. Then run the repo's formatter and linter.

## 5. Commit message

One paragraph saying what changed and why, in plain prose, with no bullet list. Match the subject-line style in `git log` (prefixes, tense, length).

## 6. PR body

Use this format even if the repo has its own PR template.

```
## Reason for changes
<one paragraph: the problem and why this approach>

## Files changed
| File | Change |
|------|--------|
| path/to/file | one line on what changed in it |

## Design decisions
<only if a choice was made a reviewer might question; omit the section otherwise>

## Follow-up work
<the outstanding items from step 3; omit the section if none>
```

## 7. Output

Show the commit message and PR body in chat, each in its own code block, plus a short list of what step 3 changed.
