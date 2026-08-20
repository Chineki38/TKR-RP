-- systems/mannequin.lua (SERVEUR)
-- Mannequin d'entraînement : un Character sans joueur associé (donc pris en
-- charge par le contrôleur IA natif, qui le laisse simplement immobile —
-- aucun :MoveTo() n'est jamais appelé) qui encaisse les dégâts de l'attaque
-- de base ET des techniques sans jamais vraiment mourir. Pratique pour
-- tester des dégâts/combos sans dépendre d'un 2e joueur connecté.
--
-- Reste volontairement INDÉPENDANT de DonnerDegats/MortPersonnage
-- (Server/systems/combat.lua) : ces fonctions sont pensées pour de vrais
-- joueurs (HUD réseau, mort/respawn) — dupliquer une version minimale ici
-- évite tout risque de régression sur le combat PvP déjà vérifié en jeu.

local HP_MAX = 300
local REGEN_DELAI_MS = 3000  -- régénère à 100% 3s après le dernier coup encaissé (compteur de génération, même pattern que les timers d'auto-fermeture des menus)

local mannequins = {}  -- id (Entity) → { character, regen_gen }

local function EstMannequin(character)
    return character ~= nil and mannequins[character:GetID()] ~= nil
end

local function DonnerDegatsMannequin(character, attaquant_player, degats_bruts)
    local entry = mannequins[character:GetID()]
    if not entry then return end

    local hp = character:GetValue("hp") or HP_MAX
    local nouveau_hp = math.max(1, hp - degats_bruts)  -- ne meurt jamais vraiment
    character:SetValue("hp", nouveau_hp)

    if attaquant_player then
        Chat.SendMessage(attaquant_player, string.format("🥊 Mannequin : -%d (HP : %d/%d)", degats_bruts, nouveau_hp, HP_MAX))
    end
    Events.BroadcastRemote("PlayHitFX", character:GetID(), "blackclover::NS_Hit_Melee")

    entry.regen_gen = entry.regen_gen + 1
    local generation_actuelle = entry.regen_gen
    Timer.SetTimeout(function()
        local e = mannequins[character:GetID()]
        if e and e.regen_gen == generation_actuelle then
            character:SetValue("hp", HP_MAX)
        end
    end, REGEN_DELAI_MS)
end

-- Liste des mannequins à portée d'une position donnée (utilisé par
-- AttaqueBase dans combat.lua, même logique que la recherche de joueurs à
-- proximité déjà présente là-bas).
local function GetMannequinsProches(location, radius)
    local liste = {}
    for _, entry in pairs(mannequins) do
        if entry.character and entry.character:GetLocation():Distance(location) <= radius then
            table.insert(liste, entry.character)
        end
    end
    return liste
end

local function SpawnMannequin(location)
    local character = Character(location, Rotator(0, 0, 0), "nanos-world::SK_Male")
    character:SetValue("nom",        "Mannequin d'entraînement")
    character:SetValue("hp",         HP_MAX)
    character:SetValue("hp_max",     HP_MAX)
    character:SetValue("resistance", 0)
    mannequins[character:GetID()] = { character = character, regen_gen = 0 }
    print("[MANNEQUIN] Spawné (id=" .. character:GetID() .. ")")
    return character
end

-- ─── Commandes console ────────────────────────────────────────────────────
-- spawnmannequin : en crée un à côté du premier joueur connecté (position
-- fixe de secours si personne n'est connecté). removemannequins : détruit
-- tous les mannequins actifs. Même style que givebat/creation/getstats
-- dans commandes/armes.lua.

Server.Subscribe("Console", function(text)
    if text == "spawnmannequin" then
        local location = Vector(0, 0, 300)
        for _, p in pairs(Player.GetAll()) do
            local char = p:GetControlledCharacter()
            if char then
                location = char:GetLocation() + Vector(150, 0, 0)
            end
            break
        end
        SpawnMannequin(location)

    elseif text == "removemannequins" then
        local count = 0
        for id, entry in pairs(mannequins) do
            if entry.character then entry.character:Destroy() end
            mannequins[id] = nil
            count = count + 1
        end
        print("[MANNEQUIN] " .. count .. " mannequin(s) supprimé(s).")
    end
end)

Package.Export("EstMannequin",          EstMannequin)
Package.Export("DonnerDegatsMannequin", DonnerDegatsMannequin)
Package.Export("GetMannequinsProches",  GetMannequinsProches)