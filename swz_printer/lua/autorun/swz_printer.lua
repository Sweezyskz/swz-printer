AddCSLuaFile("swz_printer/sh_config.lua")
AddCSLuaFile("swz_printer/sh_loader.lua")
include("swz_printer/sh_config.lua")
include("swz_printer/sh_loader.lua")

local cfg = SWZPrinter.Config

if SERVER then
    AddCSLuaFile("swz_printer/cl_menu.lua")
    include("swz_printer/sv_access.lua")
    resource.AddWorkshop("3829228668")
else
    include("swz_printer/cl_menu.lua")
end

for _, t in ipairs(cfg.Tiers) do
    scripted_ents.Register({
        Type = "anim",
        Base = "swz_printer",
        Tier = t.id,
        PrintName = t.name .. " Printer",
        Category = cfg.Category,
        Spawnable = true,
        AdminOnly = cfg.AdminOnlySpawn,
    }, "swz_printer_" .. t.id)
end

local function AddShopFields(data, fields)
    if isfunction(fields) then fields = fields() end
    for k, v in pairs(fields or {}) do data[k] = v end
end

hook.Add("loadCustomDarkRPItems", "SWZPrinter", function()
    if not cfg.Shop.Enabled then return end
    for _, t in ipairs(cfg.Tiers) do
        local data = {
            ent = "swz_printer_" .. t.id,
            model = SWZPrinter.GetModel(),
            price = t.price,
            max = t.limit,
            cmd = cfg.Shop.CommandPrefix .. t.id,
        }
        AddShopFields(data, cfg.Shop.Extra)
        AddShopFields(data, t.shop)
        if istable(data.allowed) and next(data.allowed) == nil then
            ErrorNoHalt("[SWZ Printer] " .. t.name .. " : 'allowed' est vide, personne ne peut l'acheter. Utilise function() return {allowed = {TEAM_...}} end\n")
        end
        DarkRP.createEntity(t.name .. " Printer", data)
    end
end)
