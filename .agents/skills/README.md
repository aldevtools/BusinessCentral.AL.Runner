# Context skills

Short skills that prepare an agent's context with the scripts in `tools/`, so it reads digests, not raw logs and whole files.
Format: `<name>/SKILL.md` with `name` and `description` (agentskills). `.claude/skills` is a symlink to this folder.

| Skill | Use it to | Tool |
|---|---|---|
| `ci-log-digest` | see why CI is red | `tools/ci-digest.py` |
| `pr-context` | start on a pull request | `tools/pr-context.sh`, `tools/pr-state.py` |
| `issue-context` | start on an issue | `tools/issue-card.py` |
| `code-owner-lookup` | find the module that owns a behavior | `tools/codemap-owner.py`, `docs/codemap.md`, `docs/codemap/<crate>.md` |
| `corpus-lookup` | find the corpus case that pins a behavior | `tools/corpus-find.sh` |

The tools need Python 3 (standard library) and a logged-in `gh`. Their tests: `python3 tools/tests/test_<tool>.py`
and `bash tools/tests/test_corpus_find.sh`.

Discovery (checked 2026-12-10 with a dummy skill): Claude Code and Codex find `.agents/skills` in the repository.
Pi 1.9 does not discover it (also not `.pi/skills`); start it with `pi --skill .agents/skills/<name>`.
