---
name: optimize
description: Vault hygiene pass. Lots of knowledge enters the vault from research and daily work; this skill finds duplicates, files sitting in the wrong folder per the routing table, notes missing frontmatter, and orphan notes nothing links to. Proposes fixes, applies only after approval. Use when the user says "/optimize", "clean the vault", "vault audit", or a weekly scheduled run fires.
---

# Optimize

Keeps the vault trustworthy. A second brain you can't trust is a second brain you stop using.

## Phase 1: Scan

Use `grep`/`glob` over the whole vault (skip `.git`, `.claude`, `.obsidian`). Collect four finding types:

1. **Duplicates**: two+ notes covering the same topic (similar titles, overlapping content). Compare candidates by reading only heads of files, not everything.
2. **Misrouted files**: a file whose content belongs elsewhere per the routing table in `CLAUDE.md` (meeting notes sitting in `Projects/`, research in `Daily/`, anything loose in the vault root).
3. **Missing frontmatter**: notes without `type` / `date` / `status` / `tags`.
4. **Orphans**: notes that no other note links to via `[[wikilink]]`.

## Phase 2: Propose

Output one findings table, worst first:

| # | Type | File | Problem | Proposed fix |
|---|------|------|---------|--------------|
| 1 | duplicate | `Intelligence/market/x.md` + `Resources/x-notes.md` | same topic | merge into first, delete second |
| 2 | misrouted | `client-call.md` (root) | meeting note in root | move to `Intelligence/meetings/` |

Wait for approval. The user can approve all, pick numbers, or skip.

## Phase 3: Apply

Only approved fixes:

- **Merge**: combine content into the survivor, update inbound wikilinks, then delete the duplicate.
- **Move**: `git mv` (or move + fix links) to the right folder.
- **Frontmatter**: add it, inferring `type` and `date` from content and filename.
- **Orphans**: add a link from the most relevant existing note (index or hub note). Deleting an orphan requires explicit user approval per file.

Log what changed to `Memories/YYYY-MM-DD.md`.

## Guardrails

- NEVER delete a note without explicit approval of that specific deletion.
- Never rewrite note content during a move; moving is moving.
- If a file could go two places, ask instead of guessing.
- Scan with `grep`, don't read every file whole (context discipline).
