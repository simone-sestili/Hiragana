# Hiragana — Claude Code Entry Point

@AGENTS.md

<!--
  The line above is an import, not a mention. It must stay unindented, on its own line, and outside
  any backticks or fenced block — import parsing skips code spans, so a backticked path does nothing.
  AGENTS.md is the master; everything below is Claude-only and must never restate a rule from it.
  On Windows do not replace this with a symlink (needs Administrator or Developer Mode).
-->

## Claude-Code-specific notes

- Never publish work as a Claude Artifact. Reports and one-off pages are written as files in the
  repo instead.
- Delegate wide sweeps of `lib/` or `docs/` to a subagent rather than reading many files into the main context.
