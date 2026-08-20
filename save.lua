-- systems/save.lua (SERVEUR)
local save_file = "players.json"
local players_data = {}

local function LoadData()
    if not File.Exists(save_file) then
        players_data = {}
        print("[SAVE] Aucun fichier de sauvegarde, départ propre.")
        return
    end
    local file = File(save_file)
    if not file then players_data = {}; return end
    local content = file:Read(file:Size())
    file:Close()
    if not content or content == "" then players_data = {}; return end
    local parsed = JSON.parse(content)
    if parsed then
        players_data = parsed
        local count = 0
        for _ in pairs(players_data) do count = count + 1 end
        print("[SAVE] " .. count .. " personnage(s) chargé(s).")
    else
        players_data = {}
        print("[SAVE] Erreur de parsing JSON.")
    end
end

local function SaveData()
    local file = File(save_file, true)
    if file then
        file:Write(JSON.stringify(players_data))
        file:Close()
        print("[SAVE] Fichier écrit sur disque.")
    else
        print("[SAVE] ERREUR : impossible d'écrire le fichier !")
    end
end

-- Listes de clés dynamiques de l'arbre de progression (voir Server/systems/
-- competences.lua) : dupliquées ici (plutôt que Package.Require'd) pour que
-- save.lua n'ait aucune dépendance d'ordre de chargement — ce fichier est
-- toujours le 1er requis (voir Server/Index.lua). Si une branche est
-- ajoutée/renommée dans competences.lua, il faut penser à la refléter ici.
local STYLES_ATTAQUE   = { "Poing", "Pied", "TCG" }
local COLONNES_STATS   = { "Force", "Robustesse", "Agilite", "Endurance" }
local BRANCHES_DEFENSE = { "Parade", "Esquive" }
local BRANCHES_COMBO   = { "Enchainement", "Rupture" }

function SavePlayer(player, character)
    local account_id = tostring(player:GetAccountID())
    local nom = character:GetValue("nom") or "Inconnu"

    local data = {
        -- Identité
        nom      = nom,
        genre    = character:GetValue("genre")    or "Homme",
        taille   = character:GetValue("taille")   or 170,
        -- Stats vitales
        hp       = character:GetValue("hp")       or 200,
        hp_max   = character:GetValue("hp_max")   or 200,
        mana     = character:GetValue("mana")     or 100,
        mana_max = character:GetValue("mana_max") or 100,
        -- Survie (faim/stamina — voir Server/systems/survie.lua)
        faim     = character:GetValue("faim")     or 100,
        stamina  = character:GetValue("stamina")  or 100,
        -- Progression (niveau/xp + points de compétence disponibles)
        niveau   = character:GetValue("niveau")   or 1,
        xp       = character:GetValue("xp")       or 0,
        xp_max   = character:GetValue("xp_max")   or 100,
        points_dispo = character:GetValue("points_dispo") or 0,
        -- Grade (gang/job)
        job      = character:GetValue("job")      or "",
        royaume  = character:GetValue("royaume")  or "",
        resistance = character:GetValue("resistance") or 0,
    }

    -- Arbre de progression (F4) : un champ par branche, voir Server/systems/
    -- competences.lua → InitCompetences pour la restauration au chargement.
    for _, style in ipairs(STYLES_ATTAQUE) do
        local cle = "tier_" .. style
        data[cle] = character:GetValue(cle) or 0
    end
    for _, col in ipairs(COLONNES_STATS) do
        local cle = "stat_" .. col
        data[cle] = character:GetValue(cle) or 0
    end
    for _, br in ipairs(BRANCHES_DEFENSE) do
        local cle = "def_" .. br
        data[cle] = character:GetValue(cle) or 0
    end
    for _, br in ipairs(BRANCHES_COMBO) do
        local cle = "combo_" .. br
        data[cle] = character:GetValue(cle) or 0
    end

    players_data[account_id] = data

    SaveData()
    print("[SAVE] Sauvegardé → " .. nom .. " (id=" .. account_id .. ")")
end

function GetPlayerData(player)
    local account_id = tostring(player:GetAccountID())
    print("[SAVE] Recherche id=" .. account_id)
    local data = players_data[account_id]
    if data then
        print("[SAVE] Trouvé → " .. tostring(data.nom))
    else
        print("[SAVE] Aucune donnée trouvée.")
    end
    return data
end

LoadData()
Package.Export("SavePlayer",    SavePlayer)
Package.Export("GetPlayerData", GetPlayerData)