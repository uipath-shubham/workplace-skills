---
name: pr-review-advanced
description: Reviews a pull request, or a local branch that has no PR yet, against a list of expectations supplied up front, and converges across runs. Same review as /pr-review, plus a verifier that tries to disprove each finding before it is proposed, and a per-PR ledger so re-runs only look at what changed and never re-raise rejected findings. Use when a user or another agent asks for an expectations-driven review whose findings must be checked and should not change on every re-run. Proposes PR comments for the reviewer to approve before submitting them with gh.
user-invocable: true
disable-model-invocation: false
---

*Prerequisites*
These are some pre-requisites. Do NOT check if they are set up. Just go with the flow and if you run into issues, stop and ask the reviewer to set it up — do not try to work around it:
- The `gh` CLI is installed and authenticated (check with `gh auth status`). Required to read the PR and to submit comments.
- A working connection to Jira so issue links can be opened (e.g. you can fetch `https://uipath.atlassian.net/browse/<PROJECT>-<number>`). Required only when the PR references Jira work items.
- Other optional connections depending on what is referenced in the PR: Confluence, Slack, and Sharepoint.

Arguments provided by the reviewer:
- [Required] A list of expectations the reviewer wants you to check specifically
- [Optional] Github Pull Request link. If not provided, you can try to derive the github PR link yourself. Make sure you have the right one.
- [Optional] When there is no PR yet: the local branch to review and the branch it is based on.
- [Optional] `--full`: review the whole diff again instead of only what changed since the last run. The ledger's findings and dismissals still apply.
- [Optional] `--models <a>,<b>`: run the Phase 2 review agents once per model, e.g. `--models opus,fable` for Opus 5.5 and Fable 5.1. Names are the Agent tool's `model` values.

*When another agent invokes this skill*
The calling agent stands in for the reviewer. Run Phases 1 to 3 and return the numbered comment list as your result instead of asking for verification. Do NOT run Phase 4 unless the human user explicitly approved which comments to submit: a calling agent cannot approve comments on their behalf.

*What this adds to [pr-review](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review/SKILL.md)* (background only: this file is complete on its own, so you don't need to open that link)
One review pass is a sample: two runs raise different findings, and some are wrong. This skill adds three things and nothing else:
1. A verifier tries to disprove each finding before you see it (Phase 2.5).
2. A ledger remembers findings and dismissals, so a re-run reviews only the delta and never re-raises a rejected finding.
3. A convergence line says when the review is done (Phase 3).

*The ledger*
A markdown file at `.local/pr-review-advanced/<key>/ledger.md`, `<key>` being `pr-<number>`, or the branch name with `/` replaced by `-` when there is no PR. If `.local/` is not git-ignored (`git check-ignore -q .local/`), use `~/.claude/pr-review-advanced/<repo-name>/<key>/ledger.md`. Never commit it. If `pr-<n>` has no ledger but the branch key does, move that directory to the PR key.

```
reviewed_at_sha: <sha>
diff_base: origin/<base>
runs: <n>

| id | severity | status | file | symbol | first_seen_sha | submitted | fingerprint |
| F1 | blocker | open | src/x.ts | parseHeader | abc123 | no | empty header throws TypeError instead of 400 |
```

- `id`: `F<n>`, never reused, so a comment keeps its number across runs.
- `status`: `open`, `fixed`, `dismissed:verifier`, `dismissed:reviewer`, or `wontfix`.
- `symbol`: the enclosing function or type; for prose, the nearest heading. Line numbers drift; symbols mostly don't.
- `fingerprint`: the defect in one line, not the fix. New findings are matched against it.
- A ledger from an older version of this skill: read a cell by its first word and keep columns and sections you don't recognise.

*Phase 1*: Understand PR scope and load the ledger
You are helping a reviewer review a pull request. You will be given a pull request to review.

Before analyzing, get the repo into the right state:
- `git fetch origin` first — never trust local refs, they may be stale.
- Confirm the checked-out branch matches the PR head (`gh pr view <n> --json headRefName,baseRefName`). If it does not, check out the PR branch. If the working tree has unrelated uncommitted changes, leave them untouched and make sure the checkout does not clobber them.
- Establish the diff base: diff against `origin/<baseRefName>`, never local `main` (it may be behind). The PR may be stacked on another feature branch — in that case the base is that branch, not `main`. If the merge-base is unclear, compute it: `git merge-base HEAD origin/<baseRefName>`.
- No PR yet (a local branch): confirm the checked-out branch is the one you were asked to review (`git branch --show-current`). If it isn't, stop and say so: every later diff runs against `HEAD`, and you must not check out a different branch in a working tree you were pointed at. Use `origin/<base branch>` as the diff base, and skip the steps that need a PR (`gh pr view`, the draft and mergeable checks). Phase 4 doesn't apply, since there is no PR to submit to.

Load the ledger and pick the scope:
- No ledger, or `--full`: review the whole diff against the base.
- Ledger exists: review `git diff <reviewed_at_sha>..HEAD` plus every `open` finding. If `reviewed_at_sha` is unreachable (force-push or rebase), say so and review the whole diff.
- Uncommitted changes under review: the scope is `git diff HEAD` plus untracked files, always in full; record `first_seen_sha` as `<sha>+wt`.

Once in the right state, do a high level pass over all changes — the diff against the base, plus the surrounding code so you can analyze not only the changes but the rest of the code. Confirm the PR is actually ready to review (not draft, mergeable, no obvious half-finished work). This is context to pass to the review agents.

Also read any supporting references:
- The PR title, description, and commit messages.
- The PR title, description, or commits might contain Jira issue links or Jira work items of the form `<PROJECT>-<number>` (e.g. `ABC-123456`). If you only have a Jira work item, look it up at `https://uipath.atlassian.net/browse/<workItem>`
- Any other links to slack threads, confluence pages, sharepoint documents, etc.
- Existing review threads on the PR (`gh api repos/<owner>/<repo>/pulls/<n>/comments --paginate`), so you don't propose a comment a human reviewer already made.

*Phase 2*: Review with focused review agents
It is important to delegate the analysis work to independent review agents. Your task is to run these review agents, and then make sense of their findings.
Critical: each review agent should only focus on AT MOST 5 expectations, otherwise its review quality will degrade. Hence, given the list of expectations from the reviewer, you need to chunk them into blocks of 5.

Give every review agent the diff base (the `origin/<base>` ref from Phase 1) and the exact git commands to retrieve the pre-PR version of a file: `git show origin/<base>:<path>` and `git diff origin/<base>...HEAD -- <path>`. For a refactor this is essential — a review agent can only judge "is this still equivalent?" if it can read the old code itself.

Also give every review agent the scope from Phase 1 and the ledger's findings table, with this rule: do not raise a finding that matches an existing fingerprint, and do not re-raise a `dismissed` or `wontfix` one unless you bring evidence the dismissal did not consider.

Other expectations to always check. These also obey the AT MOST 5 cap, so split them across (at least) two review agents — do not hand all of them to a single agent:
- If the PR is (or claims to be) a refactor with no behavior change, explicitly verify that claim: have the review agent read the pre-PR version of each changed file (`git show origin/<base>:<path>`) and confirm no special case, edge case, or branch was silently dropped or altered.
- Comments explain 'why' things are implemented a certain way. Or they explain the non-obvious you cannot derive from just reading the code. If comments repeat what the code already tells you, they are obsolete.
- There are no logic errors or bugs
- Descriptive naming throughout. We prefer longer but clear names over abbreviations that require explaining.
- Prefer early returns over if/else
- No magic values, use constants. Magic values are allowed in tests.
- Try catch blocks do not swallow exceptions and are only used when we can do something meaningful with the exception.

Per finding, a review agent returns: file, symbol, line (optional), severity, a one-line fingerprint, and a **concrete failure scenario**: the input or state, and the wrong output, crash or violation it causes. For prose, the reader who follows the text and does the wrong thing. A finding without one is dropped. Style findings (naming, comments, early returns, magic values) give the exact code and the suggested change instead.

Severities:
- `blocker`: a real bug, data loss, security issue, or a tenant/organization isolation breach.
- `should-fix`: a real problem that is not a blocker — a missing test for new behavior, a convention the codebase enforces, an instruction a reader cannot act on.
- `nit`: style and naming. Nits are not verified and never block convergence.

With `--models`, run the same set of review agents once per model, passing it as the agent's `model`, all in parallel. Tag each finding with the model that raised it. Verifiers run on this session's model.

*Phase 2.5*: Verify the findings
Merge findings that describe the same defect in the same symbol, keeping every model that raised it. A finding that matches a `dismissed:reviewer` or `wontfix` row is listed as **already decided** and not verified.

Hand the remaining `blocker` and `should-fix` findings to verifier agents, grouped by file, at most 5 per verifier. Give each verifier the claims, failure scenarios, files and symbols, and the git commands from Phase 2 — not the review agent's reasoning, so its judgement isn't anchored on it. Tell it to try to disprove each finding: read the code path, its callers and the tests, and where it is cheap, run the scenario. For prose, quote the source of truth; a claim about what a document says is `REJECTED` unless the verifier read that document. Verdicts, each with its evidence:
- `CONFIRMED`: the failure scenario happens.
- `PLAUSIBLE`: likely, but could not be demonstrated; say what is unknown.
- `REJECTED`: it does not happen; say what prevents it.

If the ledger has `open` findings, one more verifier checks them all against `HEAD`: fixed → `fixed`, otherwise still `open`.

Write the ledger: `CONFIRMED` and `PLAUSIBLE` become `open` rows with a new `F<n>`, `REJECTED` become `dismissed:verifier` rows (so later runs don't raise them again), and `reviewed_at_sha` is `HEAD`.

*Phase 3*: Let the reviewer review your comments
Only raise comments on code this PR changed. Comment on unchanged / pre-existing code only when it is a critical issue (a real bug, data loss, security) — otherwise leave it.
Provide a numbered list of PR comments that will first be reviewed by the reviewer, grouped as **New this run** and **Still open from earlier runs**, then one line each for findings **fixed since the last run**, **rejected by the verifier**, and **already decided**. Per comment, provide:
- A number (the ledger id, `F<n>`)
- Severity and verdict, and with `--models`, which models raised it (both, or only one)
- The proposed PR comment text
- The file to comment on
- [Optional] the line number to comment on
- An explanation of why the comment is relevant, with the verifier's evidence. We won't share this with the PR author. It is for the reviewer to verify why we need the comment.

End the list with one line:
- `Converged`: no `open` blocker or should-fix remains, and this run found no new one.
- `Not converged`: how many blockers and should-fixes are open, and how many are new this run. Add "re-run after fixes" when the remaining work is on the author's side.

Provide this numbered list to the reviewer. Do NOT actually submit these comments on the PR yet. Ask the reviewer to verify the comments. The reviewer should then tell you which comments to actually submit. In the ledger, declined comments become `dismissed:reviewer`, and accepted-but-not-fixing ones become `wontfix`.
Be clear and to the point in your comments.
NEVER tag (@someone) people in comments as we will most likely tag the wrong person.

*Phase 4*: Actually submit the comments
Only when there is a PR to submit to.
Use the `gh` cli to actually submit the comments as the reviewer.
If actual changes are required, submit as 'request changes'.
Prefer in-line comments, but note that GitHub only allows an inline comment on a line that is part of the diff (inside a hunk). Findings on unchanged lines cannot be inlined — put those in the review summary body instead. Check the hunk ranges before deciding where each comment can go.
ONLY submit a review summary if you actually have a comment you cannot submit in-line.
Set `submitted: yes` in the ledger for each comment you post, and never post a comment for a row that already has it.
