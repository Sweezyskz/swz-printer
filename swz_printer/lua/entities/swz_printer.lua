AddCSLuaFile()
include("swz_printer/sh_config.lua")

local cfg = SWZPrinter.Config
local L = SWZPrinter.L

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Printer"
ENT.Category = cfg.Category
ENT.Spawnable = false
ENT.IsSWZPrinter = true
ENT.Tier = cfg.Tiers[1].id

function ENT:SetupDataTables()
    self:NetworkVar("Entity", 0, "owning_ent")
    self:NetworkVar("Int", 0, "Money")
    self:NetworkVar("Int", 1, "Temp")
    self:NetworkVar("Float", 0, "Battery")
    self:NetworkVar("Bool", 0, "Power")
    self:NetworkVar("Int", 2, "Mode")
    self:NetworkVar("Int", 3, "Total")
    self:NetworkVar("Int", 4, "Hp")
    self:NetworkVar("Int", 5, "Look")
    self:NetworkVar("Bool", 1, "Locked")
    self:NetworkVar("Bool", 2, "Cooler")
    self:NetworkVar("Bool", 3, "Remote")
    self:NetworkVar("Bool", 4, "Owned")
    self:NetworkVar("Bool", 5, "Alarm")
    self:NetworkVar("Float", 2, "AlarmUntil")
    self:NetworkVar("Int", 6, "SpeedLv")
    self:NetworkVar("Int", 7, "StorageLv")
    self:NetworkVar("Int", 8, "BatteryLv")
    self:NetworkVar("Int", 9, "ArmorLv")
    self:NetworkVar("Float", 1, "BrokenUntil")
    self:NetworkVar("String", 0, "CoOwners")
end

function ENT:Cfg() return SWZPrinter.Tier[self.Tier] end

function ENT:Bonus(id) return self["Get" .. id .. "Lv"](self) * cfg.Upgrades[id] end
function ENT:Max() return math.floor(self:Cfg().max * (1 + self:Bonus("Storage"))) end
function ENT:Rate(mode) return self:Cfg().rate * mode.rate * (1 + self:Bonus("Speed")) end
function ENT:Drain(mode) return self:Cfg().drain * mode.drain * math.max(0.1, 1 - self:Bonus("Battery")) end

function ENT:RepairCost() return math.ceil(self:Cfg().price * cfg.Repair.Price * (100 - self:GetHp()) / 100) end

function ENT:HackLength() return math.Clamp(self:Cfg().hack or cfg.Hack.Length, 1, 15) end

function ENT:IsBroken() return self:GetBrokenUntil() > CurTime() end

function ENT:IsRunning()
    return self:GetPower() and self:GetBattery() > 0 and self:GetMoney() < self:Max() and not self:IsBroken()
end

function ENT:IsCoOwner(ply)
    return string.find("," .. self:GetCoOwners() .. ",", "," .. (ply:SteamID64() or "-") .. ",", 1, true) ~= nil
end

function ENT:HasControl(ply)
    local o = self:Getowning_ent()
    return (not IsValid(o) and not self:GetOwned()) or o == ply or self:IsCoOwner(ply) or (cfg.AdminBypass and ply:IsAdmin())
end

local money = SWZPrinter.Money

if SERVER then
    local note = SWZPrinter.Note

    function ENT:Initialize()
        self:SetModel(SWZPrinter.GetModel())
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        local phys = self:GetPhysicsObject()
        if IsValid(phys) then phys:Wake() end
        self.IsMoneyPrinter = true
        self.SeizeReward = cfg.SeizeReward
        self.damage = cfg.Health
        self.m, self.total, self.temp, self.extraHeat = 0, 0, cfg.AmbientTemp, 0
        self:SetPower(cfg.StartPowered)
        self:SetMode(math.Clamp(cfg.DefaultMode, 1, #cfg.Modes))
        self:SetHp(100)
        self:SetBattery(100)
        self:SetTemp(cfg.AmbientTemp)
        if cfg.Sounds.Loop ~= "" then
            self.snd = CreateSound(self, cfg.Sounds.Loop)
            self.snd:SetSoundLevel(cfg.Sounds.LoopLevel)
        end
        if cfg.Alarm.Enabled and cfg.Alarm.Sound ~= "" then
            self.alarmSnd = CreateSound(self, cfg.Alarm.Sound)
            self.alarmSnd:SetSoundLevel(cfg.Alarm.SoundLevel)
        end
        self:NextThink(CurTime() + 1)
    end

    function ENT:StartAlarm()
        if not cfg.Alarm.Enabled or not self:GetAlarm() then return end
        self:SetAlarmUntil(CurTime() + cfg.Alarm.Duration)
        if self.alarmSnd then self.alarmSnd:PlayEx(cfg.Alarm.Volume, 100) end
    end

    local HISTORY = 60
    function ENT:RecordGain(gain)
        self.minute = (self.minute or 0) + gain
        self.minuteEnd = self.minuteEnd or CurTime() + 60
        if CurTime() < self.minuteEnd then return end
        self.hist = self.hist or {}
        self.hist[#self.hist + 1] = math.floor(self.minute + 0.5)
        if #self.hist > HISTORY then table.remove(self.hist, 1) end
        self.minute, self.minuteEnd = 0, CurTime() + 60
    end

    function ENT:Overheat(running, mode)
        local oh = cfg.Overheat
        if not oh.Enabled then return end
        local gain = running and mode.overheat or 0
        if gain > 0 then
            self.extraHeat = math.min(60, self.extraHeat + gain * (self:GetCooler() and oh.CoolerFactor or 1) / 60)
        else
            self.extraHeat = math.max(0, self.extraHeat - oh.CoolDown / 60)
        end

        if self.temp >= oh.Warn and not self.heatWarned then
            self.heatWarned = true
            SWZPrinter.Alert(self, string.format(L.HeatWarn, self:Cfg().name))
        elseif self.temp < oh.Warn - 10 then
            self.heatWarned = false
        end

        if not running or self.temp < oh.Critical or math.random() >= oh.Chance then return end
        self.extraHeat = 0
        self:SetPower(false)
        if math.random() < oh.FireShare then
            self.fireUntil = CurTime() + oh.FireTime
            self:Ignite(oh.FireTime, 0)
            SWZPrinter.Alert(self, string.format(L.HeatFire, self:Cfg().name))
        else
            self:SetBrokenUntil(CurTime() + oh.BreakTime)
            SWZPrinter.Alert(self, string.format(L.HeatBreak, self:Cfg().name))
        end
    end

    function ENT:Think()
        if not self:GetOwned() and IsValid(self:Getowning_ent()) then self:SetOwned(true) end
        local c = self:Cfg()
        local mode = cfg.Modes[self:GetMode()] or cfg.Modes[1]
        local running = self:IsRunning() and self:WaterLevel() == 0
        local gain = 0
        if running then
            gain = math.min(self:Max() - self.m, self:Rate(mode) / 60)
            self.m = self.m + gain
            self.total = self.total + gain
            self:SetBattery(math.max(0, self:GetBattery() - self:Drain(mode) / 60))
        end
        self:RecordGain(gain)
        self:SetMoney(math.floor(self.m))
        self:SetTotal(math.floor(self.total))
        self:Overheat(running, mode)
        local target = running and (c.heat + mode.heat + self.extraHeat) or cfg.AmbientTemp
        self.temp = self.temp + (target - self.temp) * cfg.HeatSpeed
        self:SetTemp(math.Round(self.temp))
        if self.snd then
            if running then self.snd:PlayEx(1, 100) else self.snd:Stop() end
        end
        if self.alarmSnd and self:GetAlarmUntil() <= CurTime() then self.alarmSnd:Stop() end
        SWZPrinter.AutoLock(self)
        if (self.fireUntil or 0) > CurTime() and self:IsOnFire() then self:Hurt(cfg.Overheat.FireDamage) end
        if cfg.DestroyInWater and self:WaterLevel() > 0 then self:Destruct() end
        self:NextThink(CurTime() + 1)
        return true
    end

    function ENT:Destruct()
        if self.dead then return end
        self.dead = true
        if cfg.ExplosionOnDestroy then
            local fx = EffectData()
            fx:SetStart(self:GetPos()) fx:SetOrigin(self:GetPos()) fx:SetScale(1)
            util.Effect("Explosion", fx)
        end
        if cfg.DropMoneyOnDestroy and self.m >= 1 and DarkRP and DarkRP.createMoneyBag then
            DarkRP.createMoneyBag(self:GetPos() + Vector(0, 0, 15), math.floor(self.m))
        end
        SWZPrinter.Alert(self, string.format(L.Destroyed, self:Cfg().name))
        self:Remove()
    end

    function ENT:OnEntityCopyTableFinish(data)
        data.snd, data.alarmSnd, data.hacked = nil, nil, nil
        if not self.USED then data.m, data.total, data.log, data.hist = 0, 0, nil, nil end
    end

    function ENT:OnDuplicated(data)
        if not data.USED then return self:SetOwned(false) end
        if not data.DT then return end
        for _, k in ipairs({"Battery", "Power", "Mode", "Hp"}) do
            if data.DT[k] ~= nil then self["Set" .. k](self, data.DT[k]) end
        end
    end

    local function alertAttack(ent, attacker)
        local o = ent:Getowning_ent()
        if not cfg.Alerts.Attack or not IsValid(o) or attacker == o or (attacker:IsPlayer() and ent:IsCoOwner(attacker)) or (o.nextPrinterAlert or 0) > CurTime() then return end
        o.nextPrinterAlert = CurTime() + cfg.Alerts.AttackCooldown
        note(o, false, string.format(L.Attacked, ent:Cfg().name))
    end

    function ENT:Hurt(amount)
        self.damage = self.damage - amount
        self:SetHp(math.Clamp(math.floor(self.damage / cfg.Health * 100), 0, 100))
        if self.damage <= 0 then self:Destruct() end
    end

    function ENT:OnTakeDamage(dmg)
        if (self.fireUntil or 0) > CurTime() and dmg:IsDamageType(DMG_BURN) then return end
        self:Hurt(dmg:GetDamage() * math.max(0.1, 1 - self:Bonus("Armor")))
        if not self.dead and dmg:GetDamage() > 0 and IsValid(dmg:GetAttacker()) then alertAttack(self, dmg:GetAttacker()) end
    end

    function ENT:OnRemove()
        if self.snd then self.snd:Stop() end
        if self.alarmSnd then self.alarmSnd:Stop() end
    end

    local gate = SWZPrinter.Gate
    local function pay(ply, ent, amount)
        local members, isMember = SWZPrinter.Members(ent), false
        for _, p in ipairs(members) do isMember = isMember or p == ply end
        if not isMember then
            ply:addMoney(amount)
            if ent.hacked and ent.hacked[ply:SteamID64()] then SWZPrinter.SetHacked(ply, ent, 0) end
            SWZPrinter.Log(ent, false, string.format(L.Log_steal, money(amount)))
            if cfg.Alerts.Theft then SWZPrinter.Alert(ent, string.format(L.Stolen, money(amount), ent:Cfg().name)) end
            return amount
        end
        SWZPrinter.Log(ent, true, string.format(L.Log_withdraw, ply:Nick(), money(amount)))
        local share = cfg.CoOwners.Split and math.floor(amount / #members) or 0
        if share > 0 then
            for _, p in ipairs(members) do
                if p ~= ply then
                    p:addMoney(share)
                    amount = amount - share
                    note(p, true, string.format(L.CoShare, money(share), ent:Cfg().name))
                end
            end
        end
        ply:addMoney(amount)
        return amount
    end

    local ACT = {}
    ACT[1] = function(ply, ent)
        if not gate(ply, ent, cfg.OwnerOnlyWithdraw, true) then return end
        if not ply.addMoney then return note(ply, false, L.NeedDarkRP) end
        local amount = math.floor(ent.m)
        if amount < 1 then return note(ply, false, L.NothingToWithdraw) end
        ent.m = 0
        ent:SetMoney(0)
        note(ply, true, string.format(L.Withdrawn, money(pay(ply, ent, amount))))
    end
    ACT[2] = function(ply, ent)
        if gate(ply, ent, cfg.OwnerOnlyRecharge) then SWZPrinter.Recharge(ply, {ent}) end
    end
    ACT[3] = function(ply, ent)
        if not gate(ply, ent, cfg.OwnerOnlyControl) then return end
        if ent:IsBroken() then return note(ply, false, string.format(L.BrokenWait, math.ceil(ent:GetBrokenUntil() - CurTime()))) end
        ent:SetPower(not ent:GetPower())
        note(ply, true, ent:GetPower() and L.PoweredOn or L.PoweredOff)
    end
    for i = 1, #cfg.Modes do
        ACT[3 + i] = function(ply, ent)
            if not gate(ply, ent, cfg.OwnerOnlyControl) then return end
            ent:SetMode(i)
            note(ply, true, string.format(L.ModeSet, cfg.Modes[i].name))
        end
    end

    ACT[30] = SWZPrinter.ToggleLock
    ACT[31] = SWZPrinter.OpenMenu

    net.Receive("SWZPrinter_Act", function(_, ply)
        local ent, act = net.ReadEntity(), net.ReadUInt(5)
        if ACT[act] and SWZPrinter.CanAct(ply, ent) then ACT[act](ply, ent) end
    end)

    local function isPrinterClass(class) return string.sub(class or "", 1, 12) == "swz_printer_" end

    local function limitReached(ply)
        if cfg.MaxPerPlayer <= 0 then return false end
        local n = 0
        if ply.customEntityCount then
            for _, t in ipairs(cfg.Tiers) do n = n + ply:customEntityCount({cmd = cfg.Shop.CommandPrefix .. t.id}) end
        end
        for _, e in ipairs(ents.FindByClass("swz_printer_*")) do
            if not e.DarkRPItem and e:Getowning_ent() == ply then n = n + 1 end
        end
        return n >= cfg.MaxPerPlayer
    end

    hook.Add("canBuyCustomEntity", "SWZPrinter", function(ply, item)
        if isPrinterClass(item.ent) and limitReached(ply) then return false, false, string.format(L.LimitReached, cfg.MaxPerPlayer) end
    end)

    hook.Add("PlayerSpawnSENT", "SWZPrinter", function(ply, class)
        if not isPrinterClass(class) or ply:IsAdmin() or not limitReached(ply) then return end
        note(ply, false, string.format(L.LimitReached, cfg.MaxPerPlayer))
        return false
    end)

    hook.Add("PlayerSpawnedSENT", "SWZPrinter", function(ply, ent)
        if ent.IsSWZPrinter then ent:Setowning_ent(ply) end
    end)
    return
end

local sc = cfg.Screen
local W, H = 820, 781
local C = cfg.Theme
local themes = {}
for i, s in ipairs(cfg.Skins) do themes[i] = setmetatable(s.theme or {}, {__index = cfg.Theme}) end

local function font(name, size, weight)
    surface.CreateFont("SWZP_" .. name, {font = "Roboto", size = size, weight = weight or 700, extended = true})
end
font("name", 58) font("tier", 44, 800) font("label", 28, 600) font("big", 88, 800)
font("num", 70, 800) font("mid", 40, 700) font("btn", 36, 800) font("small", 26, 600)
font("tiny", 24, 700) font("stat", 31, 800)

local function short(n)
    if n >= 1e6 then return string.format("%s%.1fM", cfg.Currency, n / 1e6) end
    return money(n)
end
local function dur(sec)
    if sec == math.huge or sec ~= sec then return "--" end
    sec = math.max(0, math.floor(sec))
    if sec >= 3600 then return string.format("%dh %02dm", math.floor(sec / 3600), math.floor(sec % 3600 / 60)) end
    return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end
local function fitFont(t, maxW)
    for _, f in ipairs({"name", "mid"}) do
        surface.SetFont("SWZP_" .. f)
        if surface.GetTextSize(t) <= maxW then return f end
    end
    return "small"
end
local function box(r, x, y, w, h, col) draw.RoundedBox(r, x, y, w, h, col) end
local function txt(t, f, x, y, col, ax, ay) draw.SimpleText(t, "SWZP_" .. f, x, y, col, ax or TEXT_ALIGN_LEFT, ay or TEXT_ALIGN_CENTER) end

local function Plane(ent, dist)
    local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
    local extX, extY, ox, oy = maxs.x - mins.x, maxs.y - mins.y, (mins.x + maxs.x) / 2, (mins.y + maxs.y) / 2
    local fit, topZ = 0.94, maxs.z + 0.1
    if ent:GetModel() == cfg.Model then extX, extY, ox, oy, fit, topZ = sc.Length, sc.Width, sc.OffsetX, sc.OffsetY, sc.Scale, sc.Height end
    topZ = topZ + math.Clamp((dist or 0) * 0.0004, 0, 0.5)
    local s = math.min(extY / W, extX / H) * fit
    local ang = ent:GetAngles()
    ang:RotateAroundAxis(ang:Up(), 90)
    local center = ent:LocalToWorld(Vector(ox, oy, topZ))
    local origin = center - ang:Forward() * (W * s / 2) - ang:Right() * (H * s / 2)
    return origin, ang, s
end

local hover
local dbg = CreateClientConVar("swz_printer_debug", "0", false, false)

local function Debug(ent, origin, ang, s)
    local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
    local function line(a, b, col) render.DrawLine(ent:LocalToWorld(a), ent:LocalToWorld(b), col, true) end
    local y, x = sc.Width / 2, sc.Length / 2
    local c = {Vector(-x, -y, 11.06), Vector(x, -y, 11.06), Vector(x, y, 11.06), Vector(-x, y, 11.06)}
    for i = 1, 4 do line(c[i], c[i % 4 + 1], Color(255, 220, 0)) end
    render.DrawWireframeBox(ent:GetPos(), ent:GetAngles(), mins, maxs, Color(0, 255, 255), true)
    local p = {origin, origin + ang:Forward() * W * s, origin + ang:Forward() * W * s + ang:Right() * H * s, origin + ang:Right() * H * s}
    for i = 1, 4 do render.DrawLine(p[i], p[i % 4 + 1], Color(255, 0, 255), true) end
    if (ent.dbgT or 0) < CurTime() then
        ent.dbgT = CurTime() + 2
        MsgN(string.format("[printer] modele=%s | boite (%.2f %.2f %.2f)-(%.2f %.2f %.2f) | echelle %.5f | ecran %.2f x %.2f",
            ent:GetModel(), mins.x, mins.y, mins.z, maxs.x, maxs.y, maxs.z, s, W * s, H * s))
    end
end

local function Zone(x, y, w, h, act, enabled, mx, my, ent)
    local over = enabled and mx and mx >= x and mx <= x + w and my >= y and my <= y + h
    if over then hover = {ent = ent, act = act, t = CurTime()} end
    return over
end

local function Button(x, y, w, h, label, col, enabled, mx, my, act, ent)
    local over = Zone(x, y, w, h, act, enabled, mx, my, ent)
    local a = enabled and (over and 255 or 215) or 70
    box(14, x, y, w, h, Color(col.r, col.g, col.b, a))
    txt(label, "btn", x + w / 2, y + h / 2, enabled and C.buttonText or C.mute, TEXT_ALIGN_CENTER)
end

local function Padlock(x, y, k, locked, col, bg)
    local ax = x + (locked and 16 or 25) * k
    box(10 * k, ax, y + 9 * k, 24 * k, 30 * k, col)
    box(6 * k, ax + 5 * k, y + 14 * k, 14 * k, 25 * k, bg)
    box(6 * k, x + 11 * k, y + 26 * k, 34 * k, 22 * k, col)
    box(3 * k, x + 25 * k, y + 33 * k, 6 * k, 9 * k, bg)
end

local BLACK = Color(0, 0, 0)
local function LockScreen(withText)
    box(62, 0, 0, W, H, BLACK)
    Padlock(W / 2 - 168, 130, 6, true, C.bad, BLACK)
    if not withText then return end
    txt(L.LockTitle, "num", W / 2, 520, C.bad, TEXT_ALIGN_CENTER)
    txt(L.LockHint, "small", W / 2, 600, C.mute, TEXT_ALIGN_CENTER)
end

local saverLogo = cfg.Saver.Logo ~= "" and Material(cfg.Saver.Logo, "smooth") or nil
local function bounce(speed, range)
    local t = CurTime() * speed % (range * 2)
    return t < range and t or range * 2 - t
end
local function SaverScreen(col)
    box(62, 0, 0, W, H, BLACK)
    if saverLogo and not saverLogo:IsError() then
        local size = cfg.Saver.LogoSize
        surface.SetMaterial(saverLogo)
        surface.SetDrawColor(255, 255, 255)
        surface.DrawTexturedRect(40 + bounce(60, W - 80 - size), 40 + bounce(45, H - 80 - size), size, size)
        return
    end
    local text = cfg.Saver.Text ~= "" and cfg.Saver.Text or GetHostName()
    local f = fitFont(text, W - 120)
    surface.SetFont("SWZP_" .. f)
    local tw = math.min(surface.GetTextSize(text), W - 120)
    txt(text, f, 40 + bounce(60, W - 80 - tw), 70 + bounce(45, H - 140), col)
end

local FRAME_R, FRAME_T, FRAME_STEPS = 62, 18, 12
local frameCorners = {}
for i, c in ipairs({{FRAME_R, FRAME_R}, {W - FRAME_R, FRAME_R}, {W - FRAME_R, H - FRAME_R}, {FRAME_R, H - FRAME_R}}) do
    local function point(step, r)
        local a = math.rad(90 + i * 90 + step * 90 / FRAME_STEPS)
        return {x = c[1] + math.cos(a) * r, y = c[2] + math.sin(a) * r}
    end
    for n = 0, FRAME_STEPS - 1 do
        frameCorners[#frameCorners + 1] = {point(n, FRAME_R), point(n + 1, FRAME_R), point(n + 1, FRAME_R - FRAME_T), point(n, FRAME_R - FRAME_T)}
    end
end
local function AlarmFrame(ent)
    if ent:GetAlarmUntil() <= CurTime() or CurTime() * 2 % 1 > 0.5 then return end
    surface.SetDrawColor(C.bad.r, C.bad.g, C.bad.b, 255)
    surface.DrawRect(FRAME_R, 0, W - FRAME_R * 2, FRAME_T)
    surface.DrawRect(FRAME_R, H - FRAME_T, W - FRAME_R * 2, FRAME_T)
    surface.DrawRect(0, FRAME_R, FRAME_T, H - FRAME_R * 2)
    surface.DrawRect(W - FRAME_T, FRAME_R, FRAME_T, H - FRAME_R * 2)
    draw.NoTexture()
    for _, poly in ipairs(frameCorners) do surface.DrawPoly(poly) end
end

local function LockButton(x, y, ent, mx, my)
    local over, locked = Zone(x, y, 56, 56, 30, true, mx, my, ent), ent:GetLocked()
    local bg = over and C.hi or C.line
    box(14, x, y, 56, 56, bg)
    Padlock(x, y, 1, locked, locked and C.bad or C.ok, bg)
end

local function Chip(x, y, label, col)
    surface.SetFont("SWZP_small")
    local tw = surface.GetTextSize(label)
    box(12, x - tw - 54, y, tw + 54, 46, Color(col.r, col.g, col.b, 38))
    box(8, x - tw - 36, y + 17, 12, 12, col)
    txt(label, "small", x - 18, y + 23, col, TEXT_ALIGN_RIGHT)
end

local function sm(ent, key, target, speed)
    ent.sm = ent.sm or {}
    local v = ent.sm[key]
    if v == nil or sc.AnimSpeed <= 0 then v = target end
    v = Lerp(math.min(1, FrameTime() * speed * sc.AnimSpeed), v, target)
    ent.sm[key] = v
    return v
end
local function mix(a, b, t) return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b)) end
local function LowBad(v)
    if v <= 20 then return C.bad elseif v <= 30 then return mix(C.bad, C.warn, (v - 20) / 10)
    elseif v <= 45 then return C.warn elseif v <= 55 then return mix(C.warn, C.ok, (v - 45) / 10) end
    return C.ok
end
local function HighBad(v)
    if v <= 45 then return C.ok elseif v <= 55 then return mix(C.ok, C.warn, (v - 45) / 10)
    elseif v <= 65 then return C.warn elseif v <= 75 then return mix(C.warn, C.bad, (v - 65) / 10) end
    return C.bad
end

local function Bar(x, y, w, h, frac, col)
    box(h / 2, x, y, w, h, C.line)
    box(h / 2, x, y, math.max(h, w * math.Clamp(frac, 0, 1)), h, col)
end

local matGlow = Material("sprites/glow04_noz")

local function Body(ent, c, running, dist, skin)
    local k, t = skin.body or c.color, skin.tint or cfg.Tint
    render.SetColorModulation(1 - t + t * k.r / 255, 1 - t + t * k.g / 255, 1 - t + t * k.b / 255)
    ent:DrawModel()
    render.SetColorModulation(1, 1, 1)
    if not cfg.LEDs.Enabled or dist > cfg.Distance.Detail * 1.5 then return end

    local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
    local cy = (mins.y + maxs.y) / 2
    local full = ent:GetMoney() >= ent:Max()
    local led = ((ent:GetBattery() <= 0 or ent:IsBroken()) and C.bad) or (full and C.warn) or C.ok
    local pulse = running and (150 + 105 * math.sin(CurTime() * 4)) or 90
    render.SetMaterial(matGlow)
    for i = -1, 1 do
        render.DrawSprite(ent:LocalToWorld(Vector(maxs.x + 0.2, cy + i * 4, maxs.z - 1.4)), cfg.LEDs.Size, cfg.LEDs.Size,
            Color(led.r, led.g, led.b, pulse))
    end
end

local function SpinFan(ent, running)
    if not cfg.Fan.Enabled then return end
    if ent.fanBone == nil then
        local b = ent:LookupBone(cfg.Fan.Bone)
        ent.fanBone = (b and b >= 0) and b or false
    end
    if not ent.fanBone then return end
    if not running and (ent.fanV or 0) < 1 then
        if ent.fanV ~= 0 then
            ent.fanV = 0
            ent:ManipulateBoneAngles(ent.fanBone, Angle(ent.fanA or 0, 0, 0))
        end
        return
    end
    local dt = FrameTime()
    ent.fanV = Lerp(math.min(1, dt * (running and cfg.Fan.SpinUp or cfg.Fan.SpinDown)), ent.fanV or 0, running and cfg.Fan.Speed or 0)
    ent.fanA = ((ent.fanA or 0) + ent.fanV * dt) % 360
    ent:ManipulateBoneAngles(ent.fanBone, Angle(ent.fanA, 0, 0))
end

local drawn = {}
timer.Create("SWZPrinterDetail", 0.2, 0, function()
    local list = {}
    for ent, dist in pairs(drawn) do
        if IsValid(ent) then list[#list + 1] = {ent = ent, dist = dist} end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    local players = player.GetAll()
    for i, e in ipairs(list) do
        e.ent.detailed = i <= cfg.Distance.MaxDetailed
        for _, p in ipairs(players) do
            if p:GetPos():Distance(e.ent:GetPos()) < cfg.Saver.Distance then e.ent.nearAt = CurTime() break end
        end
    end
    drawn = {}
end)

function ENT:Draw()
    local c0, max = self:Cfg(), self:Max()
    local run0 = self:IsRunning()
    local look = cfg.Skins[self:GetLook()] and self:GetLook() or 1
    local skin = cfg.Skins[look] or {}
    local accent = skin.accent or c0.color
    C = themes[look] or cfg.Theme
    local ply = LocalPlayer()
    local dist = ply:EyePos():Distance(self:GetPos())
    Body(self, c0, run0, dist, skin)
    if dist < cfg.Distance.Fan then SpinFan(self, run0) end
    if dist > cfg.Distance.Max then return end
    local c = c0
    local origin, ang, s = Plane(self, dist)
    if (ply:EyePos() - origin):Dot(ang:Up()) <= 0 then return end

    local menuOn = SWZPrinter.MenuOn(self, dist)
    drawn[self] = dist
    self.nearAt = self.nearAt or CurTime()
    local saver = cfg.Saver.Enabled and dist > math.max(cfg.Saver.Distance, cfg.Distance.Use * 1.5) and not self:GetLocked()
        and self:GetAlarmUntil() <= CurTime() and CurTime() - self.nearAt > cfg.Saver.Delay
    if saver or dist > cfg.Distance.Detail or (dist > cfg.Distance.Use and not self.detailed and not menuOn) then
        local battery, held = self:GetBattery(), self:GetMoney()
        local on = self:GetPower()
        local run = run0
        render.OverrideDepthEnable(true, false)
        cam.Start3D2D(origin, ang, s)
        if self:GetLocked() then
            LockScreen(false)
        elseif saver then
            SaverScreen(accent)
        else
            box(62, 0, 0, W, H, C.bg)
            box(20, 24, 24, W - 48, 150, C.card)
            box(8, 24, 24, 16, 150, accent)
            box(14, W - 24 - 230, 60, 190, 78, run and C.ok or (on and C.warn or C.mute))
            box(20, 24, 200, (W - 68) / 2, 240, C.card)
            box(12, 54, 230, W / 2 - 98, 180, C.line)
            box(12, 54, 230 + 180 * (1 - battery / 100), W / 2 - 98, 180 * battery / 100, LowBad(battery))
            box(20, 44 + (W - 68) / 2, 200, (W - 68) / 2, 240, C.card)
            box(12, 74 + (W - 68) / 2, 230, (W - 68) / 2 - 60, 180, C.line)
            box(12, 74 + (W - 68) / 2, 230 + 180 * (1 - held / max), (W - 68) / 2 - 60, 180 * held / max, accent)
        end
        AlarmFrame(self)
        cam.End3D2D()
        render.OverrideDepthEnable(false, false)
        return
    end
    if dbg:GetBool() then Debug(self, origin, ang, s) end

    local mx, my
    if dist < cfg.Distance.Use then
        local hit = util.IntersectRayWithPlane(ply:EyePos(), ply:GetAimVector(), origin, ang:Up())
        if hit and not util.TraceLine({start = ply:EyePos(), endpos = hit, filter = {ply, self}}).Hit then
            local lp = WorldToLocal(hit, Angle(), origin, ang)
            mx, my = lp.x / s, -lp.y / s
        end
    end

    local battery, held = self:GetBattery(), self:GetMoney()
    local temp, hp = self:GetTemp(), self:GetHp()
    local on = self:GetPower()
    local modes = cfg.Modes
    local mi = math.Clamp(self:GetMode(), 1, #modes)
    local mode = modes[mi]
    local rate, drain = self:Rate(mode), self:Drain(mode)
    local running, broken = run0, self:IsBroken()
    local owner = self:Getowning_ent()
    local canCtl = not cfg.OwnerOnlyControl or self:HasControl(ply)
    owner = IsValid(owner) and owner:Nick() or L.Unknown

    local dBat, dHeld = sm(self, "bat", battery, 6), sm(self, "held", held, 5)
    local dTemp, dHp = sm(self, "temp", temp, 3), sm(self, "hp", hp, 5)
    local dTotal, dRate = sm(self, "total", self:GetTotal(), 4), sm(self, "rate", rate, 8)
    local dPow, dMode = sm(self, "pow", on and 1 or 0, 10), sm(self, "mode", mi, 12)

    if sc.SharpText then
        render.PushFilterMag(TEXFILTER.ANISOTROPIC)
        render.PushFilterMin(TEXFILTER.ANISOTROPIC)
    end
    cam.Start3D2D(origin, ang, s)
        box(62, 0, 0, W, H, C.bg)
        local lockedOut = self:GetLocked() and (self.hackUntil or 0) < CurTime()
        if menuOn or lockedOut then
            if not menuOn then
                LockScreen(true)
                Zone(0, 0, W, H, 31, true, mx, my, self)
            else SWZPrinter.DrawMenu({W = W, C = C, accent = accent, box = box, txt = txt,
                zone = function(x, y, w, h, click) return Zone(x, y, w, h, click, true, mx, my, self) end})
            end
            AlarmFrame(self)
            cam.End3D2D()
            if sc.SharpText then
                render.PopFilterMin()
                render.PopFilterMag()
            end
            return
        end

        local cw, x1 = (W - 48 - 20) / 2, 24
        local x2 = x1 + cw + 20

        box(20, 24, 20, W - 48, 72, C.card)
        txt(owner, fitFont(owner, W - 360), 48, 56, C.text)
        LockButton(W - 24 - 188 - 64, 28, self, mx, my)
        Button(W - 24 - 188, 28, 180, 56, L.Menu, accent, true, mx, my, 31, self)

        box(20, 24, 104, W - 48, 60, C.card)
        box(4, 24, 118, 8, 32, accent)
        txt(string.upper(c.name) .. " " .. L.PrinterSuffix, "tier", 52, 134, accent)
        if broken then Chip(W - 44, 111, L.StateBroken, C.bad)
        elseif not on then Chip(W - 44, 111, L.StateOff, C.mute)
        elseif running then Chip(W - 44, 111, L.StateOnline, C.ok)
        elseif battery <= 0 then Chip(W - 44, 111, L.StateEmpty, C.bad)
        else Chip(W - 44, 111, L.StateFull, C.warn) end

        local y = 176
        local over = Zone(x1, y, cw, 112, 3, true, mx, my, self)
        local dHover = sm(self, "hpow", over and 1 or 0, 14)
        box(20, x1, y, cw, 112, mix(C.card, C.hi, dHover))
        txt(L.Power, "label", x1 + 24, y + 30, C.mute)
        txt(dPow > 0.5 and L.PowerOn or L.PowerOff, "mid", x1 + 24, y + 76, mix(C.mute, C.ok, dPow))
        local sx, sy = x1 + cw - 24 - 116, y + 28
        local fade = canCtl and 255 or 100
        local bgc = mix(C.line, C.ok, dPow)
        box(28, sx, sy, 116, 56, Color(bgc.r, bgc.g, bgc.b, fade))
        box(24, sx + 4 + (116 - 56) * dPow, sy + 4, 48, 48, Color(238, 241, 247, fade))

        box(20, x2, y, cw, 112, C.card)
        txt(L.Mode, "label", x2 + 24, y + 28, C.mute)
        local pw = (cw - 48 - 10 * (#modes - 1)) / #modes
        for i = 1, #modes do
            local px = x2 + 24 + (i - 1) * (pw + 10)
            Zone(px, y + 48, pw, 52, 3 + i, true, mx, my, self)
            box(14, px, y + 48, pw, 52, C.line)
        end
        local lo = math.Clamp(math.floor(dMode), 1, math.max(#modes - 1, 1))
        local mcol = mix(modes[lo].color, modes[math.min(lo + 1, #modes)].color, math.Clamp(dMode - lo, 0, 1))
        box(14, x2 + 24 + (dMode - 1) * (pw + 10), y + 48, pw, 52, Color(mcol.r, mcol.g, mcol.b, canCtl and 255 or 110))
        for i, m in ipairs(modes) do
            local px = x2 + 24 + (i - 1) * (pw + 10)
            txt(m.name, "tiny", px + pw / 2, y + 74, mix(C.mute, C.buttonText, math.Clamp(1 - math.abs(dMode - i), 0, 1)), TEXT_ALIGN_CENTER)
        end

        local cy, ch = 300, 305
        box(20, x1, cy, cw, ch, C.card)
        txt(L.Battery, "label", x1 + 24, cy + 34, C.mute)
        local bcol = LowBad(dBat)
        txt(math.floor(dBat + 0.5) .. "%", "big", x1 + 24, cy + 118, bcol)
        txt(on and string.format(L.EmptyIn, dur(battery / drain * 60)) or L.Idle, "small", x1 + 24, cy + 180, C.mute)
        box(12, x1 + cw - 24 - 48, cy + 24, 48, 196, C.line)
        local fh = math.max(0, 188 * dBat / 100)
        box(8, x1 + cw - 24 - 44, cy + 28 + (188 - fh), 40, fh, bcol)
        Button(x1 + 24, cy + ch - 76, cw - 48, 56, L.Recharge .. "  " .. money(math.ceil(c.recharge * (100 - battery) / 100)), C.ok, battery <= 99, mx, my, 2, self)

        box(20, x2, cy, cw, ch, C.card)
        txt(L.Money, "label", x2 + 24, cy + 34, C.mute)
        txt(string.format(L.Max, short(max)), "small", x2 + cw - 24, cy + 34, C.mute, TEXT_ALIGN_RIGHT)
        txt(string.format(L.PerMinute, money(dRate)), "mid", x2 + 24, cy + 82, C.text)
        txt(L.InStock, "small", x2 + 24, cy + 122, C.mute)
        txt(money(dHeld), "num", x2 + 24, cy + 164, C.text)
        Bar(x2 + 24, cy + 208, cw - 48, 12, dHeld / max, accent)
        Button(x2 + 24, cy + ch - 76, cw - 48, 56, L.Withdraw, accent, held >= 1, mx, my, 1, self)

        local tw = (W - 48 - 48) / 4
        local stats = {
            {L.StatTotal, short(dTotal)},
            {L.StatPerHour, short(dRate * 60)},
            {L.StatFullIn, held >= max and L.StatFull or (running and dur((max - held) / rate * 60) or "--")},
            {L.StatEmptyIn, on and dur(battery / drain * 60) or "--"},
        }
        for i, st in ipairs(stats) do
            local tx = 24 + (i - 1) * (tw + 16)
            box(16, tx, 617, tw, 72, C.card)
            txt(st[1], "tiny", tx + tw / 2, 639, C.mute, TEXT_ALIGN_CENTER)
            txt(st[2], "stat", tx + tw / 2, 669, C.text, TEXT_ALIGN_CENTER)
        end

        for i, row in ipairs({{L.Temperature, dTemp / 100, HighBad(dTemp), math.Round(dTemp) .. "°C"}, {L.Health, dHp / 100, LowBad(dHp), math.Round(dHp) .. "%"}}) do
            local rx = (i == 1) and x1 or x2
            box(20, rx, 701, cw, 56, C.card)
            txt(row[1], "tiny", rx + 22, 729, C.mute)
            Bar(rx + 110, 723, 140, 12, row[2], row[3])
            txt(row[4], "mid", rx + cw - 22, 729, row[3], TEXT_ALIGN_RIGHT)
        end
        AlarmFrame(self)
    cam.End3D2D()
    if sc.SharpText then
        render.PopFilterMin()
        render.PopFilterMag()
    end
end

hook.Add("KeyPress", "SWZPrinter", function(ply, key)
    if key ~= IN_USE or not IsFirstTimePredicted() or ply ~= LocalPlayer() then return end
    if hover and IsValid(hover.ent) and CurTime() - hover.t < 0.15 then
        if cfg.Sounds.Click ~= "" then surface.PlaySound(cfg.Sounds.Click) end
        if isfunction(hover.act) then
            local click = hover.act
            hover = nil
            return click()
        end
        net.Start("SWZPrinter_Act")
        net.WriteEntity(hover.ent)
        net.WriteUInt(hover.act, 5)
        net.SendToServer()
    end
end)
