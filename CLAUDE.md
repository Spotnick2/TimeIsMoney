# CLAUDE.md

Shared project context. AGENTS.md points Codex here. Repository:
Spotnick2/TimeIsMoney (private). Owner: Spotnick.

## Project and status

Time Is Money is a local single-player Forever addon about an enchanted goblin
ledger making Handfuls of Copper Bolts. Faithfully port the selected Universal
Paperclips edition; apply goblin satire and Liquid Glass as presentation.

Namespace/folder/TOC: TimeIsMoney. Commands: /timeismoney, /tim.
Account-wide SavedVariables: TimeIsMoneyDB (one company per account).

M0 is initialization only: loadable scaffold, evidence pointers, tools, tests,
skills and backlog. No simulation, game save schema, glass window or models.
The scaffold never modifies saved progress. Original docs/storyboards are
committed byte-for-byte; docs/originals.json records their sizes/Git blob hashes.
Preserve the originals rather than reconstructing them from excerpts.

## Design contract

Owner-supplied docs/plan/Time-Is-Money-Implementation-Spec.md controls mechanics;
docs/plan/Time-Is-Money-Original-Plan.md controls story/terms/assets/endings.
docs/storyboard contains illustrative concepts, not formulas or verified assets.

Keep all 96 projects, three phases, recovery, both prestige routes, negative
Operations and complete liquidation. Preserve source identifiers and quirks until
parity is tested. One paperclip = one handful of bolts; wire = simulated copper bar.
One reference monetary unit displays as silver; never round persistent arithmetic
into integer copper or conflate lifetime production, stock and unsold inventory.

No offline production, WoW gold/items/Auction House integration, profession
requirements, extra currencies, rebalance, new endings, multiplayer or leaderboards.

## Architecture and layout

Three layers: pure-Lua simulation -> clock/RNG/command/save adapters -> Forever UI.
Simulation runs outside WoW with no frames/client APIs, wall clock or native RNG.
Controlled scheduler and explicit random streams drive both runners.
Node is a developer-only reference runner, never an addon runtime dependency.
Reference script order: combat.js -> globals.js -> projects.js -> main.js.
Preserve combat's 16 ms logical tick independently of UI refresh or drawing.

TOC: Libs/LibGlass-1.0 XML -> Compat.lua -> Sim/* (Reference.files order) -> Host.lua
-> UI/* -> TimeIsMoney.lua. UI (docs/WINDOW.md) only reads the game and routes
controls through Host commands; View.lua is pure and tested outside WoW.
Compat owns client adaptation; Host.lua (docs/HOST.md) is the
only clock/RNG/command adapter: one parentless wakeup frame, logical 10 ms steps,
capped debt, per-frame CPU budget, halt on a tick error. The entry point handles
load/status/help, saves and developer commands. Saves (docs/SAVES.md): schema 1,
written only at PLAYER_LOGOUT; unknown/future/broken TimeIsMoneyDB blocks saving and
is never replaced. Every timer registration needs a kind (Workshop.timers).
Sim/ holds the pure-Lua simulation (docs/reference/WORKSHOP.md), parity-tested
against the reference; all 96 projects are ported. Unported reference
paths raise explicit errors naming their issue; never let them diverge silently.
WoW's Lua raises on x/0, x%0 and NaN division, and NaN compares true: in Sim use
JSMath.div/isNaN/lt/gt, never x ~= x or a possibly-zero divisor (forever-api-notes).

tests: Lua 5.1 loader behavior with allowlist stub on WowTestKit and PowerShell runner.
Tools/deploy.ps1: TOC inputs and runtime media, deployed dev version only.
Tools/check_package.py: exact archive contents/version validation.
.github/workflows/package-check.yml: original byte checks, Lua checks, Windows
test/deploy execution in temporary folders, and pinned packager -d dry run.
docs/BACKLOG.md and backlog.json: recoverable issues and milestone definitions.
Tools/provision_backlog.ps1: attach issues to actual milestones; preserve issue
bodies and owner edits. The initialization-branch Actions workflow runs this script
with an issues-write token; normal package/test CI remains read-only.

Glass: embed LibGlass-1.0 (Spotnick2/LibGlass, MIT) at Libs/LibGlass-1.0 through
.pkgmeta externals pinned to a tag (bumped only in a release made anyway); Libs/ is
gitignored. Deploy copies LibGlass at that pin (Use-LibAt.ps1's cached copy; LIBGLASS
wins when set) through its Tools/deploy.ps1; -SiblingLibs takes ..\LibGlass as it is.
One instance: LibStub("LibGlass-1.0"):New(). Material changes go upstream as
LibGlass PRs; never copy Glass.lua. Our own art lives in Media/, not Glass.MEDIA.

Animated goblin: adapt ..\AltStable\Plugins\Roster\AltStableRoster.lua pet rendering:
PetFrame, ReadBox, PlacePet, MeasurePet. Keep live idle, explicit camera,
bounds-based fit, bounded streaming polls/cancellation token and 2D fallback.
Read docs/MODELS.md: Director = Gazlowe display 7052; framing/fallback measured (#10); emotes unverified.

## Client evidence and saves

Forever: Vanilla content on Mainline UI codebase. Interface 16001, WOW_PROJECT_ID 18;
the API reference is the newest dump (below). The addon records no build of its own:
a new build with the same Interface is diffed centrally, and only an Interface bump is
this repo's full check (/client-update). Lua 5.1/doubles are offline targets; check the
installed client runtime/numeric configuration. API names do not prove behavior.

Before adding APIs/stubs read the newest dump (the highest build):
C:\Projects\WoW\References\Forever\api\forever-api-<version>.<build>.md
Canonical build-specific measured caveats:
C:\Projects\WoW\References\Docs\PORTING-TBC-TO-FOREVER.md
Item sources (the newest consumables scan):
C:\Projects\WoW\References\Forever\consumables\forever-consumables-<version>.<build>.md
C:\Projects\WoW\References\Forever\recipes\forever-recipes-2026-11-14.md

Scopes in docs/REFERENCES.md. Keep shared references external, not stale full copies.
Addon-specific measurements go in docs/forever-api-notes.md.

Normal logout or /reload writes progress; interrupted processes can lose progress
since the last successful write. In-memory snapshots are not disk saves. Test reload
continuation AND full exit/relaunch on a recorded build. Never automatically ReloadUI.
Versioned saves preserve recoverable data and refuse unknown future schemas.
No frames/closures serialized. Only the player's explicit pause (#77) stops the
simulation; hidden/combat-collapsed windows never pause it or duplicate host timers.
Closing WoW stops simulation; no offline catch-up.

## Toolchain and validation

Lua 5.1: C:\Program Files (x86)\Lua\5.1\lua.exe and luac.exe.
pwsh tests/run.ps1 (accepts -Lua and -KitDev, and requires a matching compiler).

The test scaffolding is WowTestKit (`C:\Projects\WoW\WowTestKit`; its README is the reference)
at the commit and client build `tests\kit.pin` names. `tests\run.ps1` puts that commit in
`%LOCALAPPDATA%\WowTestKit\<sha>` and hands off to the kit's runner; CI fetches it with
`tests\fetch_kit.sh`. `tests\kit.lua`, `kit.ps1` and `fetch_kit.sh` are the kit's bootstrap
copies: never edit them here. A kit need is an issue on the kit, worked around in
`tests\wow_stubs.lua` with a `-- WowTestKit #N:` comment meanwhile. `tests\run.ps1 -KitDev`
runs against the `..\WowTestKit` working copy instead of the pin. The addon still loads into
its own sandbox (`Stubs.New`: only the names the stub allows), on the kit's widgets, timers
and print; `tests\test_methods.lua` checks every widget method it calls against the build.
pwsh Tools/deploy.ps1 (accepts -AddOnsPath; LibGlass at its .pkgmeta pin, or
-SiblingLibs / -LibGlass <path>: the script's header).
python Tools/check_package.py .release/<archive>.zip

Default deploy: C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns.
Providing tools does not authorize deployment into the installed game.
After a deploy, /reload loads it, a new addon folder or new textures included (porting
guide section 5). /console scriptErrors 1; /tim status.

Proportionate reachable-behavior tests. Future differential fixtures report source
hashes/time/commands/draws and first divergence; exact discrete decisions/draw counts,
narrow justified numeric tolerances with threshold evidence. Stubs cannot prove pixels.

## Workflow and skills

Issue -> main-based branch -> PR with Closes #N -> requested review -> owner squash-merges.
Owner launches reviews, merges, closes PRs and tags/releases. Never merge or
auto-merge without the owner's explicit approval; a request to merge is approval.
Commit/push only when asked; initial project request authorizes setup/publication.

Use wow-addon-review for requested reviews and post on the actual PR.
Claude /codex-consult is an explicitly requested independent pass, not an automatic
setup step; /client-update handles an Interface bump, and a name a new build changed.
Follow global model/effort/escalation limits; no silent stronger model/high effort or
automatic delegation.

Keep diffs small; stop at the authorized milestone. Ask before new dependencies.
Paperclips reuse terms: the owner handles them and directed (2026-10-04) to
proceed as if approved, so Sim/ ships in the addon and package. MIT covers original/compatible attributed code,
not Paperclips or Blizzard assets.

## Consulting Codex

The shared codex-consult skill (user level) has the invocation and the gotchas. For this repo:

- Hand Codex CLAUDE.md with the committed diff/head, the relevant plan or issue, and
  the evidence: C:\Projects\WoW\References\Docs\PORTING-TBC-TO-FOREVER.md, the
  newest C:\Projects\WoW\References\Forever\api\forever-api-<version>.<build>.md
  (highest build), and docs/REFERENCES.md / docs/MODELS.md when relevant.
- Good bounded surfaces: JS/Lua numeric translations, scheduler/RNG consumption,
  save continuation, model loading/framing.
- Ask for concrete reachable defects and accept "no defect found"; don't solicit
  complexity for a single-owner addon. Verify each finding against the evidence.
- An actual PR review uses wow-addon-review's scope and posting contract.

## Releasing

Guide: C:\Projects\WoW\References\Docs\RELEASING.md; checklist: docs/RELEASE.md.
CurseForge project 1733557 (curseforge.com/wow/addons/time-is-money) builds from the
tag webhook; no CurseForge key lives here. Wago project RNL47eNo
(addons.wago.io/addons/RNL47eNo). A vX.Y.Z tag's package-check run publishes the
checked zip as a GitHub Release with release.json, and on Wago (WAGO_API_TOKEN).
A release tag (vX.Y.Z, not an alpha or beta) updates README.md and the untracked
README.curseforge.md in its prep PR (RELEASING.md section 3); say in the PR whether
README.curseforge.md changed, since the owner pastes it into CurseForge and Wago.
