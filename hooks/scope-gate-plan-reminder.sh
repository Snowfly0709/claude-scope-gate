#!/bin/sh
# PreToolUse hook for ExitPlanMode.
#
# Fires at the one moment that matters: a plan exists and is about to be shown
# for approval. Advisory only -- it never blocks the plan and never decides.
#
# Silent if scope-gate already ran for this plan. "For this plan" is approximated
# as the tail of the transcript, so a gate run early in a long session does not
# excuse a plan written hours later.
#
# No jq: the only field needed is transcript_path, and not every host sends it.
# If it is missing or unreadable, the hook reminds rather than staying quiet.

PAYLOAD=$(cat)

TRANSCRIPT=$(printf '%s' "$PAYLOAD" |
  sed -n 's/.*"transcript_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' |
  sed 's/\\\\/\\/g')

# Two sentinels, because a skill reaches the transcript two ways: as a Skill tool
# call, or -- when the user types /scope-gate -- as an expanded command block with
# no tool call at all. Missing the second would nag exactly the person who already
# did the thing. Neither pattern matches scope-gate-setup: both require the closing
# delimiter immediately after the name. Neither appears in the reminder text below,
# so this hook cannot mistake its own output for a gate that ran.
if [ -n "$TRANSCRIPT" ] && [ -f "$TRANSCRIPT" ] && tail -n 500 "$TRANSCRIPT" |
  grep -Eq '"skill":"scope-gate"|<command-name>/?scope-gate</command-name>'; then
  exit 0
fi

cat <<'JSON'
{"systemMessage":"scope-gate has not run for this plan. Claude has been asked to size it and name what it newly exposes before implementing. Run /scope-gate yourself at any time.","hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"This plan has not been through scope-gate. Run the scope-gate skill before implementing it. It asks the question no linter, code review, or security review can: is this the right change? Restate the outcome in the requester's own words; name the smallest change that delivers it, including at least one option with no code; state the ratio between that and what is planned, with a request-specific reason if it is above roughly 3x; then check exposure (does a user reach something they could not reach before, and what is unfinished behind it?) and shared mechanism (does this ride on credentials, auth, policy, or a registry others depend on?). Report it in plain language -- consequences, not identifiers -- and let the requester choose. If the gate changes the shape of the work, revise the plan before building. If it genuinely does not apply, say so in one line and continue."}}
JSON
