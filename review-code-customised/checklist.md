# Review checklist

Apply every applicable section to every changed file. This is the "what to look for" list; `SKILL.md` covers *how* to run the review and report it. Items are phrased as questions to ask of the code — if the answer is "no" or "unclear", that's an observation.

Skip sections with no matching surface in the diff (no migration → skip §8), but never skip one because the change "looks small". Where project conventions (`CLAUDE.md` / `AGENTS.md`) disagree with anything here, the project wins.

## Contents
1. Correctness & logic
2. Edge cases & input handling
3. Error handling & resilience
4. Concurrency & state
5. Security
6. Performance & resource usage
7. API & contract changes
8. Data, schema & migrations
9. Tests
10. Readability & maintainability
11. Hygiene (the small stuff)
12. Language / framework specifics
13. Config, infra & build files
14. Prose grounding — descriptions, comments & docs

---

## 1. Correctness & logic
- Does the code do what the requirement says — not what the author *thinks* it says? Re-read the ticket while reading the core function.
- Boundary conditions: `<` vs `<=`, zero-based vs one-based, inclusive/exclusive ranges, off-by-one in loops and slices.
- Boolean logic: negations, De Morgan slips, short-circuit assumptions, precedence (`a && b || c`).
- Every branch of every new conditional — is each reachable, correct, and tested?
- Early returns / `continue` / `break` — do they skip cleanup, logging, metrics, or lock releases?
- Renames applied everywhere? Grep the old name across the repo, including strings, configs, and docs.
- Copy-paste errors: near-duplicate blocks where one variable wasn't updated.
- Type coercion surprises (`"1" == 1`, truthiness of `0`/`""`/empty array, `NaN` comparisons).
- Default parameter values and optional fields — does the code behave correctly when they're absent?
- Time: timezone assumptions, DST, `Date.now()` vs injected clock, month indexing, leap years, duration units (ms vs s).
- Floating-point money or comparisons with `==`.
- Sorting stability, comparator correctness, locale-sensitive string comparison.

## 2. Edge cases & input handling
- Empty collection, single element, very large collection.
- `null` / `undefined` / `None` / empty string / whitespace-only string.
- Unicode, emoji, RTL text, very long strings, strings with the delimiter in them.
- Negative numbers, zero, max int, overflow.
- Duplicate entries, unsorted input where sorted was assumed.
- Missing / malformed / extra fields in external input (API payloads, files, env vars).
- Pagination: last page, page beyond range, changing data between pages.
- Idempotency: what happens if this runs twice (retries, double-clicks, replayed webhooks)?

## 3. Error handling & resilience
- Are errors caught at the right layer, or swallowed silently (`catch {}` / `except: pass`)?
- Does the error message give enough context to debug in production (IDs, operation name) without leaking secrets or PII?
- Are resources released on the error path (files, sockets, DB connections, locks, temp files)? Look for `finally` / `with` / `defer` / `using`.
- Partial failure: if step 3 of 5 fails, what state is left behind? Is it rolled back, retried, or at least logged?
- External calls: timeouts set? Retries bounded with backoff? Circuit-breaking where appropriate?
- Are exceptions/error types specific enough for callers to act on, or is everything a generic `Error`?
- User-facing failures: does the user get a helpful message, not a stack trace or a spinner forever?
- Async: unhandled promise rejections, `await` missing on a call whose result or error matters, fire-and-forget without error logging.

## 4. Concurrency & state
- Shared mutable state accessed from multiple threads/requests/goroutines without synchronisation.
- Check-then-act races (`if !exists then create`).
- Ordering assumptions between async operations.
- Global/module-level state that leaks between tests or requests.
- Caches: invalidation on write, TTL, unbounded growth, stale reads after update.
- Transactions: isolation level appropriate? Long transactions holding locks? Work outside the transaction that should be inside (or vice versa)?

## 5. Security
- Untrusted input reaching SQL, shell, file paths, HTML, regex, deserialisation, LDAP, headers, redirects, templates. Parameterised / escaped / allow-listed?
- Authentication and authorisation on every new endpoint/action — including "internal" ones. Object-level permission checks (can *this* user access *this* record)?
- Secrets, tokens, passwords, keys in code, logs, error messages, URLs, or test fixtures.
- PII in logs or analytics events.
- Cryptography: home-rolled anything, weak algorithms, hardcoded IVs/salts, insecure random.
- Mass assignment / over-posting: binding request bodies directly to models.
- CSRF, CORS config, cookie flags (`HttpOnly`, `Secure`, `SameSite`).
- Dependency additions: is the package reputable, maintained, minimal, and pinned? Any known CVEs?
- Rate limiting / abuse on new public endpoints.
- File uploads: size limits, type validation, path traversal.
- Denial-of-service: unbounded loops driven by user input, regex backtracking, huge allocations.

## 6. Performance & resource usage
- N+1 queries (query inside a loop). Missing `JOIN`/batching/`IN (...)`.
- Missing index for a new query pattern; full table scans on large tables.
- Loading entire tables/files into memory when streaming would do.
- Nested loops over large collections (O(n²)) where a map/set would do.
- Repeated computation that could be hoisted or memoised.
- Blocking calls on hot/async paths (sync I/O in an event loop, sleeps).
- Large payloads returned when only a few fields are needed; missing pagination.
- New dependencies inflating bundle size or cold start.
- Frontend: unnecessary re-renders, missing memoisation where it actually matters, heavy work in render, layout thrash, unthrottled scroll/resize handlers, images without dimensions/lazy loading.

## 7. API & contract changes
- Public function / method / endpoint signatures changed — every caller updated? Grep to prove it.
- Backwards compatibility: can old clients still call it? Are removed fields still sent by anyone? Versioning needed?
- Response shape changes documented (OpenAPI/GraphQL schema/TS types updated together)?
- Error response format consistent with the rest of the API?
- HTTP semantics: correct verbs and status codes, idempotent methods actually idempotent.
- Naming consistent with existing conventions (`camelCase` vs `snake_case`, plural resource names, etc.).
- Events/messages: schema change compatible with existing consumers? Version field?
- Feature flags: default state correct, cleanup plan noted?

## 8. Data, schema & migrations
- Migration reversible? Down migration actually works?
- Adding a `NOT NULL` column without a default on a populated table; renaming columns without a transition period; dropping columns still read by deployed code.
- Long-running migration on a big table — lock impact, batching, run out-of-band?
- Code compatible with both old and new schema during rollout (expand → migrate → contract)?
- Data backfill: correct, idempotent, resumable, logged?
- Constraints and indexes: uniqueness assumptions enforced at the DB level, not just in code?
- Serialisation: new fields added to DTOs/entities also added to `toJSON` / `equals` / `hashCode` / `__eq__` / ORM mapping / validation schema?
- Enum changes: new value handled in every `switch`/`match` (look for missing exhaustive checks and default branches that hide the gap)?

## 9. Tests
- Is every new/changed behaviour covered by a test that would **fail** if the behaviour regressed? A test that only asserts "no exception" is not coverage.
- Happy path, each error path, and at least the edge cases from section 2.
- Tests assert on outcomes, not implementation details (over-mocking that makes the test pass regardless of correctness).
- Test names describe the scenario and expected outcome.
- No shared mutable state, ordering dependence, real network/time/randomness without control.
- Snapshot tests updated deliberately (not blindly `-u`).
- Deleted or skipped tests — justified?
- Fixtures/factories realistic? Test data leaking PII or real credentials?
- Integration/E2E needed for cross-boundary changes (DB, queue, external API)?
- If tests were modified alongside the code: was the test *weakened* to make it pass?

## 10. Readability & maintainability
- Names: do they say what the thing is / does? Booleans read as predicates (`isReady`, `hasAccess`)? No misleading names left over from a refactor?
- Function length and responsibility — doing one thing? Deep nesting that could be flattened with early returns?
- Magic numbers/strings — named constants with a comment on *why* that value?
- Duplication of logic that already exists in the codebase (search before assuming it's new).
- Comments: explain *why*, not *what*; commented-out code. (Whether a comment is *true* against the current code is §14.)
- Dead code, unused parameters, unreachable branches.
- Consistency with the project's conventions (error handling pattern, logging pattern, DI pattern, folder structure).
- **Matches the touched file's own patterns** (see SKILL.md Pass B2):
  - new names follow the scheme of their siblings in the same file/dir
  - no reuse of a term the file already uses for something else
  - names don't contradict their contents (e.g. `VOTE_WITHOUT_IDS` that still holds `denialId`)
  - same assertion and argument style as the neighbouring tests (explicit version literals; `toStrictEqual` where undefined keys matter)
  - descriptions/JSDoc state contracts in the same voice as sibling files
- Abstractions: premature generalisation, or the opposite — a third copy of something that should now be extracted.
- Public surface area: are things exported/public that should be private?

## 11. Hygiene (the small stuff — list every one)
- Leftover debug output: `console.log`, `print`, `dbg!`, `debugger`, `binding.pry`, `fmt.Println`.
- `TODO` / `FIXME` / `HACK` / `XXX` added without a ticket reference.
- Unused imports, variables, functions.
- Typos in identifiers, comments, strings, docs, commit messages — especially **user-facing** strings.
- Inconsistent formatting the linter should have caught (trailing whitespace, mixed quotes, missing final newline).
- Hardcoded URLs, paths, ports, environment names.
- Commented-out code.
- Files that shouldn't be committed: `.env`, IDE folders, build artefacts, OS files (`.DS_Store`), large binaries.
- Lockfile changes that don't match `package.json`/`pyproject`/`go.mod` changes, or dependency bumps unrelated to the ticket.
- Log levels appropriate (`error` for actual errors, not for expected flows); log messages grep-able and consistent.
- Copyright/licence headers where the repo uses them.
- Inconsistent terminology between code, UI, and the ticket (e.g. ticket says "workspace", code says "team", UI says "organisation").

## 12. Language / framework specifics
Apply whichever match the stack.

**JavaScript / TypeScript**
- `any` introduced; non-null assertions (`!`) papering over real nullability; `as` casts hiding type errors.
- Missing `await`; floating promises; `forEach` with async callbacks.
- `==` vs `===`; mutating props/state directly; array methods that mutate (`sort`, `splice`) on shared data.
- React: hook dependency arrays complete and correct; stale closures; keys on lists; effects doing things that belong in event handlers; state that should be derived.
- Node: unhandled `'error'` events on streams/emitters; blocking sync fs calls on request path.

**Python**
- Mutable default arguments; bare `except:`; `is` vs `==`; missing `with` for files/connections.
- Type hints added/kept consistent; `Optional` handled; `dataclass`/pydantic validation.
- f-string logging (`logger.info(f"...")`) vs lazy formatting; `print` left behind.
- Async: blocking calls inside `async def`; forgotten `await`.

**Go**
- Ignored errors (`_ =`, unchecked `err`); `err` shadowing; missing `defer` for `Close`/`Unlock`.
- Goroutine leaks; unbuffered channel deadlocks; loop variable capture; `context` not propagated / cancellation not honoured.
- Nil pointer dereference on optional structs; slices aliasing; map concurrent access.

**Java / Kotlin / C#**
- Null safety (`Optional`/nullable types) respected; `equals`/`hashCode` pairs; resource try-with-resources/`using`.
- Checked exceptions swallowed; broad `catch (Exception)`.
- Thread-safety of singletons/statics; `synchronized` on the right object.
- ORM: lazy-loading outside session; N+1; missing `@Transactional` boundaries.

**Rust**
- `unwrap`/`expect` on paths that can fail at runtime; `clone` to satisfy the borrow checker where a reference would do; `unsafe` blocks justified and documented.

**SQL**
- Injection; missing `WHERE` on `UPDATE`/`DELETE`; implicit type conversion defeating indexes; `SELECT *`; non-deterministic `ORDER BY` with `LIMIT`.

**Shell**
- Unquoted variables; missing `set -euo pipefail`; `rm -rf` with a variable that could be empty; non-portable constructs.

**Frontend / CSS / accessibility**
- Semantic elements; labels on inputs; keyboard reachability; focus management; colour contrast; alt text; ARIA used correctly (not decoratively).
- Hardcoded strings that should be localised; date/number formatting not locale-aware.
- Responsive behaviour; z-index wars; `!important`.

## 13. Config, infra & build files
- CI: new steps actually run on PRs; secrets not echoed; caching keys correct.
- Dockerfile: layer order for caching; running as root; unpinned base image; `COPY . .` pulling in secrets.
- IaC: destructive changes (resource replacement), missing tags, over-broad IAM.
- Env/config: new variables documented and added to every environment's config/secret store; sane defaults; no prod values in repo.
- Build/lint/format config changes justified and not just disabling a rule to silence a warning.
- `.gitignore` updated for new generated files.

## 14. Prose grounding — descriptions, comments & docs
Every sentence of natural language in the diff is a claim about the code. Check each one against the code **as it stands in this diff**, not against an older version, a sibling's version, or the author's memory. A claim counts as verified only when you can cite the line(s) that make it true (see SKILL.md Pass E).

Surfaces to sweep — don't stop at code comments:
- Inline comments and block comments above changed functions.
- JSDoc / docstrings / XML doc comments: `@param`, `@returns`, `@throws`, defaults, examples.
- `description` fields in schemas, configs, manifests, OpenAPI, CLI help text, skill and plugin front-matter.
- README, docs pages, CHANGELOG / release notes, migration guides.
- Commit messages and the PR description — these are what reviewers and future archaeologists read first.
- User-facing strings: error messages, tooltips, log messages that describe what just happened.

For each claim, ask:
- **Is it overstated?** Does the prose promise more scope, safety, coverage or capability than the code implements? ("all", "always", "never", "fully", "any", "guarantees", "handles", "supports" are the words to stop on.)
- **Is it true?** Does every named parameter, default value, return shape, error type, env var, endpoint, flag, file path and number in the sentence actually exist in the code with that name and that value?
- **Is it current?** Did *this diff* change or remove the behaviour the sentence describes? Was the sentence copied from a sibling file and left unedited? Does a count, limit, timeout or version in the prose still match the code?
- **Is it backed?** For claims about performance, compatibility, security or external systems — what in the diff or repo proves it? If nothing, say so.
- **Does the PR description match the diff?** Every behaviour the description claims should be visible in the diff; every behaviour change in the diff should be in the description. Either direction of mismatch is a finding.
- **Does code-adjacent prose agree with itself?** README vs JSDoc vs schema description vs error message for the same feature — one source of truth, or four drifting ones?

When prose and code disagree, report the mismatch with both sides quoted and let the author decide which was intended — don't silently pick one.
