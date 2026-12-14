# Contract: agent hooks

Codex calls `tools/agent_hooks.py --agent codex --event <Event>` with the host's JSON on stdin. Claude keeps its
existing direct calls (`session_hooks.py`, `gdscript_hook.py`, `reply_language.py`), unchanged (FR-018).

## Codex hook command

The bootstrap text is the template constant `BOOTSTRAP` of `tools/agent_hooks.py`, with placeholders for the module
(`agent_hooks`, or `codex_probe` during the probe; both expose `main(argv)`), the agent and the event (R43, R69). Every
entry of `.codex/hooks.json` uses it. Under `FRED_HANDOFF` it exits 0 before running git or importing any project
module (only `os`, `subprocess` and `sys` are imported before the check). It forwards extra arguments such as
`--variant` to `main`, returns the handler's value as the exit code, and outside git writes the reason to stderr and
exits 0 (R31):

```text
py -3.15 -c "import os,subprocess,sys;(sys.exit(0) if os.environ.get('FRED_HANDOFF') else None);r=subprocess.run(['git','rev-parse','--show-toplevel'],capture_output=True,text=True);(sys.stderr.write('not in a git repository\n'),sys.exit(0)) if r.returncode else None;sys.path.insert(0,os.path.join(r.stdout.strip(),'tools'));import <module>;sys.exit(<module>.main(['--agent','<agent>','--event','<Event>']+sys.argv[1:]))"
```

During the probe only, `command` and `commandWindows` append `--variant posix` / `--variant windows` (R43);
afterwards both carry the same text. `SessionEnd` has a `timeout` of 3 seconds.

## Events

| Event | Input used | Work | Output |
| --- | --- | --- | --- |
| SessionStart | `session_id`, `cwd`, `source` | heartbeat; last handoff note, git status (as Claude's session start) | `{"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": "..."}}` |
| UserPromptSubmit | `prompt` | heartbeat; the language reminder | `{"hookSpecificOutput": {"hookEventName": "UserPromptSubmit", "additionalContext": "..."}}` |
| PostToolUse | `tool_name`, `tool_input` | heartbeat; GDScript guard over every script a patch adds, updates or moves (`*** Add File:`, `*** Update File:`, `*** Move to:` headers) | `{"decision": "block", "reason": ...}` / nothing |
| Stop | `last_assistant_message`, `stop_hook_active` | heartbeat; language send-back once per turn (`stop_hook_active` true = the retry, passes) | `{"decision": "block", "reason": ...}` / nothing |
| SessionEnd | `session_id` | heartbeat; per-agent session record (git status and time only), within 3 s | none |

## Rules

- Outside a git repository: print the reason to stderr, exit 0, change nothing.
- Every Codex event writes `.dev/hooks/codex/<event>.last` with start, finish and result (R31).
- A hook failure never blocks a turn except the deliberate language send-back and GDScript block, as for Claude.
- No hook prints conversation text to a log; logs hold event names, exit status and paths only.
