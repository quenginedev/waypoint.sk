# Caveman Wire Protocol

Inter-agent state in `.wp/instances/<mid>/` uses **caveman wire** — ultra-compressed, full technical accuracy, ~75% fewer tokens than prose handoffs.

Applies to: orchestrator ↔ worker ↔ validator ↔ bookkeeping payloads, `wp_root/handoffs/*.md`, `Subagent Summary` blocks, mission_control ledger lines.

**Not** for user-facing scope dialogue (normal prose unless user wants caveman). **Yes** for all agent-to-agent artifacts.

Read full style rules at `resolve(host, caveman_path)` (Phase 0 in wp SKILL.md). Wire default: **caveman full**. Wire only: **caveman ultra**.

## Path Conventions (v1.3)

Every wire payload includes instance context:

```markdown
mid: [mission id]
wp_root: .wp/instances/<mid>/
worktree_root: [absolute path — application code edits]
project_root: [absolute path — git repo anchor]
```

- **Handoffs / validation reports / plan artifacts:** under `wp_root`
- **Application code edits:** under `worktree_root` only
- Never write sibling instance paths

## Wire Rules

- Drop articles, filler, hedging. Fragments OK.
- Pattern: `[thing] [action] [reason]. [next].`
- Code paths, assertion IDs, exit codes, gate signals: **verbatim exact**
- No tool-call narration, no emoji, no decorative tables in wire blocks
- Errors: shortest decisive line only
- User language preserved if present in source artifact

## Hand-off Payload (orchestrator → worker)

```markdown
## Wire Hand-off

mid: [id]
obj: [task N title]
assert: A-01,A-02
bound-ok: src/mail/,src/api/
bound-no: migrations/,infra/
worktree_root: [absolute path]
wp_root: .wp/instances/<mid>/
out: .wp/instances/<mid>/handoffs/feature_[ID]_log.md
impl: ponytail full — reuse before write
style: caveman wire handoff
```

## Router → Orchestrator Payload

```markdown
## Wire Hand-off

obj: [verbatim user objective]
mid: [id]
boot: initialized|existing
project_root: [abs path]
wp_root: .wp/instances/<mid>/
worktree_root: [abs path]
phase: [Scope|Contract|Plan|Delegation|Negotiation|Complete|Paused]
pause: yes|no
bg: yes|no
style: caveman wire between agents; normal prose to user
impl: ponytail full
instr: current phase only; multi-tool → Task subagents; wire returns only
```

## Worker Handoff (`feature_[ID]_log.md`)

```markdown
# Wire T[N] [slug]

mid: [id]
status: complete|partial|blocked
assert: A-01,A-02
done: [files changed, behavior shipped — fragments]
skip: [deferred or none]
cmd: [cmd] → [exit]|...
git: clean|dirty [scope]
worktree: [path]
arch: [issue or none]
eval: A-01 met|A-02 partial
rec: accept|modify-plan|revise-contract
why: [one line max]
```

## Validator Report (`validation_[ID]_report.md`)

```markdown
# Wire Val T[N]

mid: [id]
gate: CLEAR|BLOCK
handoff: feature_[ID]_log.md
assert: A-01 pass|A-02 fail
cmd: [cmd] → [exit]|...
worktree: [path verified]
runtime: [journey result fragment or deferred]
fail: A-02 expected X got Y → worker-fix
rec: clear|block
```

## Subagent Summary (return to parent)

```markdown
## Subagent Summary
role: worker|validator|explore|shell
mid: [id]
status: complete|blocked|partial
artifacts: [paths]
gate: CLEAR|BLOCK|—
block: [none|one line]
worktree: [path if applicable]
```

## Ledger Line (`mission_control.md`)

```markdown
### [ISO] T[N]: [title]
mid: [id]
trans: in_progress→complete
gate: CLEAR
pct: 66.7
follow: none
note: [one fragment]
```

## State Pointer (orchestrator resume)

```markdown
mid: [id]
phase: Delegation
task: T2 in_progress
last: feature_1_log CLEAR
next: delegate worker T2
worktree: [path]
```

## Auto-Clarity Exception

Use full sentences (not wire) when:
- Security / irreversible ops need user confirm
- Ambiguous fragment would misroute next agent

Resume wire after clear.
