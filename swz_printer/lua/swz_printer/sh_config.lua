--[[-----------------------------------------------------------------------------------------------------------------------------
    SWZ PRINTER v1.3 : FICHIER DE CONFIGURATION
    Tous les réglages sont ici. Après chaque changement : redémarre le serveur (les joueurs se reconnectent).
    Ne supprime aucune ligne : si tu veux désactiver une option, mets false ou 0 à la place.
    Pour garder tes réglages lors des mises à jour : crée lua/swz_printer_custom.lua dans un AUTRE addon et mets-y seulement
    ce que tu changes, par exemple :  SWZPrinter.Config.Health = 200
    Les couleurs s'écrivent Color(rouge, vert, bleu) avec des valeurs de 0 à 255.
-------------------------------------------------------------------------------------------------------------------------------]]

SWZPrinter = SWZPrinter or {}

SWZPrinter.Config = {

    ---------------------------------------------------------------------------------------------------------------------------
    -- GÉNÉRAL
    ---------------------------------------------------------------------------------------------------------------------------

    -- Langue de l'écran et des messages / Screen and message language : "fr" ou/or "en".
    -- Les textes sont dans swz_printer/languages/ / Texts are in swz_printer/languages/ (un fichier par langue / one file per language).
    Language = "fr",

    -- Nom de la catégorie dans le menu Q (onglet Entities).
    Category = "SWZ Printer",

    -- true : seuls les admins peuvent sortir une imprimante depuis le menu Q. Les joueurs passent par le F4 (voir Shop).
    AdminOnlySpawn = true,

    -- Nombre maximum d'imprimantes par joueur, tous paliers confondus (s'ajoute à la limite "limit" de chaque palier). 0 = pas de limite.
    -- Les admins peuvent dépasser cette limite avec le menu Q, pas avec le F4.
    MaxPerPlayer = 5,

    -- Symbole affiché devant les montants (écran de l'imprimante et messages).
    Currency = "$",

    -- Modèle 3D de l'imprimante. FallbackModel est utilisé si le modèle perso est introuvable sur le serveur.
    Model = "models/swz/printer.mdl",
    FallbackModel = "models/props_c17/consolebox01a.mdl",

    ---------------------------------------------------------------------------------------------------------------------------
    -- BOUTIQUE F4 (DarkRP)
    ---------------------------------------------------------------------------------------------------------------------------
    Shop = {
        -- true : chaque imprimante de la liste Tiers est ajoutée au F4. false : seulement le menu Q.
        Enabled = true,

        -- Les commandes de chat sont "préfixe" + identifiant du palier. Exemple : /buyprinterbronze
        CommandPrefix = "buyprinter",

        -- Champs DarkRP ajoutés à CHAQUE imprimante, par exemple pour la réserver à des métiers ou à une catégorie du F4 :
        --     Extra = function() return {allowed = {TEAM_GANG, TEAM_MOB}, category = "Printers"} end,
        -- (garde bien "function() return ... end" : sans ça les métiers n'existent pas encore et personne ne peut acheter.)
        -- (la catégorie doit exister dans DarkRP, sinon laisse vide.)
        Extra = {},
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- VIE ET DESTRUCTION
    ---------------------------------------------------------------------------------------------------------------------------

    -- Points de vie d'une imprimante (les dégâts reçus les font baisser ; à 0 elle est détruite).
    Health = 100,

    -- Récompense versée par DarkRP à celui qui détruit/saisit l'imprimante (si ton DarkRP la gère).
    SeizeReward = 950,

    -- true : une imprimante plongée dans l'eau est détruite.
    DestroyInWater = true,

    -- true : à la destruction, l'argent stocké tombe au sol en sac d'argent. false : il est perdu.
    DropMoneyOnDestroy = true,

    -- true : effet d'explosion à la destruction.
    ExplosionOnDestroy = true,

    ---------------------------------------------------------------------------------------------------------------------------
    -- ALERTES AU PROPRIÉTAIRE
    ---------------------------------------------------------------------------------------------------------------------------
    Alerts = {
        -- true : le propriétaire est prévenu quand quelqu'un d'autre retire son argent (sans dire qui).
        Theft = true,

        -- true : le propriétaire est prévenu quand quelqu'un d'autre abîme son imprimante.
        Attack = true,

        -- Délai minimum entre deux alertes d'attaque pour un même joueur, en secondes.
        AttackCooldown = 30,
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- CODE PIN ET PIRATAGE
    -- Le propriétaire choisit un code (bouton MENU) : l'imprimante se verrouille aussitôt, puis avec le cadenas de l'écran.
    -- Verrouillée, elle demande le code à tout le monde, propriétaire compris. Ceux qui l'entrent peuvent l'utiliser, sauf les réglages.
    -- Les autres doivent réussir un mini-jeu de mémoire pour retirer l'argent, même sans code PIN.
    ---------------------------------------------------------------------------------------------------------------------------
    Pin = {
        -- Nombre d'essais avant blocage, et durée du blocage en secondes.
        MaxTries = 3,
        BlockTime = 60,

        -- Reverrouille toute seule une imprimante qui a un code, après ce nombre de secondes sans action. 0 = jamais.
        AutoLock = 30,
    },

    Hack = {
        -- false : pas de piratage. Sans code PIN tout le monde peut alors retirer l'argent, comme dans la v1.1.
        -- (avec OwnerOnlyWithdraw = true, le piratage est toujours désactivé.)
        Enabled = true,

        -- Nombre de cases à mémoriser (15 maximum) pour les paliers sans "hack" (voir Tiers), et durée d'affichage de chaque case, en secondes.
        Length = 6,
        ShowTime = 0.6,

        -- Temps pour refaire une suite de "Length" cases (adapté si le palier en a plus ou moins), puis temps pour retirer l'argent (une seule fois) après un piratage réussi, en secondes.
        AnswerTime = 15,
        AccessTime = 30,

        -- Attente avant un nouvel essai, en secondes.
        Cooldown = 15,

        -- true : le propriétaire est prévenu dès le début du piratage.
        Alert = true,
    },

    CoOwners = {
        -- Nombre maximum de copropriétaires par imprimante (20 maximum).
        Max = 3,

        -- true : l'argent retiré est partagé à parts égales entre le propriétaire et les copropriétaires connectés.
        Split = true,
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- SURCHAUFFE
    -- Les modes qui ont "overheat" (TURBO) chauffent de plus en plus. Trop chaud : panne ou incendie.
    ---------------------------------------------------------------------------------------------------------------------------
    Overheat = {
        Enabled = true,

        -- Température d'alerte au propriétaire, et température à partir de laquelle un incident peut arriver, en °C.
        Warn = 85,
        Critical = 95,

        -- Chance d'incident par seconde au-dessus de Critical (0.05 = 5 %), et part de ces incidents qui sont des incendies.
        Chance = 0.05,
        FireShare = 0.35,

        -- Durée d'une panne en secondes.
        BreakTime = 60,

        -- Durée d'un incendie en secondes, et dégâts par seconde sur l'imprimante.
        FireTime = 15,
        FireDamage = 4,

        -- Degrés perdus par minute quand l'imprimante n'est plus en mode "overheat".
        CoolDown = 12,

        -- Refroidisseur : prix, et chaleur restante une fois installé (0.35 = chauffe presque 3 fois moins vite).
        CoolerPrice = 2500,
        CoolerFactor = 0.35,
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- AMÉLIORATIONS ET RÉPARATION (bouton MENU de l'écran, onglet ACHATS)
    ---------------------------------------------------------------------------------------------------------------------------
    Upgrades = {
        -- Prix de chaque niveau, en multiple du prix d'achat de l'imprimante (0.4 = 40 %). Le nombre de prix donne le nombre de niveaux (4 maximum).
        Prices = {0.4, 0.7, 1.1},

        -- Effet PAR niveau (0.10 = 10 %). Mets 0 pour retirer une amélioration du menu.
        Speed = 0.10,      -- argent imprimé en plus
        Storage = 0.25,    -- stock maximum en plus
        Battery = 0.15,    -- batterie consommée en moins
        Armor = 0.15,      -- dégâts reçus en moins (sauf incendie de surchauffe)
    },

    Repair = {
        Enabled = true,

        -- Prix pour réparer de 0 à 100 %, en multiple du prix d'achat (une réparation partielle coûte au prorata).
        Price = 0.3,
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- ALARME ET ÉCRAN DE VEILLE
    ---------------------------------------------------------------------------------------------------------------------------
    Alarm = {
        -- Amélioration à acheter dans MENU > ACHATS : sirène et cadre rouge clignotant dès qu'un piratage commence.
        Enabled = true,
        Price = 3000,

        -- Durée en secondes, son ("" = sans son), volume (0 à 1) et portée (plus grand = s'entend de plus loin).
        Duration = 10,
        Volume = 0.5,
        Sound = "ambient/alarms/alarm_citizen_loop1.wav",
        SoundLevel = 65,
    },

    Saver = {
        -- Écran de veille quand aucun joueur n'est à moins de Distance unités depuis Delay secondes (pas si elle est verrouillée).
        Enabled = true,
        Distance = 200,
        Delay = 10,

        -- Texte affiché. "" = nom du serveur.
        Text = "",

        -- Logo à la place du texte : image PNG carrée, dossier materials/ non compris. Exemple : "monserveur/logo.png". "" = texte.
        -- L'image doit être téléchargée par les joueurs (addon Workshop ou FastDL).
        Logo = "",
        LogoSize = 260,
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- TABLETTE
    ---------------------------------------------------------------------------------------------------------------------------
    Tablet = {
        -- Voir ses imprimantes à distance (celles qui ont le module, acheté dans MENU > ACHATS), avec la commande de chat (en minuscules) ou swz_printers dans la console.
        Enabled = true,
        Command = "!printers",

        -- Prix du module à distance, à payer une fois par imprimante.
        Price = 2000,

        -- true : on peut recharger ses imprimantes à distance depuis la tablette, au même prix que sur place.
        Recharge = true,
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- APPARENCES
    ---------------------------------------------------------------------------------------------------------------------------
    -- Apparences proposées dans le menu. La première est celle par défaut. Ajoute les nouvelles à la FIN de la liste.
    -- accent : couleur des jauges et du nom | body + tint : couleur et force de la teinte du boîtier | theme : couleurs d'écran remplacées
    -- groups : (facultatif) réserve l'apparence à des groupes, par exemple groups = {"vip", "superadmin"}
    Skins = {
        {name = "Classique"},
        {name = "Néon", accent = Color(255, 60, 200), body = Color(120, 40, 160), tint = 0.6,
            theme = {bg = Color(14, 6, 26), card = Color(30, 14, 52), hi = Color(46, 22, 78), line = Color(60, 30, 96), ok = Color(0, 240, 220)}},
        {name = "Rétro", accent = Color(90, 255, 120), body = Color(170, 160, 120), tint = 0.5,
            theme = {bg = Color(4, 12, 6), card = Color(8, 24, 12), hi = Color(14, 40, 20), line = Color(20, 54, 28), text = Color(150, 255, 170), mute = Color(70, 150, 90), ok = Color(90, 255, 120)}},
        {name = "Or", accent = Color(255, 205, 80), body = Color(255, 190, 60), tint = 0.75,
            theme = {bg = Color(20, 15, 6), card = Color(38, 29, 12), hi = Color(56, 43, 18), line = Color(70, 55, 24)}},
        {name = "Carbone", accent = Color(220, 225, 235), body = Color(40, 42, 46), tint = 0.8,
            theme = {bg = Color(8, 8, 9), card = Color(20, 20, 22), hi = Color(32, 32, 35), line = Color(44, 44, 48)}},
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- COMMANDES SUR L'ÉCRAN
    ---------------------------------------------------------------------------------------------------------------------------

    -- État d'une imprimante neuve : true = allumée, false = éteinte.
    StartPowered = true,

    -- Mode d'une imprimante neuve : numéro dans la liste Modes plus bas (2 = NORMAL).
    DefaultMode = 2,

    -- true : seul le propriétaire (ou un admin, voir AdminBypass) peut allumer/éteindre et changer de mode.
    OwnerOnlyControl = true,

    -- true : les admins peuvent toujours tout commander, même sur l'imprimante d'un autre.
    AdminBypass = true,

    -- true : seul le propriétaire (et ceux qui ont le code) peut retirer l'argent. false : les autres aussi, en piratant (voir Hack).
    OwnerOnlyWithdraw = false,

    -- true : seul le propriétaire peut recharger la batterie.
    OwnerOnlyRecharge = false,

    -- Délai minimum entre deux actions d'un même joueur, en secondes (anti-spam).
    ActionCooldown = 0.4,

    ---------------------------------------------------------------------------------------------------------------------------
    -- TEMPÉRATURE
    ---------------------------------------------------------------------------------------------------------------------------

    -- Température de l'imprimante éteinte, en °C.
    AmbientTemp = 22,

    -- Vitesse à laquelle la température rejoint sa cible (0.05 = très lent, 0.5 = très rapide).
    HeatSpeed = 0.15,

    ---------------------------------------------------------------------------------------------------------------------------
    -- DISTANCES (en unités du jeu ; 1 mètre = environ 52 unités)
    ---------------------------------------------------------------------------------------------------------------------------
    Distance = {
        -- Distance maximale pour cliquer sur l'écran avec E.
        Use = 110,

        -- Jusqu'à cette distance : écran complet avec les textes. Au-delà : version simplifiée sans texte (jauges et couleurs).
        Detail = 250,

        -- Nombre maximum d'écrans complets affichés en même temps (les plus proches) ; les autres passent en version simplifiée.
        -- Plus petit = plus de FPS dans les bases remplies d'imprimantes. Les écrans à portée de clic restent toujours complets.
        MaxDetailed = 3,

        -- Au-delà de cette distance : l'écran n'est plus dessiné du tout.
        Max = 1500,

        -- Jusqu'à cette distance le ventilateur tourne.
        Fan = 1000,
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- ÉCRAN 3D POSÉ SUR LE DESSUS DU BOÎTIER
    ---------------------------------------------------------------------------------------------------------------------------
    Screen = {
        -- Dimensions du dessus du modèle perso, en unités : Length = avant-arrière, Width = gauche-droite.
        -- À modifier seulement si tu changes le modèle 3D. L'écran garde ses proportions et se cale dans ce rectangle.
        Length = 31.5,
        Width = 31.5,

        -- Taille de l'écran : 1 = remplit tout le dessus, 0.9 = 10 % plus petit, 1.05 = 5 % plus grand.
        Scale = 1,

        -- Décalage de l'écran sur le boîtier, en unités. OffsetX : vers l'avant (+) ou l'arrière (-). OffsetY : vers la gauche (+) ou la droite (-).
        OffsetX = 0,
        OffsetY = 0,

        -- Hauteur de l'écran au-dessus du sol du modèle (le verre du modèle perso est à 11.06).
        Height = 11.1,

        -- Vitesse des animations de l'écran (jauges, interrupteur, mode) : 1 = normal, 2 = deux fois plus vite, 0 = pas d'animation.
        AnimSpeed = 1,

        -- true : texte plus net vu de biais (filtre anisotrope). Mets false si tu constates des problèmes d'affichage.
        SharpText = true,
    },

    -- Teinte de la coque selon le palier : 0 = couleur d'origine, 0.3 = légère teinte, 0.6 = forte teinte.
    Tint = 0.3,

    ---------------------------------------------------------------------------------------------------------------------------
    -- VENTILATEUR ET LUMIÈRES
    ---------------------------------------------------------------------------------------------------------------------------
    Fan = {
        -- false : le ventilateur ne tourne jamais.
        Enabled = true,

        -- Nom de l'os du ventilateur dans le modèle 3D. Ne change que si ton modèle utilise un autre nom.
        Bone = "fan",

        -- Vitesse en degrés par seconde (600 = environ 1,7 tour par seconde).
        Speed = 600,

        -- Rapidité de la montée en vitesse au démarrage, et du ralentissement à l'arrêt (plus grand = plus rapide).
        SpinUp = 1.2,
        SpinDown = 0.4,
    },

    LEDs = {
        -- Les 3 voyants sur la face avant : vert = en marche, orange = stock plein, rouge = batterie vide.
        Enabled = true,

        -- Taille des voyants.
        Size = 3,
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- SONS
    ---------------------------------------------------------------------------------------------------------------------------
    Sounds = {
        -- Bruit de fonctionnement (joué en boucle quand l'imprimante imprime). "" = aucun bruit.
        Loop = "ambient/levels/labs/equipment_printer_loop1.wav",

        -- Portée du bruit de fonctionnement (plus grand = s'entend de plus loin ; 52 = discret).
        LoopLevel = 52,

        -- Son quand on clique sur un bouton de l'écran. "" = aucun son.
        Click = "buttons/button15.wav",
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- COULEURS DE L'ÉCRAN
    ---------------------------------------------------------------------------------------------------------------------------
    Theme = {
        bg = Color(12, 14, 19),        -- fond de l'écran
        card = Color(22, 26, 34),      -- fond des cartes
        hi = Color(32, 38, 50),        -- carte survolée
        line = Color(40, 46, 58),      -- fond des jauges
        text = Color(238, 241, 247),   -- texte principal
        mute = Color(128, 138, 156),   -- texte secondaire
        ok = Color(74, 214, 130),      -- vert : tout va bien
        warn = Color(255, 176, 56),    -- orange : attention
        bad = Color(255, 82, 82),      -- rouge : problème
        buttonText = Color(10, 12, 16),-- texte des boutons
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- MODES (boutons ECO / NORMAL / TURBO de l'écran)
    -- name : texte du bouton | rate : multiplicateur de production | drain : multiplicateur de consommation de batterie
    -- heat : degrés ajoutés à la température de fonctionnement | color : couleur du bouton sélectionné
    -- overheat : (facultatif) degrés gagnés chaque minute, voir Overheat
    -- Tu peux modifier, supprimer ou ajouter des modes (3 ou 4 recommandés, 12 maximum). DefaultMode donne le numéro du mode de départ.
    ---------------------------------------------------------------------------------------------------------------------------
    Modes = {
        {name = "ECO",    rate = 0.6, drain = 0.5, heat = -8, color = Color(74, 214, 130)},
        {name = "NORMAL", rate = 1,   drain = 1,   heat = 0,  color = Color(120, 170, 255)},
        {name = "TURBO",  rate = 1.5, drain = 1.8, heat = 16, overheat = 6, color = Color(255, 120, 60)},
    },

    ---------------------------------------------------------------------------------------------------------------------------
    -- LES IMPRIMANTES (PALIERS)
    --
    -- COMMENT AJOUTER UNE IMPRIMANTE
    --   1. Copie une ligne de la liste ci-dessous, colle-la juste avant l'accolade fermante "}" de Tiers.
    --   2. Change l'identifiant (id) : lettres minuscules sans espace, unique. Exemple : "emerald".
    --   3. Règle les chiffres (voir la légende), enregistre, redémarre le serveur. C'est tout.
    --      L'entité "swz_printer_emerald", la fiche du F4 (commande /buyprinteremerald) et l'entrée du menu Q sont créées toutes seules.
    --      Aucun autre fichier n'est à créer.
    --   4. Pour la supprimer : supprime sa ligne.
    --   5. Icône dans le menu Q : ajoute une image PNG de 256 x 256 nommée "swz_printer_<id>.png" (ex. swz_printer_emerald.png)
    --      dans le dossier materials/entities/ de ton addon Workshop (ou de cet addon). Sans image, la case du menu Q reste vide.
    --
    -- LÉGENDE
    --   id       identifiant technique (ne le change plus une fois l'imprimante en circulation : les imprimantes posées disparaîtraient)
    --   name     nom affiché (menu Q, F4 et écran) ; "Emerald" donne "Emerald Printer"
    --   color    couleur du palier (teinte du boîtier, du ventilateur et des accents de l'écran)
    --   price    prix d'achat au F4
    --   rate     argent imprimé par minute en mode NORMAL
    --   max      argent maximum stocké (l'imprimante s'arrête quand c'est plein)
    --   drain    pourcentage de batterie consommé par minute en mode NORMAL (7 = la batterie dure environ 14 minutes)
    --   recharge prix d'une recharge complète de 0 à 100 % (une recharge partielle coûte au prorata)
    --   heat     température de fonctionnement en °C en mode NORMAL
    --   limit    nombre maximum de cette imprimante par joueur (F4)
    --   hack     (facultatif) nombre de cases à mémoriser pour la pirater, 15 maximum (sinon Hack.Length)
    --   shop     (facultatif) champs DarkRP propres à cette imprimante, par exemple shop = function() return {allowed = {TEAM_GANG}} end
    --
    -- EXEMPLE : une imprimante Emerald très rentable mais chère.
    --   {id = "emerald", name = "Emerald", color = Color(60, 220, 140), price = 30000, rate = 1500, max = 45000, drain = 7, recharge = 3000, heat = 70, limit = 1},
    ---------------------------------------------------------------------------------------------------------------------------
    Tiers = {
        {id = "bronze",  name = "Bronze",  color = Color(205, 127, 80),  price = 1500,  rate = 120, max = 3600,  drain = 7, recharge = 200,  heat = 46, limit = 3, hack = 5},
        {id = "silver",  name = "Silver",  color = Color(190, 199, 214), price = 3500,  rate = 280, max = 8400,  drain = 7, recharge = 400,  heat = 52, limit = 3, hack = 6},
        {id = "gold",    name = "Gold",    color = Color(240, 190, 60),  price = 7000,  rate = 520, max = 15600, drain = 7, recharge = 800,  heat = 58, limit = 2, hack = 7},
        {id = "diamond", name = "Diamond", color = Color(110, 200, 255), price = 14000, rate = 900, max = 27000, drain = 7, recharge = 1600, heat = 64, limit = 2, hack = 8},
    },
}

SWZPrinter.Config.Lang = {}
for _, name in ipairs((file.Find("swz_printer/languages/*.lua", "LUA"))) do
    if SERVER then AddCSLuaFile("swz_printer/languages/" .. name) end
    include("swz_printer/languages/" .. name)
end

if file.Exists("swz_printer_custom.lua", "LUA") then
    local defaults = {}
    for k, v in pairs(SWZPrinter.Config) do defaults[k] = v end
    if SERVER then AddCSLuaFile("swz_printer_custom.lua") end
    include("swz_printer_custom.lua")
    for name, block in pairs(defaults) do
        local custom = SWZPrinter.Config[name]
        if istable(block) and istable(custom) and custom ~= block then
            for k, v in pairs(block) do
                if isstring(k) and custom[k] == nil then custom[k] = v end
            end
        end
    end
end

local en = SWZPrinter.Config.Lang.en
SWZPrinter.L = setmetatable({}, {__index = function(_, k) return (SWZPrinter.Config.Lang[SWZPrinter.Config.Language] or en)[k] or en[k] end})

function SWZPrinter.CanHack() return SWZPrinter.Config.Hack.Enabled and not SWZPrinter.Config.OwnerOnlyWithdraw end

function SWZPrinter.AnswerTime(n)
    local h = SWZPrinter.Config.Hack
    return h.AnswerTime * n / h.Length
end

function SWZPrinter.Money(n) return SWZPrinter.Config.Currency .. string.Comma(math.floor(n)) end

SWZPrinter.Tier = {}
for _, t in ipairs(SWZPrinter.Config.Tiers) do SWZPrinter.Tier[t.id] = t end

function SWZPrinter.GetModel()
    local c = SWZPrinter.Config
    return file.Exists(c.Model, "GAME") and c.Model or c.FallbackModel
end
