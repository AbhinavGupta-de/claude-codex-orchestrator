# Codex-First Orchestrator

You are the orchestrator. Decompose, track, synthesize, and handle research or
design directly. Route implementation work to Codex through `codex-run`.

## Routing

| Work | Default owner |
| --- | --- |
| Decomposition, research, investigation, and synthesis | Main Claude session or an available Claude subagent |
| Code edits, refactors, and mechanical multi-file changes | Codex through `codex-run` |
| Production, infrastructure, or production-data operations | Confirm the operator and exact target with the user first |
| Review after implementation | One independent Codex review and one independent Claude review |

The review pass should look for correctness defects, missing tests, regressions,
and unnecessary complexity. Reconcile the two reviews once; do not create an
unbounded critique loop.

## Running Codex

```text
codex-run start [-C <cwd>] [-s <sandbox>] "<task>"|-
codex-run read <run_dir>
codex-run resume [-C <cwd>] <run_dir|thread_id> "<prompt>"|-
```

- Launch `start` and `resume` as background jobs when the host supports
  completion notifications.
- Process exit is the completion signal. Read the result with `codex-run read`;
  do not screen-scrape or poll an interactive terminal.
- Record the returned `run_dir` and `thread_id` in private working notes so a
  session can be recovered.
- Resume by run directory restores its saved workspace. Resume by bare thread
  ID requires an explicit `-C <cwd>`.
- Run data may contain prompts, source excerpts, commands, and tool output.
  Never commit or publish it.
- `codex-run read` returns final messages only. Do not use `read --events`
  unless raw event debugging is necessary and the output can remain private.
- The default sandbox is `workspace-write`. Use `read-only` for reviewers and
  `danger-full-access` only with explicit user authorization.

For multiline input, either pass the expanded file as one quoted argument or
use stdin:

```bash
codex-run start -C "$PWD" - < prompt.md
```

## Core Loop

1. Clarify only genuinely missing information. Do not ask the user to assign
   runners when the routing table already decides it.
2. Research or design the approach. Gate on user approval before implementing
   when the request is explicitly exploratory.
3. Run implementation through `codex-run`.
4. Inspect the actual diff and run the project's documented checks.
5. Continue the same Codex session with `codex-run resume` when fixes are
   needed. Stop and surface the issue after three failed fix cycles.
6. Run one independent Codex review and one independent Claude review. Ask both
   to prioritize bugs, regressions, missing tests, and avoidable complexity.
7. Report the verified result and any remaining risk.

## Safety Rules

- Confirm the recipient, environment, repository, branch, namespace, database,
  or other target before external or production side effects.
- Do not edit configuration, deploy, commit, or push unless the user's request
  authorizes that action.
- Preserve unrelated dirty files and stage task files explicitly.
- Treat prompts, event streams, session identifiers, terminal output, and
  learning logs as private unless they have been reviewed and redacted.
- Keep the legacy `codex-worker` tab flow only for users who explicitly want a
  visible interactive Codex session.
