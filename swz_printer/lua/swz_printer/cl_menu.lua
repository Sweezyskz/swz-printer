local cfg, L, C = SWZPrinter.Config, SWZPrinter.L, SWZPrinter.Config.Theme

local function Op(ent, op, write)
    if not IsValid(ent) then return end
    net.Start("SWZPrinter_Op")
    net.WriteEntity(ent)
    net.WriteUInt(op, 4)
    if write then write() end
    net.SendToServer()
end

local menu

local function Close() menu = nil end

function SWZPrinter.MenuOn(ent, dist)
    if not menu or menu.ent ~= ent then return false end
    if dist > cfg.Distance.Use * 1.5 or (menu.hack and CurTime() > menu.hack.stopAt) then
        Close()
        return false
    end
    if not menu.hack and CurTime() > menu.checkAt then
        if menu.locked == nil then menu.locked = ent:GetLocked() end
        if menu.locked ~= ent:GetLocked() then
            Close()
            return false
        end
    end
    return true
end

local function Cell(g, x, y, w, h, label, font, col, click)
    local over = click and g.zone(x, y, w, h, click)
    g.box(14, x, y, w, h, col or (over and g.C.hi or g.C.card))
    g.txt(label, font, x + w / 2, y + h / 2, col and g.C.buttonText or (click and g.C.text or g.C.mute), TEXT_ALIGN_CENTER)
end

local PAGE = {}

function PAGE.code(g, m)
    local ent, locked = m.ent, m.ent:GetLocked()
    g.txt(locked and L.PinEnter or (m.hasPin and L.PinChange or L.PinNew), "small", g.W / 2, 212, g.C.mute, TEXT_ALIGN_CENTER)
    g.box(14, 170, 238, 480, 80, g.C.card)
    g.txt(m.pin .. string.rep("_", 4 - #m.pin), "big", g.W / 2, 278, g.accent, TEXT_ALIGN_CENTER)

    local function digit(n) return function() if #m.pin < 4 then m.pin = m.pin .. n end end end
    local function confirm()
        if #m.pin < 4 then return end
        local pin = m.pin
        Op(ent, locked and 2 or 1, function() net.WriteString(pin) end)
        Close()
    end
    local keys = {1, 2, 3, 4, 5, 6, 7, 8, 9, "C", 0, "OK"}
    for i, k in ipairs(keys) do
        local x, y = 170 + (i - 1) % 3 * 164, 332 + math.floor((i - 1) / 3) * 92
        local click = (k == "C" and function() m.pin = "" end) or (k == "OK" and confirm) or digit(k)
        Cell(g, x, y, 152, 82, tostring(k), "mid", (k == "OK" and g.C.ok) or (k == "C" and g.C.warn) or nil, click)
    end
    if m.manager and m.hasPin then
        Cell(g, 170, 704, 480, 54, locked and L.PinForgot or L.PinRemove, "small", g.C.bad, function()
            Op(ent, 1, function() net.WriteString("") end)
            Close()
        end)
    end
end

local ROWS = 7
local function List(g, m, rows)
    local pages = math.max(1, math.ceil(#rows / ROWS))
    m.page = math.Clamp(m.page or 1, 1, pages)
    for i = 1, ROWS do
        local r = rows[(m.page - 1) * ROWS + i]
        if r then Cell(g, 24, 196 + (i - 1) * 70, g.W - 48, 62, r[1], "small", r[2], r[3]) end
    end
    if pages < 2 then return end
    Cell(g, 24, 700, 180, 58, "<", "mid", nil, function() m.page = math.max(1, m.page - 1) end)
    g.txt(m.page .. " / " .. pages, "small", g.W / 2, 729, g.C.mute, TEXT_ALIGN_CENTER)
    Cell(g, g.W - 204, 700, 180, 58, ">", "mid", nil, function() m.page = math.min(pages, m.page + 1) end)
end

function PAGE.co(g, m)
    local ent, rows = m.ent, {}
    if ent:GetCoOwners() ~= "" then
        for _, sid in ipairs(string.Explode(",", ent:GetCoOwners())) do
            local p = player.GetBySteamID64(sid)
            rows[#rows + 1] = {string.format(L.CoRemove, IsValid(p) and p:Nick() or sid), g.C.bad, function()
                Op(ent, 6, function() net.WriteString(sid) end)
            end}
        end
    end
    for _, p in ipairs(player.GetAll()) do
        if p ~= ent:Getowning_ent() and not ent:IsCoOwner(p) then
            rows[#rows + 1] = {string.format(L.CoAdd, p:Nick()), nil, function()
                if IsValid(p) then Op(ent, 5, function() net.WriteEntity(p) end) end
            end}
        end
    end
    if #rows == 0 then g.txt(L.CoNobody, "small", g.W / 2, 400, g.C.mute, TEXT_ALIGN_CENTER) end
    List(g, m, rows)
end

function PAGE.skin(g, m)
    local rows = {}
    for i, s in ipairs(cfg.Skins) do
        local allowed = not s.groups or table.HasValue(s.groups, LocalPlayer():GetUserGroup())
        rows[i] = {allowed and s.name or (s.name .. "  (VIP)"), allowed and (s.accent or m.ent:Cfg().color) or nil,
            allowed and function() Op(m.ent, 7, function() net.WriteUInt(i, 6) end) end or nil}
    end
    List(g, m, rows)
end

local ROW_H = 64
local function UpgradeRow(g, m, y, name, info, level, price, click)
    g.box(14, 24, y, g.W - 48, ROW_H, g.C.card)
    g.txt(name, "small", 44, y + 20, g.C.text)
    g.txt(info, "tiny", 44, y + 46, g.C.mute)
    if level then
        for i = 1, #cfg.Upgrades.Prices do g.box(6, 470 + (i - 1) * 26, y + 22, 20, 20, i <= level and g.accent or g.C.line) end
    end
    Cell(g, g.W - 24 - 222, y + 7, 212, 50, price and SWZPrinter.Money(price) or "OK", "small", price and g.C.ok or g.C.line, price and click)
end

function PAGE.upgrade(g, m)
    local ent, y = m.ent, 182
    local function row(...) UpgradeRow(g, m, y, ...) y = y + ROW_H + 7 end
    for i, id in ipairs({"Speed", "Storage", "Battery", "Armor"}) do
        local step = cfg.Upgrades[id]
        if step > 0 then
            local level = ent["Get" .. id .. "Lv"](ent)
            local factor = cfg.Upgrades.Prices[level + 1]
            row(L["Up_" .. id], string.format(L["UpInfo_" .. id], math.Round(step * 100 * level)), level,
                factor and math.Round(ent:Cfg().price * factor), function() Op(ent, 10, function() net.WriteUInt(i, 3) end) end)
        end
    end
    if cfg.Overheat.Enabled then
        row(L.CoolerName, L.CoolerHelp, nil, not ent:GetCooler() and cfg.Overheat.CoolerPrice or nil, function() Op(ent, 8) end)
    end
    if cfg.Alarm.Enabled and SWZPrinter.CanHack() then
        row(L.AlarmName, L.AlarmHelp, nil, not ent:GetAlarm() and cfg.Alarm.Price or nil, function() Op(ent, 13) end)
    end
    if cfg.Tablet.Enabled then
        row(L.RemoteName, string.format(L.RemoteHelp, cfg.Tablet.Command), nil, not ent:GetRemote() and cfg.Tablet.Price or nil, function() Op(ent, 9) end)
    end
    if cfg.Repair.Enabled then
        row(L.RepairName, string.format(L.RepairHelp, ent:GetHp()), nil, ent:GetHp() < 100 and ent:RepairCost() or nil, function() Op(ent, 11) end)
    end
end

local function Fetch(m, key, op)
    if m[key] or CurTime() < (m.askAt or 0) then return end
    m.askAt = CurTime() + 1
    Op(m.ent, op)
end

function PAGE.graph(g, m)
    Fetch(m, "graph", 14)
    local hist = m.graph or {}
    if #hist == 0 then return g.txt(L.GraphEmpty, "small", g.W / 2, 400, g.C.mute, TEXT_ALIGN_CENTER) end
    local total, best = 0, 1
    for _, v in ipairs(hist) do total, best = total + v, math.max(best, v) end
    g.txt(string.format(L.GraphTotal, SWZPrinter.Money(total)), "mid", 44, 214, g.accent)
    g.txt(string.format(L.GraphBest, SWZPrinter.Money(best)), "small", g.W - 44, 214, g.C.mute, TEXT_ALIGN_RIGHT)
    local top, height, step = 260, 430, (g.W - 88) / 60
    g.box(14, 24, top - 14, g.W - 48, height + 28, g.C.card)
    for i, v in ipairs(hist) do
        local h = math.max(2, height * v / best)
        g.box(0, 44 + (60 - #hist + i - 1) * step, top + height - h, step - 2, h, v > 0 and g.accent or g.C.line)
    end
    g.txt(L.GraphFrom, "tiny", 44, 732, g.C.mute)
    g.txt(L.GraphTo, "tiny", g.W - 44, 732, g.C.mute, TEXT_ALIGN_RIGHT)
end

function PAGE.log(g, m)
    Fetch(m, "log", 12)
    local rows = m.log or {}
    if #rows == 0 then return g.txt(L.LogEmpty, "small", g.W / 2, 400, g.C.mute, TEXT_ALIGN_CENTER) end
    for i, r in ipairs(rows) do
        local y = 182 + (i - 1) * 41
        g.box(8, 24, y, g.W - 48, 37, g.C.card)
        g.box(4, 24, y, 8, 37, r.good and g.C.ok or g.C.bad)
        g.txt(r.text, "tiny", 48, y + 18, g.C.text)
    end
end

local function HackGame(g, m)
    local h, now = m.hack, CurTime()
    local step, showing = cfg.Hack.ShowTime, now < h.playAt
    g.txt(showing and L.HackWatch or string.format(L.HackRepeat, #h.answer, #h.seq, math.ceil(h.stopAt - now)), "small", g.W / 2, 212, g.C.text, TEXT_ALIGN_CENTER)
    for n = 1, 9 do
        local x, y = 144 + (n - 1) % 3 * 180, 240 + math.floor((n - 1) / 3) * 174
        local t = now - h.start
        local lit = (showing and h.seq[math.floor(t / step) + 1] == n and t % step < step * 0.7) or (h.last == n and now - h.lastAt < 0.2)
        Cell(g, x, y, 168, 162, "", "mid", lit and g.C.ok or nil, now >= h.playAt + 0.2 and function()
            h.answer[#h.answer + 1], h.last, h.lastAt = n, n, CurTime()
            if #h.answer < #h.seq then return end
            Op(m.ent, 4, function() for _, v in ipairs(h.answer) do net.WriteUInt(v, 4) end end)
            Close()
        end or nil)
    end
end

function PAGE.hack(g, m)
    if m.hack then return HackGame(g, m) end
    g.txt(L.HackHelp, "small", g.W / 2, 330, g.C.mute, TEXT_ALIGN_CENTER)
    Cell(g, 170, 390, 480, 90, L.HackStart, "btn", g.C.bad, function() Op(m.ent, 3) end)
end

function SWZPrinter.DrawMenu(g)
    local m = menu
    g.box(20, 24, 20, g.W - 48, 72, g.C.card)
    g.txt(L.Menu, "tier", 48, 56, g.accent)
    Cell(g, g.W - 24 - 208, 28, 200, 56, L.Back, "small", g.C.bad, Close)
    if not m.hack then
        local w = (g.W - 48 - 12 * (#m.tabs - 1)) / #m.tabs
        for i, t in ipairs(m.tabs) do
            Cell(g, 24 + (i - 1) * (w + 12), 108, w, 60, L["Tab_" .. t], "tiny", m.tab == t and g.accent or nil, function()
                m.tab, m.page, m.pin = t, 1, ""
                m.log, m.graph, m.askAt = nil, nil, nil
            end)
        end
    end
    PAGE[m.tab](g, m)
end

net.Receive("SWZPrinter_Menu", function()
    local ent, manager, inside, hackable, hasPin = net.ReadEntity(), net.ReadBool(), net.ReadBool(), net.ReadBool(), net.ReadBool()
    if not IsValid(ent) or not ent.IsSWZPrinter then return end
    local tabs = {}
    local function add(ok, name) if ok then tabs[#tabs + 1] = name end end
    add(manager or ent:GetLocked(), "code")
    add(manager and inside, "co")
    add(inside and ent:HasControl(LocalPlayer()), "skin")
    add(inside, "upgrade")
    add(inside and ent:HasControl(LocalPlayer()), "log")
    add(inside and ent:HasControl(LocalPlayer()), "graph")
    add(not inside and hackable, "hack")
    if #tabs == 0 then return end
    menu = {ent = ent, manager = manager, hasPin = hasPin, tabs = tabs, tab = tabs[1], pin = "",
        checkAt = CurTime() + 0.5}
end)

net.Receive("SWZPrinter_Graph", function()
    local ent, hist = net.ReadEntity(), {}
    for i = 1, net.ReadUInt(6) do hist[i] = net.ReadUInt(32) end
    if menu and menu.ent == ent then menu.graph = hist end
end)

net.Receive("SWZPrinter_Hacked", function()
    local ent, seconds = net.ReadEntity(), net.ReadFloat()
    if IsValid(ent) then ent.hackUntil = CurTime() + seconds end
end)

net.Receive("SWZPrinter_Log", function()
    local ent, log = net.ReadEntity(), {}
    for i = 1, net.ReadUInt(4) do log[i] = {good = net.ReadBool(), text = net.ReadString()} end
    if menu and menu.ent == ent then menu.log = log end
end)

net.Receive("SWZPrinter_Hack", function()
    local ent, seq = net.ReadEntity(), {}
    for i = 1, net.ReadUInt(4) do seq[i] = net.ReadUInt(4) end
    if not IsValid(ent) then return end
    local playAt = CurTime() + #seq * cfg.Hack.ShowTime
    menu = {ent = ent, tabs = {"hack"}, tab = "hack", pin = "",
        hack = {seq = seq, answer = {}, start = CurTime(), playAt = playAt, stopAt = playAt + SWZPrinter.AnswerTime(#seq)}}
end)

surface.CreateFont("SWZP_ui", {font = "Roboto", size = 18, weight = 600, extended = true})
surface.CreateFont("SWZP_uiBig", {font = "Roboto", size = 24, weight = 800, extended = true})

local tablet
local function AskTablet(refresh)
    net.Start("SWZPrinter_Tablet")
    net.WriteBool(refresh)
    net.SendToServer()
end
concommand.Add("swz_printers", function() AskTablet(false) end)

local function TabletState(r)
    if r.broken then return L.StateBroken, C.bad end
    if r.running then return L.StateOnline, C.ok end
    if r.battery <= 0 then return L.StateEmpty, C.bad end
    if r.money >= r.max then return L.StateFull, C.warn end
    return L.StateOff, C.mute
end

local function GreenButton(s, w, h) draw.RoundedBox(8, 0, 0, w, h, s:IsEnabled() and C.ok or C.line) end

local function RemoteRecharge(index)
    net.Start("SWZPrinter_Remote")
    net.WriteUInt(index, 13)
    net.SendToServer()
end

local function RechargeButton(row, tier)
    local b = row:Add("DButton")
    b:Dock(RIGHT)
    b:DockMargin(0, 12, 12, 12)
    b:SetWide(190)
    b:SetFont("SWZP_ui")
    b.Think = function(s)
        local missing = 100 - row.data.battery
        s:SetEnabled(missing >= 1)
        s:SetText(L.Recharge .. "  " .. SWZPrinter.Money(math.ceil(tier.recharge * missing / 100)))
        s:SetTextColor(missing >= 1 and C.buttonText or C.mute)
    end
    b.Paint = GreenButton
    b.DoClick = function() RemoteRecharge(row.data.index) end
end

local function RechargeAll(f)
    local b = f:Add("DButton")
    b:Dock(BOTTOM)
    b:DockMargin(0, 8, 0, 0)
    b:SetTall(40)
    b:SetFont("SWZP_ui")
    b.Think = function(s)
        local total = 0
        for _, row in ipairs(f.rows or {}) do
            local missing = 100 - row.data.battery
            if missing >= 1 then total = total + math.ceil(SWZPrinter.Tier[row.data.tier].recharge * missing / 100) end
        end
        s:SetEnabled(total > 0)
        s:SetText(L.RechargeAll .. "  " .. SWZPrinter.Money(total))
        s:SetTextColor(total > 0 and C.buttonText or C.mute)
    end
    b.Paint = GreenButton
    b.DoClick = function() RemoteRecharge(0) end
end

local function TabletRow(body, r)
    local tier = SWZPrinter.Tier[r.tier]
    local row = body:Add("DPanel")
    row.data = r
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 8)
    row:SetTall(84)
    row.Paint = function(s, w, h)
        local d = s.data
        local state, col = TabletState(d)
        draw.RoundedBox(8, 0, 0, w, h, C.card)
        draw.RoundedBox(4, 0, 0, 6, h, tier.color)
        draw.SimpleText(tier.name, "SWZP_uiBig", 18, 18, tier.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(state, "SWZP_ui", 130, 18, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(SWZPrinter.Money(d.money) .. " / " .. SWZPrinter.Money(d.max), "SWZP_ui", 18, 43, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(string.format("%s %d%%   %d°C   %s %d%%", L.Battery, d.battery, d.temp, L.Health, d.hp), "SWZP_ui", 18, 66, C.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    if cfg.Tablet.Recharge then RechargeButton(row, tier) end
    return row
end

local function OpenTablet()
    local f = vgui.Create("DFrame")
    f:SetTitle("")
    f:SetSize(560, 460)
    f:Center()
    f:MakePopup()
    f:DockPadding(16, 48, 16, 16)
    f.Paint = function(s, w, h)
        draw.RoundedBox(10, 0, 0, w, h, C.bg)
        draw.SimpleText(L.TabletTitle, "SWZP_uiBig", 16, 24, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if s.key == "" then draw.SimpleText(L.TabletEmpty, "SWZP_ui", w / 2, h / 2, C.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
    end
    if cfg.Tablet.Recharge then RechargeAll(f) end
    f.body = f:Add("DScrollPanel")
    f.body:Dock(FILL)
    f.nextAsk = CurTime() + 2
    f.Think = function(s)
        if s.nextAsk > CurTime() then return end
        s.nextAsk = CurTime() + 2
        AskTablet(true)
    end
    return f
end

net.Receive("SWZPrinter_Tablet", function()
    local refresh, list, key = net.ReadBool(), {}, ""
    for _ = 1, net.ReadUInt(6) do
        local r = {index = net.ReadUInt(13), tier = net.ReadString(), money = net.ReadUInt(32), max = net.ReadUInt(32), battery = net.ReadUInt(7), temp = net.ReadUInt(10),
            hp = net.ReadUInt(7), running = net.ReadBool(), broken = net.ReadBool()}
        if SWZPrinter.Tier[r.tier] then
            list[#list + 1] = r
            key = key .. r.index .. r.tier .. ","
        end
    end
    if not IsValid(tablet) then
        if refresh then return end
        tablet = OpenTablet()
    end
    if tablet.key ~= key then
        tablet.key, tablet.rows = key, {}
        tablet.body:Clear()
        for i, r in ipairs(list) do tablet.rows[i] = TabletRow(tablet.body, r) end
    end
    for i, r in ipairs(list) do tablet.rows[i].data = r end
end)
