# `codex-run` design

`codex-run` replaces terminal screen-scraping with a non-interactive,
resumable Codex process.

## Transport

`codex exec --json` provides:

- a process exit code;
- a JSONL event stream;
- a final-message file through `--output-last-message`; and
- a thread ID that can be continued with `codex exec resume`.

An orchestrator can launch the process in the background, continue other work,
and use process exit as the completion event. This avoids matching model
phrases in terminal output.

## State layout

Raw runs default to:

```text
${XDG_STATE_HOME:-$HOME/.local/state}/codex-run/runs/
  run-<timestamp>-<pid>-<random>/
    task.md
    status
    events.jsonl
    progress.log
    last.md
```

Follow-up turns add numbered `task`, `events`, `progress`, and `last` files.
`umask 077` ensures new state is accessible only to the current user.

The state directory is deliberately outside the target repository. Prompts and
event streams can contain proprietary source, commands, tool results, session
identifiers, or credentials. A public issue or pull request should contain only
reviewed and redacted excerpts.

## Recovery

`thread.started` events contain the thread ID:

```json
{"type":"thread.started","thread_id":"<thread-id>"}
```

`codex-run resume <run_dir> ...` extracts that ID from the saved event stream.
`codex-run resume -C <cwd> <thread_id> ...` can recover a session even when the
original run directory is unavailable, provided Codex still has its session
record. Run-directory resume restores the saved canonical workspace.

Resume is turn-based. It continues a completed or interrupted session; it is
not a mid-generation control channel.

## Safety

- Default sandbox: `workspace-write`.
- Review sandbox: `read-only`.
- `danger-full-access`: explicit opt-in only.
- Git repositories are required unless `--allow-non-repo` is explicit.
- Raw events are shown only through `codex-run read --events`.
- Production, infrastructure, or production-data operations require a separate
  target confirmation; this wrapper does not grant that authorization.
- `CODEX_BIN` may point to an explicit executable. Otherwise `codex` must be on
  `PATH`; no undocumented installation paths are assumed.

## Compatibility

The implementation is tested against the locally installed Codex CLI during
development. Public releases should test at least:

- task passed as one argument;
- task read from stdin with `-`;
- JSONL thread extraction;
- resume by run directory and thread ID;
- paths containing spaces;
- owner-only state permissions; and
- failure exit-code propagation.

Codex CLI flags can change. Re-run the test suite and inspect
`codex exec --help` before publishing a release that updates the wrapper.
