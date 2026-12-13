local cfg, L = SWZPrinter.Config, SWZPrinter.L

for _, n in ipairs({"Act", "Menu", "Op", "Hack", "Tablet", "Remote", "Log", "Hacked", "Graph"}) do util.AddNetworkString("SWZPrinter_" .. n) end

function SWZPrinter.Note(ply, ok, text)
    if DarkRP and DarkRP.notify then DarkRP.notify(ply, ok and 0 or 1, 4, text) else ply:ChatPrint(text) end
end
local note = SWZPrinter.Note

function SWZPrinter.Members(ent)
    local list, owner = {}, ent:Getowning_ent()
    if IsValid(owner) then list[1] = owner end
    for _, p in ipairs(player.GetAll()) do
        if p ~= owner and ent:IsCoOwner(p) then list[#list + 1] = p end
    end
    return list
end

function SWZPrinter.Alert(ent, text)
    for _, p in ipairs(SWZPrinter.Members(ent)) do note(p, false, text) end
end

local LOG_MAX = 14
function SWZPrinter.Log(ent, good, text)
    ent.log = ent.log or {}
    table.insert(ent.log, 1, {good = good, text = os.date("%H:%M") .. "   " .. text})
    ent.log[LOG_MAX + 1] = nil
end

local SPOTS = {{0, 0}, {0.8, 0.8}, {0.8, -0.8}, {-0.8, 0.8}, {-0.8, -0.8}}
local function canSee(ply, ent)
    local center, half = ent:OBBCenter(), (ent:OBBMaxs() - ent:OBBMins()) / 2
    for _, p in ipairs(SPOTS) do
        local spot = ent:LocalToWorld(center + Vector(half.x * p[1], half.y * p[2], half.z + 0.5))
        if not util.TraceLine({start = ply:EyePos(), endpos = spot, filter = {ply, ent}}).Hit then return true end
    end
    return false
end

function SWZPrinter.CanAct(ply, ent)
    if not (IsValid(ent) and ent.IsSWZPrinter and ply:Alive()) then return false end
    if ply:EyePos():Distance(ent:GetPos()) > cfg.Distance.Use * 1.5 then return false end
    if (ply.nextPrinterAct or 0) > CurTime() then return false end
    ply.nextPrinterAct = CurTime() + cfg.ActionCooldown
    if not canSee(ply, ent) then return false end
    ent.lastUse = CurTime()
    return true
end

local function isManager(ply, ent)
    return ent:Getowning_ent() == ply or (cfg.AdminBypass and ply:IsAdmin())
end

local function trusted(ply, ent)
    return ent:HasControl(ply) or (ent.codeOk and ent.codeOk[ply:SteamID64()]) or false
end

local canHack = SWZPrinter.CanHack

function SWZPrinter.OpenMenu(ply, ent)
    local locked, known = ent:GetLocked(), trusted(ply, ent)
    local hackable = canHack() and not known
    if not known and not locked and not hackable then return note(ply, false, L.OwnerOnly) end
    net.Start("SWZPrinter_Menu")
    net.WriteEntity(ent)
    net.WriteBool(isManager(ply, ent))
    net.WriteBool(known and not locked)
    net.WriteBool(hackable)
    net.WriteBool(ent.pin ~= nil)
    net.Send(ply)
end

local function lock(ent)
    ent.codeOk, ent.hacked = {}, {}
    ent:SetLocked(true)
end

function SWZPrinter.AutoLock(ent)
    if cfg.Pin.AutoLock <= 0 or not ent.pin or ent:GetLocked() then return end
    if CurTime() - (ent.lastUse or 0) < cfg.Pin.AutoLock then return end
    local hacked = ent.hacked
    lock(ent)
    ent.hacked = hacked
end

function SWZPrinter.ToggleLock(ply, ent)
    if ent:GetLocked() then return SWZPrinter.OpenMenu(ply, ent) end
    if not ent.pin then
        if not isManager(ply, ent) then return note(ply, false, L.OwnerOnly) end
        note(ply, false, L.LockNoPin)
        return SWZPrinter.OpenMenu(ply, ent)
    end
    if not trusted(ply, ent) then return note(ply, false, L.OwnerOnly) end
    lock(ent)
    note(ply, true, L.LockDone)
end

function SWZPrinter.Gate(ply, ent, ownerOnly, isWithdraw)
    if not ent:GetLocked() and trusted(ply, ent) then return true end
    if not ownerOnly and ent.hacked and (ent.hacked[ply:SteamID64()] or 0) > CurTime() then return true end
    if ent:GetLocked() then SWZPrinter.OpenMenu(ply, ent) return false end
    if ownerOnly then note(ply, false, L.OwnerOnly) return false end
    if isWithdraw and canHack() then SWZPrinter.OpenMenu(ply, ent) return false end
    return true
end

local OP = {}

OP[1] = function(ply, ent)
    local pin = net.ReadString()
    if not isManager(ply, ent) then return note(ply, false, L.OwnerOnly) end
    if pin ~= "" and not string.match(pin, "^%d%d%d%d$") then return note(ply, false, L.PinFormat) end
    ent.pin = pin ~= "" and pin or nil
    if ent.pin then lock(ent) else ent:SetLocked(false) end
    note(ply, true, ent.pin and L.PinSet or L.PinRemoved)
end

OP[2] = function(ply, ent)
    local pin = net.ReadString()
    if not ent.pin or not ent:GetLocked() then return end
    if (ply.swzPinBlocked or 0) > CurTime() then
        return note(ply, false, string.format(L.PinBlocked, math.ceil(ply.swzPinBlocked - CurTime())))
    end
    if pin == ent.pin then
        ply.swzPinFails = 0
        ent.codeOk = ent.codeOk or {}
        ent.codeOk[ply:SteamID64()] = true
        ent:SetLocked(false)
        return note(ply, true, L.PinOk)
    end
    ply.swzPinFails = (ply.swzPinFails or 0) + 1
    if ply.swzPinFails >= cfg.Pin.MaxTries then
        ply.swzPinFails, ply.swzPinBlocked = 0, CurTime() + cfg.Pin.BlockTime
    end
    note(ply, false, L.PinWrong)
    SWZPrinter.OpenMenu(ply, ent)
end

OP[3] = function(ply, ent)
    if not canHack() or trusted(ply, ent) then return end
    if (ply.swzNextHack or 0) > CurTime() then
        return note(ply, false, string.format(L.HackWait, math.ceil(ply.swzNextHack - CurTime())))
    end
    local h = cfg.Hack
    local seq = {}
    for i = 1, ent:HackLength() do seq[i] = math.random(1, 9) end
    local showTime, answerTime = #seq * h.ShowTime, SWZPrinter.AnswerTime(#seq)
    ply.swzNextHack = CurTime() + showTime + answerTime + h.Cooldown
    ply.swzHack = {ent = ent, seq = seq, from = CurTime() + showTime, till = CurTime() + showTime + answerTime + 2}
    ent:StartAlarm()
    if h.Alert then SWZPrinter.Alert(ent, string.format(L.HackAlert, ent:Cfg().name)) end
    net.Start("SWZPrinter_Hack")
    net.WriteEntity(ent)
    net.WriteUInt(#seq, 4)
    for _, v in ipairs(seq) do net.WriteUInt(v, 4) end
    net.Send(ply)
end

function SWZPrinter.SetHacked(ply, ent, seconds)
    ent.hacked = ent.hacked or {}
    ent.hacked[ply:SteamID64()] = CurTime() + seconds
    net.Start("SWZPrinter_Hacked")
    net.WriteEntity(ent)
    net.WriteFloat(seconds)
    net.Send(ply)
end

OP[4] = function(ply, ent)
    local hack = ply.swzHack
    ply.swzHack = nil
    if not hack or hack.ent ~= ent then return end
    local good = CurTime() >= hack.from and CurTime() <= hack.till
    for _, v in ipairs(hack.seq) do
        if net.ReadUInt(4) ~= v then good = false end
    end
    SWZPrinter.Log(ent, false, good and L.Log_hack or L.Log_hackfail)
    if not good then return note(ply, false, L.HackFail) end
    SWZPrinter.SetHacked(ply, ent, cfg.Hack.AccessTime)
    note(ply, true, string.format(L.HackOk, cfg.Hack.AccessTime))
end

local function coList(ent) return ent:GetCoOwners() == "" and {} or string.Explode(",", ent:GetCoOwners()) end

OP[5] = function(ply, ent)
    local target = net.ReadEntity()
    if not isManager(ply, ent) then return note(ply, false, L.OwnerOnly) end
    if not IsValid(target) or not target:IsPlayer() or target == ent:Getowning_ent() or ent:IsCoOwner(target) then return end
    local list = coList(ent)
    if #list >= math.min(cfg.CoOwners.Max, 20) then return note(ply, false, L.CoFull) end
    list[#list + 1] = target:SteamID64()
    ent:SetCoOwners(table.concat(list, ","))
    note(ply, true, string.format(L.CoAdded, target:Nick()))
    note(target, true, string.format(L.CoYouAdded, ent:Cfg().name, ply:Nick()))
end

OP[6] = function(ply, ent)
    local sid = net.ReadString()
    if not isManager(ply, ent) then return note(ply, false, L.OwnerOnly) end
    local left = {}
    for _, v in ipairs(coList(ent)) do if v ~= sid then left[#left + 1] = v end end
    ent:SetCoOwners(table.concat(left, ","))
    if ent.codeOk then ent.codeOk[sid] = nil end
    note(ply, true, L.CoRemoved)
end

OP[7] = function(ply, ent)
    local id = net.ReadUInt(6)
    local skin = cfg.Skins[id]
    if not ent:HasControl(ply) then return note(ply, false, L.OwnerOnly) end
    if not skin then return end
    if skin.groups and not table.HasValue(skin.groups, ply:GetUserGroup()) then return note(ply, false, L.SkinLocked) end
    ent:SetLook(id)
end

local function pay(ply, price)
    if not ply.addMoney then note(ply, false, L.NeedDarkRP) return false end
    if not ply:canAfford(price) then note(ply, false, string.format(L.NeedMoney, SWZPrinter.Money(price))) return false end
    ply:addMoney(-price)
    return true
end

local function buyUpgrade(ply, ent, name, value, price, doneText)
    if ent["Get" .. name](ent) == value then return end
    if not trusted(ply, ent) then return note(ply, false, L.OwnerOnly) end
    if not pay(ply, price) then return end
    ent["Set" .. name](ent, value)
    note(ply, true, doneText)
end

OP[8] = function(ply, ent)
    if cfg.Overheat.Enabled then buyUpgrade(ply, ent, "Cooler", true, cfg.Overheat.CoolerPrice, L.CoolerDone) end
end

OP[9] = function(ply, ent)
    if cfg.Tablet.Enabled then buyUpgrade(ply, ent, "Remote", true, cfg.Tablet.Price, string.format(L.RemoteDone, cfg.Tablet.Command)) end
end

local LEVELS = {"Speed", "Storage", "Battery", "Armor"}
OP[10] = function(ply, ent)
    local id = LEVELS[net.ReadUInt(3)]
    if not id or cfg.Upgrades[id] <= 0 then return end
    local name = id .. "Lv"
    local level = ent["Get" .. name](ent)
    local factor = cfg.Upgrades.Prices[level + 1]
    if factor then buyUpgrade(ply, ent, name, level + 1, math.Round(ent:Cfg().price * factor), string.format(L.UpgradeDone, L["Up_" .. id], level + 1)) end
end

OP[11] = function(ply, ent)
    if not cfg.Repair.Enabled or ent:GetHp() >= 100 then return end
    if not trusted(ply, ent) then return note(ply, false, L.OwnerOnly) end
    if ent:IsOnFire() then return note(ply, false, L.RepairFire) end
    if not pay(ply, ent:RepairCost()) then return end
    ent.damage = cfg.Health
    ent:SetHp(100)
    note(ply, true, L.RepairDone)
end

OP[12] = function(ply, ent)
    if not ent:HasControl(ply) then return end
    local log = ent.log or {}
    net.Start("SWZPrinter_Log")
    net.WriteEntity(ent)
    net.WriteUInt(#log, 4)
    for _, e in ipairs(log) do
        net.WriteBool(e.good)
        net.WriteString(e.text)
    end
    net.Send(ply)
end

OP[13] = function(ply, ent)
    if cfg.Alarm.Enabled and canHack() then buyUpgrade(ply, ent, "Alarm", true, cfg.Alarm.Price, L.AlarmDone) end
end

OP[14] = function(ply, ent)
    if not ent:HasControl(ply) then return end
    local hist = ent.hist or {}
    net.Start("SWZPrinter_Graph")
    net.WriteEntity(ent)
    net.WriteUInt(#hist, 6)
    for _, v in ipairs(hist) do net.WriteUInt(v, 32) end
    net.Send(ply)
end

net.Receive("SWZPrinter_Op", function(_, ply)
    local ent, op = net.ReadEntity(), net.ReadUInt(4)
    if not OP[op] or not SWZPrinter.CanAct(ply, ent) then return end
    if op > 4 and ent:GetLocked() then return SWZPrinter.OpenMenu(ply, ent) end
    OP[op](ply, ent)
end)

function SWZPrinter.Recharge(ply, list)
    local todo, total = {}, 0
    for _, ent in ipairs(list) do
        local missing = 100 - ent:GetBattery()
        if missing >= 1 then
            local cost = math.ceil(ent:Cfg().recharge * missing / 100)
            todo[#todo + 1] = {ent = ent, cost = cost}
            total = total + cost
        end
    end
    if #todo == 0 then return note(ply, false, L.BatteryAlreadyFull) end
    if not pay(ply, total) then return end
    for _, t in ipairs(todo) do
        t.ent:SetBattery(100)
        local member = t.ent:Getowning_ent() == ply or t.ent:IsCoOwner(ply)
        SWZPrinter.Log(t.ent, true, string.format(L.Log_recharge, member and ply:Nick() or L.Someone, SWZPrinter.Money(t.cost)))
    end
    note(ply, true, string.format(L.Recharged, SWZPrinter.Money(total)))
end

local function isLinked(ply, ent) return ent:GetRemote() and (ent:Getowning_ent() == ply or ent:IsCoOwner(ply)) end

local function linked(ply)
    local list = {}
    for _, e in ipairs(ents.FindByClass("swz_printer_*")) do
        if #list < 63 and isLinked(ply, e) then list[#list + 1] = e end
    end
    return list
end

local function sendTablet(ply, refresh)
    local list = linked(ply)
    if #list == 0 and not refresh then return note(ply, false, L.RemoteNeeded) end
    net.Start("SWZPrinter_Tablet")
    net.WriteBool(refresh)
    net.WriteUInt(#list, 6)
    for _, e in ipairs(list) do
        net.WriteUInt(e:EntIndex(), 13)
        net.WriteString(e.Tier)
        net.WriteUInt(e:GetMoney(), 32)
        net.WriteUInt(e:Max(), 32)
        net.WriteUInt(math.ceil(e:GetBattery()), 7)
        net.WriteUInt(math.Clamp(e:GetTemp(), 0, 1023), 10)
        net.WriteUInt(e:GetHp(), 7)
        net.WriteBool(e:IsRunning())
        net.WriteBool(e:IsBroken())
    end
    net.Send(ply)
end

net.Receive("SWZPrinter_Tablet", function(_, ply)
    if not cfg.Tablet.Enabled or (ply.swzNextTablet or 0) > CurTime() then return end
    ply.swzNextTablet = CurTime() + 1
    sendTablet(ply, net.ReadBool())
end)

net.Receive("SWZPrinter_Remote", function(_, ply)
    local index = net.ReadUInt(13)
    local ent = Entity(index)
    if not (cfg.Tablet.Enabled and cfg.Tablet.Recharge) or not ply:Alive() then return end
    if index ~= 0 and not (IsValid(ent) and ent.IsSWZPrinter and isLinked(ply, ent)) then return end
    if (ply.nextPrinterAct or 0) > CurTime() then return end
    ply.nextPrinterAct = CurTime() + cfg.ActionCooldown
    SWZPrinter.Recharge(ply, index == 0 and linked(ply) or {ent})
    sendTablet(ply, true)
end)

hook.Add("PlayerSay", "SWZPrinterTablet", function(ply, text)
    if cfg.Tablet.Enabled and string.lower(string.Trim(text)) == cfg.Tablet.Command then
        sendTablet(ply, false)
        return ""
    end
end)
