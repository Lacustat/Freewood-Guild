-- Test 0.13.0: Raid-Zugaenge in der Gilde teilen (texlua tests/attune_test.lua)
local fails, n = 0, 0
local function eq(a, b, m) n = n + 1; if a ~= b then fails = fails + 1; print("FEHLER: " .. m .. " (" .. tostring(a) .. " ~= " .. tostring(b) .. ")") end end
local sent, fired = {}, {}
local FW = {}
function FW:On() end
function FW:Fire(ev) fired[ev] = (fired[ev] or 0) + 1 end
FW.Codex = { Comp = { StepSummary = function() return "MC:2/4,ONY_A:16/16!" end } }
_G.Freewood = FW
_G.GetTime = function() return 100 end
_G.time = function() return 5 end
local db = { members = {} }
local Share = { handlers = {}, startHooks = {}, requestHooks = {}, sendAllHooks = {},
    Queue = function(t, d) sent[#sent + 1] = t .. "@" .. d return true end, After = function() end }
local Guild = { Share = Share, InGuild = function() return true end, Setting = function() return true end,
    SelfKey = function() return "ich" end, DB = function() return db end }
assert(loadfile("GuildAttune.lua"))("Freewood-Guild", { Guild = Guild })
local A = Guild.Attune
local p = A.Parse("MC:2/4,ONY_A:16/16!,BAD:9/3,X:1/200")
eq(p.MC.n, 2, "Zahl gelesen")
eq(p.ONY_A.finished, true, "fertig gelesen")
eq(p.BAD, nil, "mehr erledigt als gesamt verworfen")
eq(p.X, nil, "unsinnige Gesamtzahl verworfen")
eq(A.Send(true), true, "gesendet")
eq(sent[1], "Z|MC:2/4,ONY_A:16/16!@GUILD", "Nachricht")
eq(db.members.ich.attune.ONY_A.finished, true, "eigener Stand gespeichert")
eq(A.Send(), false, "gleicher Stand nicht sofort erneut")
Share.handlers.Z("bob", "BWL:3/5")
eq(db.members.bob.attune.BWL.n, 3, "empfangen")
eq(fired.GUILD_ATTUNE_CHANGED, 1, "Ereignis")
Share.handlers.Z("eve", "kaputt")
eq(db.members.eve, nil, "Unsinn nicht gespeichert")
print(string.format("attune_test: %d Pruefungen, %d Fehler", n, fails))
os.exit(fails == 0 and 0 or 1)
