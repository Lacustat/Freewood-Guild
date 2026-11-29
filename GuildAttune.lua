-- Freewood-Guild: Raid-Zugaenge und Schluessel in der Gilde teilen (seit 0.13.0)
-- Der Stand kommt aus dem Handbuch des Codex (Codex.Comp.StepSummary): "MC:3/4,ONY_A:16/16!" (! = fertig).
-- Nachricht (Praefix FWGuild1, Gilde): Z|<Zusammenfassung>   gespeichert unter members[Schluessel].attune
-- Gesendet nach dem Anmelden, auf Anfrage, mit /fwguild share und nach einer Aenderung (hoechstens alle 2 Minuten).
-- UNGEPRUEFT im Spiel.

local ADDON, NS = ...

local FW = _G.Freewood
local Guild = NS and NS.Guild
if not FW or not Guild or not Guild.Share then
    return
end

local G = _G
local Share = Guild.Share
local Att = {}
Guild.Attune = Att

local MAX_LEN = 240
local MIN_GAP = 120

local function Clock() return G.GetTime and G.GetTime() or 0 end
local function Now() return G.time and G.time() or 0 end

local function Comp() return FW.Codex and FW.Codex.Comp end

-- "KEY:n/total!" -> { [KEY] = { n, total, finished } }
function Att.Parse(text)
    local out = {}
    if type(text) ~= "string" then return out end
    local count = 0
    for key, n, total, fin in text:gmatch("([%w_]+):(%d+)/(%d+)(!?)") do
        count = count + 1
        if count > 30 then break end
        n, total = tonumber(n), tonumber(total)
        if n and total and total > 0 and total <= 99 and n <= total and #key <= 16 then
            out[key] = { n = n, total = total, finished = fin == "!" }
        end
    end
    return out
end

local lastSent, lastText = -1000, nil
function Att.Send(force)
    local C = Comp()
    if not (C and C.StepSummary) or not Guild.InGuild() then return false end
    if Guild.Setting and Guild.Setting("shareProfile") == false then return false end
    local ok, text = pcall(C.StepSummary)
    if not ok or type(text) ~= "string" or text == "" then return false end
    text = text:sub(1, MAX_LEN)
    if not force and text == lastText and Clock() - lastSent < 1800 then return false end
    lastSent, lastText = Clock(), text
    -- eigener Stand auch in der eigenen Liste
    local me = Guild.SelfKey and Guild.SelfKey()
    if me then
        local rec = Guild.DB().members[me] or {}
        Guild.DB().members[me] = rec
        rec.attune = Att.Parse(text)
        rec.attuneStamp = Now()
    end
    return Share.Queue("Z|" .. text, "GUILD")
end

local pending = false
function Att.ScheduleSend()
    if pending then return end
    pending = true
    local wait = math.max(10, MIN_GAP - (Clock() - lastSent))
    Share.After(wait, function() pending = false; Att.Send() end)
end

Share.handlers["Z"] = function(key, body)
    local data = Att.Parse(body)
    if not next(data) then return end
    local rec = Guild.DB().members[key] or {}
    Guild.DB().members[key] = rec
    rec.attune = data
    rec.attuneStamp = Now()
    FW:Fire("GUILD_ATTUNE_CHANGED", key)
end

table.insert(Share.startHooks, function() Share.After(60 + math.random() * 30, function() Att.Send(true) end) end)
table.insert(Share.requestHooks, function() Share.After(14 + math.random() * 30, function() Att.Send(true) end) end)
table.insert(Share.sendAllHooks, function() Att.Send(true) end)
FW:On("CODEX_COMP_CHANGED", function() Att.ScheduleSend() end, Att)
