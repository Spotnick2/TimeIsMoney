---
name: client-update
description: "Handle a new WoW Forever build for TimeIsMoney: a changed name a new build's diff names, or the full check at an Interface bump (changed calls, measured behavior, fallbacks), as a bounded compatibility PR. Use for a new build/API dump or client-update request."
allowed-tools: [Bash, Read, Edit, Write, Grep, Glob]
---

# New Forever build

Read CLAUDE.md. The shared forever-api-dump skill
(C:\Projects\WoW\.claude\skills\forever-api-dump\SKILL.md) comes first: it covers the
dump, conversion and diff, and decides which case this is. Do not mutate sibling
working trees. The addon records no build of its own (root CLAUDE.md, "Forever API
reference and new client builds"): there is no constant to move, and /tim status
prints the running client's build.

**A new build with the same Interface:** this repo gets an issue only when it uses a
name the diff removed or changed. rg that name against addon calls and tests, and
check its argument/return/event shape in the newest dump. Fix a reachable
incompatibility; nothing else is re-measured. tests\kit.pin moves only when verifying
that name needs the new build's kit data.

**An Interface bump:** the full check, even with an empty diff. Update the TOC's
## Interface, rg every changed function/event/widget against addon calls and tests,
and check argument/return/event shape. Before updating stubs, establish the changed
native signature independently. Bump tests\kit.pin to the build's kit data. Record
actual client outcomes, with their build, in docs/forever-api-notes.md. Recheck
item/model/currency fallbacks and relevant save/host-timer smoke behavior. Do not
claim a goblin renders because an API exists.

Either way: one issue/branch/PR, cited filenames that name the newest dump, then
pwsh tests/run.ps1.

Commit/push only under existing owner authorization. Owner launches review/merge.
Shared addon-agnostic observations belong in the canonical porting guide when
writable/authorized; addon-specific observations remain here.
