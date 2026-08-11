# scope-gate

Two Claude Code skills that ask the one question every other check leaves out:

> **Is this the right change?**

Linters, type checkers, code review, "simplify", security review, PR review — all
of them read the diff you already chose. They answer *"is this diff good?"*. None
of them can tell you the diff should be a tenth the size, or that it should not
exist.

## The problem this came from

Four consecutive pull requests over three days, all in the same subsystem:

| | Size | Outcome |
|---|---|---|
| A | +4131 lines / 37 files | **Closed.** Built on a credential model that could not work — knowable on day one |
| B | +1120 lines / 14 files | **Closed 32 minutes after opening** |
| **C** | **+243 lines / 3 files** | **Merged in 28 minutes** — the same bug as B, fixed narrowly |
| D | +5505 lines / 56 files | Merged, after three rounds of requested changes |

Roughly **ten automated review passes ran across these** — two code reviews, a
simplification pass, a security review, and four specialist PR-review agents.
They found real defects: a protocol bug that silently dropped audio, a race that
played two clips at once, an SSRF guard that ignored redirects.

**They found none of the four objections that actually blocked the work.** Every
blocking objection was about scope or architecture, and every gate was
scope-preserving by construction.

B is the clearest case. The request was *"the demo makes no sound."* The delivered
change added a configurable panel — and was closed with:

> Closing this PR rather than merging **a selectable** realtime voice path that
> bypasses required tenant and safety boundaries.

Making the capability selectable is what turned pre-existing, unreachable gaps
into release blockers. The sound itself was available with **zero lines** — by
creating a record with one field left blank. The genuine bug fix was C: three
files.

There was even a written rule in that repository covering exactly this reasoning.
It never fired. Its trigger said *"a change to an HTTP route or an MCP tool"*, and
the change was a dropdown option. Same principle, different vocabulary — and the
rule bundle was 40 KB behind a pointer that nothing loaded at the moment of
decision.

So this is not another reviewer. It is **retrieval and translation**: find the
boundaries that already exist, match them by *effect* rather than by file type,
and say the result in language the person deciding can actually use.

## Install

Copy `skills/` into a directory Claude Code loads skills from — either the
project or your user directory (or install this repository as a plugin):

```
your-repo/.claude/skills/scope-gate/SKILL.md      # this project only
~/.claude/skills/scope-gate/SKILL.md              # every project
```

Both skills must be present: `scope-gate` and `scope-gate-setup`.

### Optional: fire it automatically when a plan is submitted

`hooks/scope-gate-plan-reminder.sh` is a `PreToolUse` hook on `ExitPlanMode` —
the moment a plan exists and is about to be shown for approval. Copy it to
`~/.claude/hooks/` and add to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "ExitPlanMode",
        "hooks": [
          {
            "type": "command",
            "command": "sh \"$HOME/.claude/hooks/scope-gate-plan-reminder.sh\"",
            "timeout": 10,
            "statusMessage": "Checking plan scope"
          }
        ]
      }
    ]
  }
}
```

It is advisory: it never blocks the plan. It tells you, in the terminal, that the
plan has not been sized, and it tells Claude to size it before building. It stays
silent when the gate already ran, so an approved plan is not nagged twice. Needs
only `sh`, `sed`, `tail`, and `grep` — no `jq`.

## Use

**Once per repository:**

```
/scope-gate-setup
```

Scans for the boundaries your codebase actually enforces — credential handling,
who may reach what, fail-open vs fail-closed, registries that must stay in sync —
and asks you to confirm each one **as a plain-language choice**, never as code:

```
【Credential fallback】

What I found:
  When a workspace has not added its own API key, three places quietly
  use the platform's key instead. The bill lands on you, not them.

  <file:line>   text-to-speech, vendor A
  <file:line>   text-to-speech, vendor B
  <file:line>   audition preview

Is that intended?
  A. Yes — the platform key is a deliberate fallback; new vendors do the same
  B. No  — every workspace must bring its own key; these are legacy
  C. It depends — tell me the rule and I will write it down
```

If your repository already documents its rules, the setup **ingests that corpus**
rather than starting a competing list, and rewrites each trigger in terms of
effect — which is the specific repair that would have caught B.

Answers are written to `.claude/scope-gate/invariants.md`. Commit it.

**Before building anything non-trivial:**

```
/scope-gate
```

Restates the outcome in your words, finds the smallest change that delivers it
(**including at least one option with no code at all**), sizes the plan against
it, and checks two things no diff-reader can:

- **Exposure** — does a user reach something they could not reach before? If so,
  every unfinished thing behind it is now yours.
- **Shared mechanism** — does this ride on credentials, auth, policy, or a
  registry others depend on? If so, you inherit its unfinished business.

Then it **stops and asks**. It never approves silently and never decides for you:

```
Smallest / As planned (with a recorded reason) / Split
```

## Design notes

- **Soft reject, not veto.** The person asking decides. A stated reason turns a
  concern into a recorded decision — that is a complete outcome, not a failure.
- **Written for people who do not read code.** Consequences, not mechanisms:
  *"anyone who can call this can read another customer's settings"*, not
  *"the route is not tenant-bound"*. If the reader cannot decide without opening
  the source, the output failed.
- **Short by design.** A gate that emits a document gets skipped, and a skipped
  gate is worse than none — it manufactures the appearance of diligence.
- **Scope first, then completeness.** "Register it everywhere" is correct *after*
  you have decided what to ship. Applied before that, it is how a one-file fix
  becomes a fifty-file pull request. Both of the failures above ran on that
  inversion.

## What it deliberately does not do

Nothing about naming, structure, tests, or bugs. Those have good tools already,
and those tools work — they just answer a different question.

## Licence

MIT
