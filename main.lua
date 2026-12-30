-- If you're reading this, it means that you are interested in knowing how I (Lex_EN) coded this!

-- I will give some proper credits to the right people.
-- The permaban feature is pretty much just Charwaaa's permaban mod. (check her out)
-- The anti lag is inspired by the cholesterol mod. Credits to Ploxed.
-- The weapons list is taken from the "weapon pc limit" mod.

-- Special thanks to:
-- LuluFluffy
-- Skurk1
-- AZ
-- Midas480

local pbfile   = "permabans.txt"
local admf = "admins.txt"
local mgf = "managers.txt"
local rulesfile = "rules.txt"
local wpcfile = "gunlimit.txt"
local changenotesfile = "changenotes.txt"
local modVersionFile = "lastmodversion.txt"
local modVersion = "1.3.2"                                                                                      -- dont forget to change this you goober  // Lex_EN from the past
local PS, D = 10, "<color=#adadad>-----------------------------------</color>"
local pz = 8
local private = false
local bans, admins, managers, view, pg = {}, {}, {}, {}, {}
local sessionBans = {} 

---@type number
local wpc = 6
local antiLagEnabled = true
local last_build_states = {}
local lastcount     = {}
local lastmsg     = {}
local rainbowStates = {}
local melvins = {}
local melvinCooldowns = {}
local countdown = nil

local wpp = { -- the number next to the weapon is how many weapons it counts as, default is 1 for everything. change if you want
    ["PFB_EnergyShield [Server]"]        = 1,
    ["PFB_SmallEnergyShield [Server]"]   = 1,
    ["PFB_BombRack [Server]"]            = 1,
    ["PFB_Dispenser_LandMine [Server]"]  = 1,
    ["PFB_Dynamite [Server]"]            = 1,
    ["PFB_CannonTiny [Server]"]          = 1,
    ["PFB_CannonSmall [Server]"]         = 1, 
    ["PFB_ShortRangeSpray [Server]"]     = 1, 
    ["PFB_Shotgun [Server]"]             = 1,
    ["PFB_MiniGun [Server]"]             = 1,
    ["PFB_MiniGrenadeLauncher [Server]"] = 1,
    ["PFB_Cannon [Server]"]              = 1, 
    ["PFB_FlakCannon_Large [Server]"]    = 1,
    ["PFB_FlakCannon_Small [Server]"]    = 1,
    ["PFB_TankCannon [Server]"]          = 1,
    ["PFB_TankCannonSmall [Server]"]     = 1,
    ["PFB_GunpowderCannon [Server]"]     = 1,
    ["PFB_RocketLauncher [Server]"]      = 1,
    ["PFB_Flamethrower [Server]"]        = 1,
    ["PFB_SpaceBlasterTiny [Server]"]    = 1,
    ["PFB_SpaceBlaster [Server]"]        = 1,
    ["PFB_EMPBlaster [Server]"]          = 1,
    ["PFB_ShortRangeEMPBlaster [Server]"]        = 1,
    ["PFB_Dispenser_DepthCharge [Server]"]       = 1,
    ["PFB_Dispenser_SeaMine [Server]"]           = 1,
    ["PFB_Dispenser_Torpedos [Server]"]          = 1,
    ["PFB_Underwater_ProjectileWeapon [Server]"] = 1,
    ["PFB_Underwater_ExplosiveWeapon [Server]"]  = 1,
    ["PFB_EnergyBlade [Server]"]  = 1,
    ["PFB_EnergyBlade_Scythe [Server]"] = 1,
    ["PFB_EnergyBlade_Dagger [Server]"] = 1,
    ["PFB_Dispenser_Snowball [Server]"] = 1,
    ["PFB_Dispenser_Dice [Server]"] = 1,
    ["PFB_Dispenser_BeachBalls [Server]"] = 1,
    ["PFB_RocketPod [Server]"] = 1,
    ["PFB_RocketPad [Server]"] = 1,
}

local L = function(id, k, t)
    tm.playerUI.AddUILabel(id, k, t)
end

local B = function(id, k, t, f)
    tm.playerUI.AddUIButton(id, k, t, f, nil)
end

local function msg(id, text)
    tm.playerUI.SendChatMessage(id, text)
end

local function Trim(s)
    s = s or ""
    local first = s:find("%S")
    if not first then return "" end
    local last = #s - s:reverse():find("%S") + 1
    return s:sub(first, last)
end

local function SplitRules(text, separators)
    local rules = {}
    local start = 1
    while start <= #text do
        local separator = text:find(separators, start)
        local rule = Trim(text:sub(start, separator and separator - 1 or #text))
        if rule ~= "" then rules[#rules + 1] = rule end
        if not separator then break end
        start = separator + 1
    end
    return rules
end

local function GetRulePages()
    local ok, rules = pcall(tm.os.ReadAllText_Dynamic, rulesfile)
    if not ok then rules = "" end
    local lines = SplitRules(rules or "", "[|\r\n]")
    for i, rule in ipairs(lines) do
        lines[i] = tostring(i) .. ". " .. rule
    end

    local text = table.concat(lines, "\n")
    local pages, start = {}, 1
    while start <= #text do
        local last = math.min(start + 549, #text)
        if last < #text then
            local newline, nextNewline = nil, text:find("\n", start, true)
            while nextNewline and nextNewline <= last do
                newline = nextNewline
                nextNewline = text:find("\n", nextNewline + 1, true)
            end
            if newline then last = newline end
            while last > start do
                local nextByte = text:byte(last + 1)
                if not nextByte or nextByte < 128 or nextByte > 191 then break end
                last = last - 1
            end
        end
        pages[#pages + 1] = text:sub(start, last)
        start = last + 1
    end
    return pages
end

local function FormatRulesPage(pages, page, showNextPage)
    local title = #pages > 1 and ("Rules (" .. page .. "/" .. #pages .. "):") or "Rules:"
    local nextPage = showNextPage and page < #pages and ("\nUse ?rules " .. (page + 1) .. " for more.") or ""
    return "<b>" .. title .. "</b>\n<noparse>" .. pages[page] .. "</noparse>" .. nextPage
end

local function GetChangeNotes()
    local ok, notes = pcall(tm.os.ReadAllText_Static, changenotesfile)

    if not ok or type(notes) ~= "string" then
        return nil 
    end
    return Trim(notes)
end

local function HasModUpdated()
    local ok, previousVersion = pcall(tm.os.ReadAllText_Dynamic, modVersionFile)
    local updated = not ok or Trim(previousVersion) ~= modVersion
    pcall(tm.os.WriteAllText_Dynamic, modVersionFile, modVersion)
    return updated
end

local function finite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end


local windSpeed, windX, windZ

local function InitWind()
    if windSpeed ~= nil then
        return
    end

    local wind = tm.world.GetWindVelocityAtPosition(tm.vector3.Create(0, 0, 0))
    ---@cast wind ModVector3
    windSpeed = math.sqrt(wind.x * wind.x + wind.z * wind.z)
    if windSpeed > 0 then
        windX, windZ = wind.x / windSpeed, wind.z / windSpeed
    else
        windX, windZ = 0, 1
    end
end

local function ApplyWind()
    tm.world.SetGlobalWind(tm.vector3.Create(windX * windSpeed, 0, windZ * windSpeed))
end


local function LoadIdNameFile(path)
    local map = {}

    for l in string.gmatch(tm.os.ReadAllText_Dynamic(path) or "", "[^\r\n]+") do
        local i, n = l:match("([^|]+)|(.+)")

        if i and n then
            map[i] = n
        end
    end

    return map
end

local function sleep(n)
    local t = os.clock()
    while os.clock() - t <= n do end
end

local function SaveIdNameFile(path, map)
    local o = ""

    for i, n in pairs(map) do
        o = o .. i .. "|" .. n .. "\n"
    end

    tm.os.WriteAllText_Dynamic(path, o)
end

local function LoadBans()
    bans = LoadIdNameFile(pbfile)
end

local function SaveBans()
    SaveIdNameFile(pbfile, bans)
end

local function LoadAdmins()
    admins = LoadIdNameFile(admf)
end

local function LoadManagers()
    managers = LoadIdNameFile(mgf)
end

local function SaveManagers()
    SaveIdNameFile(mgf, managers)
end

local function SaveAdmins()
    SaveIdNameFile(admf, admins)
end

local function LoadGunLimit()
    local ok, saved = pcall(tm.os.ReadAllText_Dynamic, wpcfile)
    if ok then
        local limit = tonumber(saved or "")
        if limit and finite(limit) and limit >= 0 then
            wpc = limit
        end
    end
end


local function GetPlayerRecord(playerId)
    for _, p in ipairs(tm.players.CurrentPlayers()) do
        if p.playerId == playerId then
            return p
        end
    end

    return nil
end

local function ResolveTarget(argStr)
    argStr = Trim(argStr)

    if argStr == "" then
        return nil
    end

    if argStr:lower() == "skuh" or argStr:lower() == "john" then
        argStr = "skurk1"
    end

    if argStr:lower() == "sil" then
        argStr = "mister x"
    end

    if argStr:lower() == "gay" then
        argStr = "DAJo"
    end

    if argStr:lower() == "ass" then
        argStr = "AZ"
    end

    if argStr:lower() == "vehicle identification number" then
        argStr = "Vinent45"
    end

    local asNumber = tonumber(argStr)
    local players = tm.players.CurrentPlayers()

    if asNumber then
        for _, p in ipairs(players) do
            if p.playerId == asNumber then
                return p
            end
        end

        return nil
    end

    local lower = argStr:lower()
    local exact, partial, partialCount = nil, nil, 0

    for _, p in ipairs(players) do
        local nameLower = p.playerName:lower()

        if nameLower == lower then
            exact = p
        elseif nameLower:find(lower, 1, true) then
            partial = p
            partialCount = partialCount + 1
        end
    end

    if exact then
        return exact
    end

    if partialCount == 1 then
        return partial
    end
    return nil
end

local function IsAdmin(profileId)
    return admins[tostring(profileId)] ~= nil
end

local function IsManager(profileId)
    return managers[tostring(profileId)] ~= nil
end

local function CanHost(playerId)
    if playerId == 0 then
        return true
    end

    local rec = GetPlayerRecord(playerId)

    if rec == nil then
        return false
    end

    if not rec then
        return rec.playerProfileId == "61e03441f602a980a749919f" or IsManager(rec.playerProfileId)
    end

    return IsManager(rec.playerProfileId)
end

local function CanModerate(playerId)
    if playerId == 0 then
        return true
    end

    local rec = GetPlayerRecord(playerId)

    if not rec then
        return false
    end

    return rec.playerProfileId == "61e03441f602a980a749919f" or IsManager(rec.playerProfileId) or IsAdmin(rec.playerProfileId)
end

-- UI
local RenderUI
local RenderAllUI
local pb

local function Next(id, t, p, div)
    if t < 2 then
        return
    end

    if div then
        L(id, "pb_pd", D)
    end

    B(id, "pb_next", "Next Page", function()
        pg[id] = p % t + 1
        RenderUI(id)
    end)
end

local function Info(id, n)
    local t = math.max(1, math.ceil(n / PS))
    local p = pg[id] or 1

    if p > t then
        p = 1
    end

    pg[id] = p

    return t, p, t > 1 and " (Page " .. p .. "/" .. t .. ")" or ""
end

local function privateon()
    privateNames = {}
    for _, player in ipairs(tm.players.CurrentPlayers()) do
        privateNames[player.playerName] = true
    end

    private = true
    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Server is now <color=red>private</color>. (Lex_EN's Admin Mod)")
end

local function DrawPermabanSection(id)
    if not tm.players.IsPlayerAdministrator(id) then
        return
    end

    local ps = tm.players.CurrentPlayers()

    if view[id] then
        local list = {}

        for i, n in pairs(bans) do
            list[#list + 1] = { i, n }
        end

        table.sort(list, function(x, y)
            return x[2]:lower() < y[2]:lower()
        end)

        local t, p, s = Info(id, #list)

        L(id, "pb_t", "Banned Players" .. s)

        B(id, "pb_back", "<< Back", function()
            view[id] = nil
            pg[id] = 1
            RenderUI(id)
        end)

        if #list == 0 then
            L(id, "pb_e", "You don't have anyone banned right now!")
        end

        for k = (p - 1) * PS + 1, math.min(p * PS, #list) do
            local i, n = list[k][1], list[k][2]

            B(id, "pb_u" .. i, n, function()
                bans[i] = nil
                SaveBans()
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<noparse>" .. n .. "</noparse><b> was unbanned! (Lex_EN's Admin Mod)")
                RenderAllUI()
            end)
        end

        Next(id, t, p, true)

    else

        local ts = {}

        for _, x in ipairs(ps) do
            if x.playerId ~= id then
                ts[#ts + 1] = x
            end
        end

        local t, p, s = Info(id, #ts)

        L(id, "pb_h", "<b>CLICK TO <color=red>PERMABAN</color>:</b>" .. s)

        if #ts == 0 then
            L(id, "pb_n", "(No other players)")
        end

        for k = (p - 1) * PS + 1, math.min(p * PS, #ts) do
            local x = ts[k]

            B(id, "pb_k" .. x.playerId, x.playerName, function()
                pb(x)
            end)
        end

        Next(id, t, p, false)

        L(id, "pb_d2", D)

        B(id, "pb_v", "<b>View Permabanned People</b>", function()
            view[id] = true
            pg[id] = 1
            RenderUI(id)
        end)
    end
end


RenderUI = function(id)
    tm.playerUI.ClearUI(id)
    DrawPermabanSection(id)
end

RenderAllUI = function()
    for _, p in ipairs(tm.players.CurrentPlayers()) do
        RenderUI(p.playerId)
    end
end


pb = function(target)
    

    if IsAdmin(target.playerProfileId) or IsManager(target.playerProfileId) or target.playerId == 0 then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
            "<noparse>" .. target.playerName ..
            "</noparse><b> is an <color=green>admin</color> and cannot be permabanned! (Lex_EN's Admin Mod)"
        )
        return
    end

    if target.playerProfileId == "61e03441f602a980a749919f" then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>You cannot permaban the creator of the mod bro (Lex_EN's Admin Mod)")
        return
    end

    bans[target.playerProfileId] = target.playerName
    SaveBans()

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
        "<b><color=red>PERMABANNED</color></b><noparse> " .. target.playerName ..
        "</noparse><b>! (Lex_EN's Admin Mod. Credits to ★☆ Charwaaa ☆★)"
    )

    tm.players.Kick(target.playerId, "You are permanently banned from this server. (Lex_EN's Admin Mod)")

    RenderAllUI()
end

local function DoKick(target)

    if IsAdmin(target.playerProfileId) or IsManager(target.playerProfileId) or target.playerId == 0 then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
            "<noparse>" .. target.playerName ..
            "</noparse><b> is an <color=green>admin</color> and cannot be kicked! (Lex_EN's Admin Mod)"
        )
        return
    end

    if target.playerProfileId == "61e03441f602a980a749919f" then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>You cannot kick the creator of the mod bro (Lex_EN's Admin Mod)")
        return
    end

    tm.players.Kick(target.playerId, "You have been temporarily kicked from this server. (Lex_EN's Admin Mod)")

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
        "<b><color=red>Kicked</color></b><noparse> " .. target.playerName ..
        "</noparse><b>! (Lex_EN's Admin Mod)"
    )
end

local function DoBan(target)

    if IsAdmin(target.playerProfileId) or IsManager(target.playerProfileId) or target.playerId == 0 then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
            "<noparse>" .. target.playerName ..
            "</noparse><b> is an <color=green>admin</color> and cannot be banned! (Lex_EN's Admin Mod)"
        )
        return
    end

    if target.playerProfileId == "61e03441f602a980a749919f" then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>You cannot ban the creator of the mod bro (Lex_EN's Admin Mod)")
        return
    end

    sessionBans[target.playerProfileId] = target.playerName

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
        "<b><color=red>Banned</color></b><noparse> " .. target.playerName ..
        "</noparse><b>! (Lex_EN's Admin Mod)"
    )

    tm.players.Kick(target.playerId, "You have been banned from this server. (Lex_EN's Admin Mod)")
end


-- /list

local function HandleList(pageArg)
    local players = tm.players.CurrentPlayers()

    table.sort(players, function(a, b)
        return a.playerId < b.playerId
    end)

    if #players == 0 then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<color=red><b>No players connected. (Lex_EN's Admin Mod)")
        return
    end

    local totalPages = math.max(
        1,
        math.ceil(#players / pz)
    )

    local page = tonumber(pageArg) or 1

    if page < 1 then
        page = 1
    elseif page > totalPages then
        page = totalPages
    end

    local startIndex = (page - 1) * pz + 1
    local endIndex = math.min(
        page * pz,
        #players
    )

    local lines = {}

    for i = startIndex, endIndex do
        local player = players[i]

        lines[#lines + 1] =
            "</noparse><b>".. player.playerId .. ":<noparse> " .. player.playerName
    end

    local message = table.concat(lines, "\n")

    if totalPages > 1 then
        message =
            "Players (Page " ..
            page ..
            "/" ..
            totalPages ..
            "):\n" ..
            message
    else
        message = "<b><color=#60aace><size=25>Players:</size></color></b>\n" .. message
    end

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", message)
end


-- Chat commands


local function GetPlayerIdByName(name)
    for _, p in ipairs(tm.players.CurrentPlayers()) do
        if p.playerName == name then
            return p.playerId
        end
    end

    return nil
end

local function rainbowColor(h)
    local a = 2 * math.pi * h
    return 0.5 + 0.5 * math.sin(a),
        0.5 + 0.5 * math.sin(a + 2 * math.pi / 3),
        0.5 + 0.5 * math.sin(a + 4 * math.pi / 3)
end

local function rainbowTick(pid, state)
    local BLOCKS_PER_TICK = 5
    local STEP = 1 / 24
    state.counter = (state.counter or 0) + 1
    local offset = (state.counter * STEP) % 1.0

    local ok, structures = pcall(tm.players.GetPlayerStructures, pid)
    if not ok or not structures or #structures == 0 then return end

    local origin = structures[1]:GetPosition()
    local fwd = structures[1]:Forward()

    local list = {}
    local minD, maxD
    for _, structure in ipairs(structures) do
        for _, block in ipairs(structure:GetBlocks()) do
            local p = block:GetPosition()
            local d = (p.x - origin.x) * fwd.x + (p.y - origin.y) * fwd.y + (p.z - origin.z) * fwd.z
            list[#list + 1] = { block = block, d = d }
            if not minD or d < minD then minD = d end
            if not maxD or d > maxD then maxD = d end
        end
    end
    local n = #list
    if n == 0 then return end
    local range = maxD - minD

    if not state.cursor or state.cursor > n then state.cursor = 1 end

    for _ = 1, math.min(BLOCKS_PER_TICK, n) do
        local entry = list[state.cursor]
        local hue = offset
        if range > 1e-6 then hue = (offset + (entry.d - minD) / range) % 1.0 end
        local r, g, b = rainbowColor(hue)
        pcall(function()
            entry.block:SetPrimaryColor(r, g, b)
            entry.block:SetSecondaryColor(r, g, b)
        end)
        state.cursor = state.cursor % n + 1
    end
end

tm.playerUI.OnChatMessage.add(function(senderName, message)

    local fi = message and message:sub(1, 1)
    local fii = message and message:sub(1, 2)

    if fi ~= "?" and fi ~= "/" and fii ~= "--" then
        return
    end

    local separator = message:find("%s")
    local cmd = separator and message:sub(1, separator - 1) or message
    local rest = separator and message:sub(separator + 1) or ""

    cmd = cmd:lower()
    rest = Trim(rest)

    if cmd == "--help" then
        cmd = "?help"
    elseif cmd == "/help" then
        cmd = "?help"
    elseif fii == "--" then
        return
    elseif fi == "/" then
        return
    end
    
    local playerId = GetPlayerIdByName(senderName)

    if playerId == nil then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Could not identify command sender. (Lex_EN's Admin Mod)")
        return
    end

    local sender = GetPlayerRecord(playerId)

    -- /countdown

    if cmd == "?countdown" then
        local number = tonumber(rest)
        if not finite(number) or number < 1 or number > 20 or number % 1 ~= 0 then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Usage: ?countdown <number> (Lex_EN's Admin Mod)")
            return
        end
        if countdown then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You can't have multiple countowns at the same time. (Lex_EN's Admin Mod)")
            return
        end

        countdown = {nextNumber = number, nextTick = tm.os.GetRealtimeSinceStartup() + 1}
        return
    end


    -- /changenotes

    if cmd == "?changenotes" then
        local notes = GetChangeNotes()
        if notes == nil then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Could not read the change notes. (Lex_EN's Admin Mod)")
            return
        end
        if notes == "" then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>No change notes have been added yet. (Lex_EN's Admin Mod)")
            return
        end

        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Change notes:</b>\n" .. notes)
        return
    end


    -- /rules

    if cmd == "?rules" then
        local pages = GetRulePages()
        if #pages == 0 then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>No rules have been set. Use ?setrules to add them. (Lex_EN's Admin Mod)")
            return
        end

        ---@type number?
        local page = 1
        if rest ~= "" then
            page = tonumber(rest)
            if not page or not finite(page) or page % 1 ~= 0 or page < 1 or page > #pages then
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<color=red><b>Usage: ?rules [page] (1-" .. #pages .. ")")
                return
            end
        end
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", FormatRulesPage(pages, page, true))
        return
    end


    -- /setrules and /addrule

    if cmd == "?setrules" or cmd == "?addrule" then
        if not CanHost(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Only the host/managers can do that. (Lex_EN's Admin Mod)")
            return
        end

        if rest == "" then
            local usage = cmd == "?addrule" and "?addrule <rule>" or "?setrules rule 1 * rule 2 * ..."
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Usage: " .. usage .. " (Lex_EN's Admin Mod)")
            return
        end

        local text
        if cmd == "?addrule" then
            if rest:find("[|\r\n]") then
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Please provide one rule without | or line breaks. (Lex_EN's Admin Mod)")
                return
            end
            local ok, existing = pcall(tm.os.ReadAllText_Dynamic, rulesfile)
            if not ok then
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Could not read rules. Use ?setrules first. (Lex_EN's Admin Mod)")
                return
            end
            existing = Trim(existing)
            text = existing ~= "" and (existing .. "\n" .. rest) or rest
        else
            local rules = SplitRules(rest, "[*\r\n]")
            if #rules == 0 then
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Usage: ?setrules rule 1 * rule 2 * ... (Lex_EN's Admin Mod)")
                return
            end
            text = table.concat(rules, "\n")
        end

        local saved = pcall(tm.os.WriteAllText_Dynamic, rulesfile, text)
        if not saved then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Could not save rules. (Lex_EN's Admin Mod)")
            return
        end
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Rules updated. Use ?rules to see them. (Lex_EN's Admin Mod)")
        return
    end


    -- /admin

    if cmd == "?admin" then

        if not CanHost(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Only the host/managers can do that. (Lex_EN's Admin Mod)")
            return
        end

        local target = ResolveTarget(rest)

        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?admin <playerId/name>")
            return
        end
        
        if CanModerate(target.playerId) and not CanHost(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<noparse>" .. target.playerName .. 
            "</noparse><b> is already an <color=green>admin</color>. (Lex_EN's Admin Mod)")
            return
        end

        admins[tostring(target.playerProfileId)] = target.playerName
        SaveAdmins()

        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
            "<b>Made </b><noparse>" .. target.playerName ..
            "</noparse><b><color=green> admin! </color>(Lex_EN's Admin Mod)"
        )

        return
    end


    -- /revoke

    if cmd == "?revoke" then

        if not CanHost(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod",
            "<b><color=red>Only the host/managers can do that. (Lex_EN's Admin Mod)")
            return
        end

        local target = ResolveTarget(rest)

        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?revoke <playerId/name>")
            return
        end

        admins[tostring(target.playerProfileId)] = nil
        SaveAdmins()

        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
            "<b><color=red>REVOKED</color> admin from </b><noparse>" .. target.playerName ..
            "</noparse><b>! (Lex_EN's Admin Mod)"
        )

        return
    end


    -- /manager

    if cmd == "?manager" then

        if playerId ~= 0 and tm.players.GetPlayerProfileId(playerId) ~= "61e03441f602a980a749919f" then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Only the host can do that. (Lex_EN's Admin Mod)")
            return
        end

        local target = ResolveTarget(rest)

        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?manager [playerId/name]")
            return
        end

        managers[tostring(target.playerProfileId)] = target.playerName
        SaveManagers()

        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Made </b><noparse>" .. target.playerName .. "</noparse><b><color=#5C7CFF> manager</color>! Lex_EN's Admin Mod)")

        return
    end


    -- /unmanager

    if cmd == "?unmanager" then

        if playerId ~= 0 and tm.players.GetPlayerProfileId(playerId) ~= "61e03441f602a980a749919f" then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Only the host can do that. (Lex_EN's Admin Mod)")
            return
        end

        local target = ResolveTarget(rest)

        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?unmanager [playerId/name]")
            return
        end

        managers[tostring(target.playerProfileId)] = nil
        SaveManagers()

        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>REVOKED</color> <color=#5C7CFF>manager</color> from </b><noparse>"
        .. target.playerName .. "</noparse><b>! (Lex_EN's Admin Mod)")

        return
    end

    -- /ban

    if cmd == "?ban" then

        if not CanModerate(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
            return
        end

        local target = ResolveTarget(rest)

        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?ban <playerId/name>")
            return
        end

        DoBan(target)
        return
    end

    -- /kick

    if cmd == "?kick" then

        if not CanModerate(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
            return
        end

        local target = ResolveTarget(rest)

        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?kick <playerId/name>")
            return
        end

        DoKick(target)
        return
    end

    -- /permaban

    if cmd == "?pb" or cmd == "?permaban" then

        if not CanHost(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod",
            "<b><color=red>Only the host/managers can do that. (Lex_EN's Admin Mod)")
            return
        end

        local target = ResolveTarget(rest)

        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?pb <playerId/name>")
            return
        end

        pb(target)
        return
    end


    -- /comp

    if cmd == "?comp" then

        if not CanModerate(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
            return
        end

        local newComp = tonumber(rest)

        if not finite(newComp) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Usage: ?comp <number> (Lex_EN's Admin Mod)")
            return
        end

        if newComp < 0 then
            newComp = 0
        end

        if newComp == nil then
            return
        end

        tm.physics.SetBuildComplexity(newComp)

        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
            "<b>Complexity changed to " .. tostring(newComp) ..
            "! (Lex_EN's Admin Mod)"
        )

        return
    end


    -- /gunlimit

        if cmd == "?gunlimit" then

        if not CanModerate(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
            return
        end

        local newLimit = tonumber(rest)

        if not finite(newLimit) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Usage: ?gunlimit <number> (Lex_EN's Admin Mod)")
            return
        end

        if tonumber(newLimit) == nil then
            return
        end

        newLimit = math.max(0, newLimit)
        local saved = pcall(tm.os.WriteAllText_Dynamic, wpcfile, tostring(newLimit))
        if not saved then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Save error")
            return
        end
        wpc = newLimit


        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
            "<b>Gun limit changed to " .. tostring(wpc) ..
            "! (Lex_EN's Admin Mod)"
        )

        return
    end

    -- funny player size, for me but not for thee

    local playerScaleY
    local playerScaleX
    local playerScaleZ
    if cmd == "?w" or cmd == "?h" or cmd == "?l" then
    
        

        if tm.players.GetPlayerProfileId(playerId) ~= "610d85aa5d5a8e5890758532" and tm.players.GetPlayerProfileId(playerId) ~= "61e03441f602a980a749919f" then return end

        local scale = tonumber(rest)
        if not finite(scale) and tm.players.GetPlayerProfileId(playerId) ~= "61e03441f602a980a749919f" then return end

        if cmd == "?w" then
            playerScaleX = scale
        elseif cmd == "?h" then
            playerScaleY = scale
        elseif cmd == "?l" then
            playerScaleZ = scale
        end

        if playerScaleX == nil then playerScaleX = 1 end
        if playerScaleY == nil then playerScaleY = 1 end
        if playerScaleZ == nil then playerScaleZ = 1 end

        tm.players.GetPlayerTransform(playerId).SetScaleLocal(playerScaleX, playerScaleY, playerScaleZ)
    
    end

    -- /time

    if cmd == "?time" then

    if not CanModerate(playerId) then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
        return
    end

    local newTime = tonumber(rest)

    if rest:lower() == "day" then
        newTime = 50
    elseif rest:lower() == "sunset" then
        newTime = 80
    elseif rest:lower() == "night" then
        newTime = 0
    end
    

    if newTime == nil then
        return
    end

    newTime = math.max(0, math.min(100, newTime))

    tm.world.SetTimeOfDay(newTime)

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
        "<b>Time changed to " .. tostring(newTime) ..
        "! (Lex_EN's Admin Mod)"
    )

    return
end


-- /wind and /windrotation

if cmd == "?wind" or cmd == "?windrotation" then
    if not CanModerate(playerId) then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
        return
    end

    local value = tonumber(rest)
    if value == nil or not finite(value) or (cmd == "?wind" and (value < 0 or value > 3.4e38)) then
        local usage = cmd == "?wind" and "?wind <number>" or "?windrotation <degrees>"
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Usage: " .. usage .. " (Lex_EN's Admin Mod)")
        return
    end

    InitWind()
    if cmd == "?wind" then
        windSpeed = value
        ApplyWind()
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Wind speed changed to " .. tostring(windSpeed) .. "! (Lex_EN's Admin Mod)")
    else
        local degrees = value % 360
        local radians = math.rad(degrees)
        windX, windZ = math.sin(radians), math.cos(radians)
        ApplyWind()
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Wind direction changed to " .. tostring(degrees) .. " degrees! (Lex_EN's Admin Mod)")
    end
    return
end


-- /timeprogression

if cmd == "?timeprog" then

    if not CanModerate(playerId) then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
        return
    end

    local arg = rest:lower()
    local enabled

    if arg == "on" then
        enabled = true
    elseif arg == "off" then
        enabled = false
    else
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Usage: ?timeprog on/off (Lex_EN's Admin Mod)")
        return
    end

    tm.world.SetPausedTimeOfDay(not enabled)

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
        "<b>Time progression " .. (enabled and "enabled" or "disabled") ..
        "! (Lex_EN's Admin Mod)"
    )

    return
end


-- /rainbow

if cmd == "?rainbow" or cmd == "?rb" or cmd == "?gay" then
    if not CanModerate(playerId) then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
        return
    end

    if rest:lower() == "all" then
        local players = tm.players.CurrentPlayers()
        local enable = false
        for _, player in ipairs(players) do
            if not rainbowStates[player.playerId] then
                enable = true
                break
            end
        end
        for _, player in ipairs(players) do
            if enable then
                rainbowStates[player.playerId] = rainbowStates[player.playerId] or {}
            else
                rainbowStates[player.playerId] = nil
            end
        end
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Rainbow " .. (enable and "enabled for" or "disabled for") .. " everyone! (Lex_EN's Admin Mod)")
        return
    end

    local target = ResolveTarget(rest)
    if not target then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?rainbow <playerId/name/all> (Lex_EN's Admin Mod)")
        return
    end

    local enabled = rainbowStates[target.playerId] == nil
    if enabled then
        rainbowStates[target.playerId] = {}
    else
        rainbowStates[target.playerId] = nil
    end
    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Rainbow " .. (enabled and "enabled for " or "disabled for ") ..
        "</b><noparse>" .. target.playerName .. "</noparse><b>! (Lex_EN's Admin Mod)")
    return
end


-- /lag

if cmd == "?lag" then

    if not CanModerate(playerId) then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
        return
    end

    local arg = rest:lower()

    if arg == "on" then
        antiLagEnabled = true
    elseif arg == "off" then
        antiLagEnabled = false
    else
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Usage: ?lag on/off (Lex_EN's Admin Mod)")
        return
    end

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", 
        "<b>Anti lag " .. (antiLagEnabled and "enabled" or "disabled") ..
        "! (Lex_EN's Admin Mod)"
    )

    return
end


-- /clear

if cmd == "?clear" then
    if not CanModerate(playerId) then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
        return
    end

    local cleared = 0

    for _, p in ipairs(tm.players.CurrentPlayers()) do
        if not tm.players.GetPlayerIsInBuildMode(p.playerId) then
            for _, struct in ipairs(tm.players.GetPlayerStructures(p.playerId)) do
                local occupied = false

                for _, seatedPlayer in ipairs(tm.players.CurrentPlayers()) do
                    if tm.players.IsPlayerInSeat(seatedPlayer.playerId) then
                        local seatBlock = tm.players.GetPlayerSeatBlock(seatedPlayer.playerId)

                        if seatBlock then
                            for _, block in ipairs(struct:GetBlocks()) do
                                if block:Equals(seatBlock) then
                                    occupied = true
                                    break
                                end
                            end
                        end
                    end

                    if occupied then
                        break
                    end
                end

                if not occupied then
                    struct:Dispose()
                    cleared = cleared + 1
                end
            end
        end
    end

    local clearedMelvins = 0
    local remainingMelvins = {}
    for _, melvin in ipairs(melvins) do
        local ok, existed = pcall(function()
            if not melvin.Exists() then return false end
            tm.physics.DespawnObject(melvin)
            return true
        end)
        if ok and existed then
            clearedMelvins = clearedMelvins + 1
        elseif not ok then
            remainingMelvins[#remainingMelvins + 1] = melvin
        end
    end
    melvins = remainingMelvins

    local bldorblds
    if tonumber(cleared) == 1 then
        bldorblds = "build"
    else
        bldorblds = "builds"
    end

    local melvincountword
    if tonumber(clearedMelvins) == 1 then
        melvincountword = "Melvin"
    else
        melvincountword = "Melvins"
    end

    tm.physics.ClearAllSpawns()

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod",
       "<b>Cleared " .. tostring(cleared) ..
            " unoccupied ".. bldorblds ..
            (clearedMelvins > 0 and " and " .. tostring(clearedMelvins) .. " " .. melvincountword or "") ..
            "! (Lex_EN's Admin Mod)"
    )

    return
end


-- /del

if cmd == "?del" then
    if not CanModerate(playerId) then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
        return
    end

        local target = ResolveTarget(rest)

        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?del [playerId/name]")
            return
        end

        if CanModerate(target.playerId) and not CanHost(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<noparse>" .. target.playerName .. "</noparse><b> is an <color=green>admin</color> and cannot get deleted. (Lex_EN's Admin Mod)")
            return
        end

        if tm.players.GetPlayerIsInBuildMode(target.playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Not cool.</color> (Lex_EN's Admin Mod)")
            return
        end

        if target.playerId == 0 and playerId ~= 0 then 
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You can't delete the server owner's build. (Lex_EN's Admin Mod)")
            return
        end

        for _, structure in ipairs(tm.players.GetPlayerStructures(target.playerId)) do
            structure:Dispose()
        end

        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod",
            "<b><color=red>DELETED</color></b><noparse> " .. target.playerName ..
            "</noparse><b>'s build! (Lex_EN's Admin Mod)"
        )


    return
end


-- /melvin

if cmd == "?melvin" then
    local cooldownKey = sender and sender.playerProfileId or tostring(playerId)
    if rest:lower() == "all" then
        if not CanModerate(playerId) then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
            return
        end

        local spawnedCount = 0
        local players = tm.players.CurrentPlayers()
        for _, player in ipairs(players) do
            local ok, spawned = pcall(function()
                local position = tm.players.GetPlayerTransform(player.playerId).GetPositionWorld()
                local spawnPosition = tm.vector3.Create(position.x, position.y + 5, position.z)
                if not spawnPosition then return nil end
                return tm.physics.SpawnObject(spawnPosition, "PFB_Birdo_Medium")
            end)
            if ok and spawned then
                spawnedCount = spawnedCount + 1
                melvins[#melvins + 1] = spawned
                pcall(function()
                    local transform = spawned.GetTransform()
                    local scale = transform.GetScale()
                    transform.SetScale(scale.x * 2.5, scale.y * 2, scale.z * 2.5)
                end)
            end
        end

        if spawnedCount == 0 then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Melvin unfortunately died")
        else
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=#e54d46>Spawned " .. spawnedCount .. " Melvin(s) for " .. #players .. " player(s).")
        end
        return
    end

        if not CanModerate(playerId) then
        local lastSpawn = melvinCooldowns[cooldownKey]
        if lastSpawn then
            local remaining = 15 - (tm.os.GetRealtimeSinceStartup() - lastSpawn)
            if remaining > 0 then
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Please wait " .. math.ceil(remaining) .. " seconds before spawning Melvin again. (Lex_EN's Admin Mod)")
                return
            end
        end
    end

    local spawnPlayerId = playerId
        if rest ~= "" and CanModerate(playerId) then
        local target = ResolveTarget(rest)
        if not target then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?melvin [playerId/name/all] (Lex_EN's Admin Mod)")
            return
        end
        spawnPlayerId = target.playerId
    end

    local ok, spawned = pcall(function()
        local position = tm.players.GetPlayerTransform(spawnPlayerId).GetPositionWorld()
        local spawnPosition = tm.vector3.Create(position.x, position.y + 5, position.z)
        if not spawnPosition then return nil end
        return tm.physics.SpawnObject(spawnPosition, "PFB_Birdo_Medium")
    end)

    if not ok or not spawned then
        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Melvin unfortunately died")
        return
    end

    melvins[#melvins + 1] = spawned
    if not CanModerate(playerId) then
        melvinCooldowns[cooldownKey] = tm.os.GetRealtimeSinceStartup()
    end

    local scaled = pcall(function()
        local transform = spawned.GetTransform()
        local scale = transform.GetScale()
        transform.SetScale(scale.x * 2.5, scale.y * 2, scale.z * 2.5)
    end)

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=#e54d46>Melvin.")
    return
end


-- /tp

if cmd == "?tp" then
       local ok, err = pcall(function()
           local target = ResolveTarget(rest)
            if not target then
               tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Player not found. Usage: ?tp [playerId/name]")
               return
           end

           if target.playerId == playerId then
               tm.playerUI.SendChatMessage("Lex_EN's Admin Mod",
                   "<b><color=red>You can't teleport to yourself. (Lex_EN's Admin Mod)")
               return
           end
           
           local pos = tm.players.GetPlayerTransform(target.playerId).GetPositionWorld()
           local seated = tm.players.IsPlayerInSeat(playerId)

           if not seated then
               for _, structure in ipairs(tm.players.GetPlayerStructures(playerId)) do
                   structure:Dispose()
               end
           end
           local spawnId = "lex_admin_tp_" .. tostring(playerId)
           local destination = tm.vector3.Create(pos.x + 5, pos.y + 3, pos.z)
           local rotation = tm.vector3.Create(0, 0, 0)

           for slot = 0, 7 do
               tm.players.SetSpawnPoint(slot, spawnId, destination, rotation)
           end
           if playerId < 0 or playerId > 7 then
               tm.players.SetSpawnPoint(playerId, spawnId, destination, rotation)
           end
           tm.players.TeleportPlayerToSpawnPoint(playerId, spawnId, seated)

            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod",
               "<b><color=purple>Teleported </color><noparse>" .. (sender and sender.playerName or senderName) ..
               "</noparse> to <noparse>" .. target.playerName ..
               "</noparse>! (Lex_EN's Admin Mod)"
           )
       end)

        if not ok then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "tp error: <noparse>" .. tostring(err) .. "</noparse>")
        end

        return
    end

-- /private

    if cmd == "?private" then
        if playerId ~= 0 then
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>You don't have permission for that. (Lex_EN's Admin Mod)")
            return
        end

        local arg = rest:lower()

        if arg == "" then
            if private == false then
                privateon()
            else
                private = false
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Server is now <color=green>public</color>. (Lex_EN's Admin Mod)")
            end
        elseif arg == "off" then
            private = false
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b>Server is now <color=green>public</color>. (Lex_EN's Admin Mod)")
        elseif arg == "on" then
            privateon()
        else
            tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>Usage: ?private on/off (Lex_EN's Admin Mod)")
        end

        return
    end

-- /help

if cmd == "?help" then
    local msg = "<b><color=#def6ff>Commands:</color></b> target = name/ID from ?list\n" ..
        "<b>?rules</b> [page] - rules\n" ..
        "<b>?changenotes</b> - mod updates\n" ..
        "<b>?list</b> [page] - show player IDs\n" ..
        "?countdown 1-20 - countdown\n" ..
        "<b>?tp</b> [target] - teleport\n"

        if CanModerate(playerId) then
        msg = msg ..
            "<b>?melvin</b> [target/all] - Melvin.\n" ..
            "<b>?kick</b> [target] - kick, they can rejoin\n" ..
            "<b>?ban</b> [target] - ban, like normal kick\n" ..
            "<b>?comp</b> [number] - change comp\n" ..
            "<b>?gunlimit</b> [number] - change weapon limit\n" ..
            "<b>?time</b> 0-100\n" ..
            "<b>?wind</b> [speed] - wind speed\n" ..
            "<b>?windrotation</b> 0-360 - 0 north, 90 east\n" ..
            "<b>?timeprog</b> on/off - time progression\n" ..
            "<b>?rainbow</b> [target] - toggle rainbow\n" ..
            "<b>?lag</b> on/off - anti lag\n" ..
            "<b>?clear</b> - clear builds\n" ..
            "<b>?del</b> [target] - delete build\n"
    else
        msg = msg .. "<b>?melvin</b> - Melvin.\n"
    end

    if CanHost(playerId) then
        msg = msg ..
            "<b>?setrules/?addrule</b> - set/add (* splits)\n" ..
            "<b>?pb</b> [target] - ban, saves across servers\n" ..
            "<b>?admin/?revoke</b> [target] - grant/revoke admin\n"
    end

    if playerId == 0 then
        msg = msg ..
            "<b>?manager/?unmanager</b> [target] - grant/revoke manager\n" ..
            "<b>?private</b> on/off - restrict joining\n"
    end

    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", msg)
    return
end


    -- /list

    if cmd == "?list" then
        HandleList(rest)
        return
    end

end)

-- auto ban for permabans

local function Check(pl)
    if pl.playerProfileId == "61e03441f602a980a749919f" then
        return
    end

    LoadBans()

    local n = bans[pl.playerProfileId]

    if n then
        if n ~= pl.playerName then
            bans[pl.playerProfileId] = pl.playerName
            SaveBans()
        end

        tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=red>DENIED</color></b><noparse> " .. pl.playerName .. "</noparse></color><b> (Lex_EN's Admin Mod)")
        tm.players.Kick(pl.playerId, "You are permanently banned from this server. (Lex_EN's Admin Mod)")
        return
    end

    local sessionName = sessionBans[pl.playerProfileId]

    if sessionName then
        tm.players.Kick(pl.playerId, "You are permanently banned from this server. (Lex_EN's Admin Mod)")
        return
    end
end

local modUpdateDetected = HasModUpdated()

LoadBans()
LoadAdmins()
LoadManagers()
LoadGunLimit()

admins["61e03441f602a980a749919f"] = "Admin"
SaveAdmins()

tm.players.OnPlayerJoined.add(function(pl)

    if private and not privateNames[pl.playerName] then
        tm.players.Kick(pl.playerId, "This server is private. (Lex_EN's Admin Mod)")
        return
    end

    local pages = GetRulePages()
    for page = 1, #pages do
        tm.playerUI.SendChatMessageToPlayer(pl.playerId, "Lex_EN's Admin Mod", FormatRulesPage(pages, page, false))
    end

    tm.playerUI.ShowIntrusiveMessageForPlayer(pl.playerId, "Lex_EN's Admin Mod",
    "<size=22>Lex_EN's Admin Mod is active. <color=green>Type <b>?rules</b> in chat for rules and <b>?help</b> for commands.", 10)
    Check(pl)
    RenderAllUI()
end)

tm.players.OnPlayerLeft.add(function(pl)
    view[pl.playerId] = nil
    pg[pl.playerId] = nil
    rainbowStates[pl.playerId] = nil
    RenderAllUI()
end)

for _, pl in ipairs(tm.players.CurrentPlayers()) do Check(pl) end

RenderAllUI()


-- Lag prevention

local cleanUpTime = 0

function CleanUp()
    local time = math.floor(tm.os.GetTime())

    if time > cleanUpTime then
        cleanUpTime = time + 60

        local players = tm.players.CurrentPlayers()
        
        tm.playerUI.AddSubtleMessageForAllPlayers("Lex_EN's Admin Mod", "<b><color=green>Cleared lag", 3)

        for _, p in pairs(players) do
            if not tm.players.GetPlayerIsInBuildMode(p["playerId"]) then

                for i, struct in pairs(tm.players.GetPlayerStructures(p["playerId"])) do
                    local hasSeat = false
                    local hasCamera = false

                    for i2, structBlock in pairs(struct.GetBlocks()) do

                        if 
                        string.match(structBlock.GetName(),"PFB_CameraDroneBlock", 1)
                        then
                            hasCamera = true
                        end

                        if structBlock.IsPlayerSeatBlock() then
                            hasSeat = true
                        end
                    end

                    if not hasSeat and not hasCamera then
                        struct.Dispose()
                    end
                end
            end
        end
    end
end


-- Weapon limit enforcement

local function countWeapon(playerId)
    local structures = tm.players.GetPlayerStructures(playerId)
    local total = 0
    for _, structure in ipairs(structures) do
        for _, block in ipairs(structure:GetBlocks()) do
            local pc = wpp[block:GetName()]
            if pc then total = total + pc end
        end
    end
    return total
end


local function countWeaponInBuild(playerId)
    local total = 0
    local inBuildStructures = tm.players.GetPlayerStructuresInBuild and tm.players.GetPlayerStructuresInBuild(playerId)
    if not inBuildStructures then return 0 end

    for _, structure in ipairs(inBuildStructures) do
        local blocks = structure and structure.GetBlocks and structure.GetBlocks()
        if blocks then
            for _, block in ipairs(blocks) do
                local name = block and block.GetName and block.GetName()
                if name then
                    local pc = wpp[name]
                    if pc then total = total + pc end
                end
            end
        end
    end
    return total
end


local function checkWeaponEnforcement()
    local players = tm.players.CurrentPlayers()
    if not players or #players == 0 then return end

    for _, player in ipairs(players) do
        local pid = player.playerId

        if CanModerate(pid) then
            last_build_states[pid] = tm.players.GetPlayerIsInBuildMode(pid)
        elseif not tm.players.GetPlayerIsInBuildMode(pid) then
            tm.players.SetBuilderEnabled(pid, true)

            local weapon = countWeapon(pid)

            if weapon > wpc and not tm.players.GetPlayerIsInBuildMode(pid) then
                tm.playerUI.ShowIntrusiveMessageForPlayer(
                    pid,
                    "<b><color=red>Weapon limit", "<b>Remove some weapons. Weapon limit: <color=#20a0fd>" .. tostring(wpc) ..
                    "</color>, you have <color=red>" .. tostring(weapon) .. "</color>.", 7)

                for _, structure in ipairs(tm.players.GetPlayerStructures(pid)) do
                    structure:Dispose()
                end
            end

            last_build_states[pid] = tm.players.GetPlayerIsInBuildMode(pid)
        end
    end
end

local function watchBuildModeAndNotify()
    local players = tm.players.CurrentPlayers()
    if not players or #players == 0 then return end

    for _, player in ipairs(players) do
        local pid = player.playerId
        local inBuild = tm.players.GetPlayerIsInBuildMode(pid)
        local wasInBuild = last_build_states[pid] or false

        if inBuild and not wasInBuild then
            local pc = countWeaponInBuild(pid)
            lastcount[pid] = pc
            lastmsg[pid] = tm.os.GetTime()
        elseif inBuild then
            local pc = countWeaponInBuild(pid)
            if pc ~= (lastcount[pid] or -1) and (tm.os.GetTime() - (lastmsg[pid] or 0)) > 0.75 then
                lastcount[pid] = pc
                lastmsg[pid] = tm.os.GetTime()
            end
        end

        last_build_states[pid] = inBuild
    end
end


-- Updates

-- technically belongs here lol
if modUpdateDetected then
    tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "<b><color=green>The mod got an update! Type ?changenotes to see what changed. (Lex_EN's Admin Mod)")
end

function update()
    if countdown then
        local now = tm.os.GetRealtimeSinceStartup()
        if now >= countdown.nextTick then
            if countdown.nextNumber > 0 then
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", tostring(countdown.nextNumber))
                countdown.nextNumber = countdown.nextNumber - 1
                countdown.nextTick = now + 1.5
            else
                tm.playerUI.SendChatMessage("Lex_EN's Admin Mod", "Go!")
                countdown = nil
            end
        end
    end
    if antiLagEnabled then
        CleanUp()
    end
    for pid, state in pairs(rainbowStates) do
        rainbowTick(pid, state)
    end
    checkWeaponEnforcement()
    watchBuildModeAndNotify()
end
