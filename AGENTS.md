# Project rules

**How to use:** read this file at the start of future sessions on this repo.
It contains corrections from the user, their stated preferences, and
lessons learned (mine and theirs), split into per-framework, general Perl,
and workflow findings. Last updated: 2026-10-25 session.

If the toolsmith plugin's writing-tools skill is available: don't write
helper scripts, heredocs, or multi-line python3 -c / node -e for
anything that isn't part of this project's deliverable. Follow that
skill: search the tool catalog, or call the toolsmith with what the
tool must do, its inputs and outputs, and an example invocation.
---

## Scope rules (user corrections — treat as standing orders)

- **Never treat an unavailable module as optional.** Do not design tests or
  code around a missing dependency — flag it, the user will install it.
  After asking, install the module using `cpanm`.
  Test against the real module.
- The user applies many fixes themselves between my turns, then says
  "check again" or "I've fixed X". My role: review → propose → (on approval)
  implement TDD → verify → commit only when asked. Re-read files before
  acting; cached reads go stale (it happened). **Compare stated intent
  against the code, not just the claim**: In case of discrepancy
  offer both coherent resolutions and let the user pick.

## Per-framework findings

### Moo

- **Constructor defaults do NOT apply to explicitly passed `undef`.**
  `$class->new(model => undef)` leaves the attribute undef. Drop the pair
  instead.
- `use Moo` enables strict — undeclared variables are compile-time fatal.

### PerlX::Maybe (user's preferred idiom)

- Correct form is the **two-argument** `maybe key => $value` (drops the pair
  when value is undef; prototype `$$@`). `key => maybe $value` (one arg) is
  a compile error. The user uses it with aligned columns for optional
  constructor args (`maybe api_base => …`, `maybe model => …`).
- Watch for this class of bug: explicit-undef bypassing defaults applies to
  every optional attribute handed from a config hash.

## General Perl programming findings

- `require` with an expression needs parentheses:
  `require( Cwd::abs_path($f) )`; bareword `require Foo::bar(...)` is a
  syntax error; relative paths resolve via `@INC`, not cwd — absolutize.
- A sub defined in the *calling script's* `main::` is not visible from a
  module's package. Modules must import/define what they call; also
  explicitly `use` modules you call as classes (`HTTP::Tiny`) — transitive
  loading is luck.
- `use 5.020` + `use experimental 'signatures'`
- `use lib 'lib'` is cwd-relative — fragile for repo-local modules.
  All scripts are expected to be run from the root directory of the repository
  and to be run as `perl -Ilib scripts/...`.
- **Signatures check arity at compile time** (Perl 5.42): changing a
  helper's signature test-first produces a crisp RED — "Too few arguments
  for subroutine main::foo (got N; expected M)".
- **A hashref from a single expression `{ $x }` is a one-key hash** (key
  `$x`, value undef) with no warning anywhere — a silent-bug class for
  options hashes (`SSL_options`); watch for it in review.
- `File::Temp->newdir` object must stay alive; inlining
  `path(File::Temp->newdir->dirname)` GC's the object and silently deletes
  the directory (probe died on "Can't open file").
- Probe scripts beat `perl -e` one-liners: bash single quotes don't
  interpolate `\xNN`; escapes inside qq get mangled through the shell.
  Write a probe FILE when testing string/byte semantics.
- `$?` after a pipeline reports the last pipe element (`head`) — use
  `${PIPESTATUS[0]}` or no pipe when exit codes matter.

## Workflow findings & user preferences

- Wrap `prove` runs in `timeout` (30–120s) — async tests can hang.
- **Comments: minimal.** The user trims explanatory comment blocks I add
  ("removed the superfluous comment"). Keep production code lean; put the
  lessons in tests, commit messages, or this file.
- **Commits:** only when asked; single commit per approved task; identity
  via `git -c user.name="Max Maischein" -c user.email="corion@corion.net"`
  (no git config exists in this repo); style = short imperative subject +
  body covering what/why/testing notes. The user also commits my
  implemented work themselves after reviewing it ("I've reviewed and
  committed the uncommitted changes") — check `git log` before assuming
  work is uncommitted.
- **When an instruction references a resource that doesn't exist** ("leave
  out everything covered by the HTMX 4 skill" — no such skill anywhere):
  verify, say so plainly, and don't fabricate the filter. Offer the
  plausible readings instead. (The user probed exactly this once.)
- The user co-edits the repo live during sessions. Before editing or
  committing, re-read current file state; before claiming a bug from a
  grep, re-check — I once mis-flagged a "one-argument maybe" that was
  already fixed on disk minutes earlier.
- Keep the review backlog visible and re-offer at natural completion
  points; the user works through it incrementally.
- For regression tests on already-fixed code: verify the test can fail —
  stash the fix, watch RED, restore, watch GREEN.
- Dead code: the user prefers eliminating it outright over gating it
  behind flags when UI feedback already covers the case ("we assume the
  user will select the appropriate events from the feedback").
