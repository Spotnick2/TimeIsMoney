-- Counts as the reference shows them, and why a control is unavailable (#73).
local Harness = dofile("tests/window_harness.lua")
local env, captured, ns, libGlass = Harness.Load()
local h = Harness.Helpers(captured)
local View, Host, Window = ns.View, ns.Host, ns.Window

-- The reference's rounding: formatWithCommas keeps the digits before the point
-- (toward zero); bolts use Math.ceil; rates and power use Math.round.
check(View.count(0.6) == "0" and View.count(1.99) == "1" and View.count(-12000.7) == "-12,000")
check(View.count(999.4, "ceil") == "1,000" and View.count(999, "ceil") == "999")
check(View.count(2.5, "round") == "3" and View.count(2.49, "round") == "2" and View.count(-2.5, "round") == "-2")
check(View.count(-0.3) == "0" and View.count(-0.3, "ceil") == "0", "no -0")

-- In the window: 999.4 bolts read 1,000 (as the 1,000-handful report does), and
-- Copper Bars round down (0.6 reads 0 while Make is unavailable).
local function exactly(text)
    for _, fs in ipairs(captured.fontStrings) do
        if h.visible(fs) and fs._text == text then return fs end
    end
end
env.SlashCmdList.TIMEISMONEY("start")
local S = Host.game.S
S.clips, S.wire = 999.4, 1234.6
Window.Refresh()
check(exactly("1,000"), "bolts round up")
check(exactly("1,234") and not exactly("1,235"), "bars round down: a partial bar is not shown as a whole one")
S.wire = 0.6
Host.game.disabled.btnMakePaperclip = true
Window.Refresh()

-- The tooltip says what is missing.
local make = h.button("btnMakePaperclip")
check(make and not make:IsEnabled(), "Make is unavailable")
make._scripts.OnEnter(make)
local lines = env.GameTooltip._lines
check(lines and lines[#lines]:find("Out of Copper Bars", 1, true), "Make says it needs a whole bar")
make._scripts.OnLeave(make)

-- Every control the simulation can disable has a reason, in the window's terms.
S.funds, S.wireCost = 0, 20
check(View.unavailable("btnBuyWire", S) == "Not enough Company Funds. Company Funds come from selling bolts.")
S.tourneyInProg = 1
check(View.unavailable("btnNewTournament", S) == "A tournament is already running.")
S.tourneyInProg = 0
check(View.unavailable("btnNewTournament", S):find("^Not enough Operations%. Copper Modulators generate Operations"))
-- Cunning: where it comes from, by what is unlocked (owner, 2026-10-08).
S.yomi, S.investUpgradeCost, S.strategyEngineFlag = 0, 100, 0
check(View.unavailable("btnImproveInvestments", S) == "Not enough Cunning. Cunning is won in tournaments: unlock the Negotiation Simulator project first.")
S.strategyEngineFlag = 1
check(View.unavailable("btnImproveInvestments", S) == "Not enough Cunning. Win Cunning by running tournaments in the Negotiation Simulator.")
-- A project priced in Cunning says where Cunning comes from too.
local yomiProject
for _, e in ipairs(ns.Workshop.projects) do
    local text = ns.ProjectText[e.name]
    if text and text.priceTag and text.priceTag:find("yomi", 1, true) then yomiProject = e break end
end
check(yomiProject and View.unavailable(yomiProject.id, S):find("Negotiation Simulator", 1, true), "a Cunning-priced project")
-- Run: before setup, during the rounds, after they finish (Codex review of #76).
check(View.unavailable("btnRunTournament", S) == "Set up a new tournament first.")
S.tourneyInProg = 1
check(View.unavailable("btnRunTournament", S) == "A tournament is already running.")
S.tourneyInProg = 0
check(View.unavailable("btnRunTournament", S) == "Set up a new tournament first.")
S.probeTrust, S.maxTrust = 5, 5
check(View.unavailable("btnIncreaseProbeTrust", S) == "Dragonling Trust is at its maximum.")
check(View.unavailable("btnRaiseProbeSpeed", S) and View.unavailable("projectButton1", S))
-- Every control id the simulation assigns a disabled state to (Sim sources).
local checked = 0
for _, file in ipairs(ns.Reference.files) do
    local text = assert(io.open(file, "rb")):read("*a")
    for id in text:gmatch("disabled%.(btn%w+) =") do
        check(View.unavailable(id, S), "a reason for " .. id)
        checked = checked + 1
    end
end
check(checked >= 38, "the scan found the controls: " .. checked)
-- An available control adds nothing to its tooltip.
local buy = h.button("btnBuyWire")
if buy then
    S.funds = 1e9
    Host.game.disabled.btnBuyWire = false
    Window.Refresh()
    buy._scripts.OnEnter(buy)
    for _, line in ipairs(env.GameTooltip._lines or {}) do check(not line:find("Not enough", 1, true)) end
    buy._scripts.OnLeave(buy)
end

-- Covered: reference rounding per count, partial bars, bolts at 1,000 and unavailable reasons.
done(libGlass and "test_rounding (real LibGlass)" or "test_rounding (LibGlass stand-in)")
