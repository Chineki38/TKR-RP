-- systems/combat.lua (CLIENT)
-- Sélection du mode (Mains/Combat) et des techniques à la molette : la
-- molette fait défiler un menu affiché sur le côté droit de l'écran (pas de
-- changement appliqué tant que ce n'est pas confirmé), le clic gauche
-- confirme le choix survolé dans le menu — ou, si le menu n'est pas ouvert,
-- lance la technique actuellement active (comme un bouton d'attaque, au
-- même titre que R).

local sorts_disponibles = {}  -- { index, nom, degats, mana, desc }
local sort_actif = nil        -- technique actuellement sélectionnée (nil = aucune)
local mode_combat = false     -- "Mains" (false) ou "Combat" (true)
local cycle_index = 1         -- position CONFIRMÉE dans le cycle (1 = Mains)

-- ─── Menu latéral (molette) ──────────────────────────────────────────────────

for _, ui in pairs(WebUI.GetAll()) do
    if ui:GetName() == "ModeIndicator" then
        ui:Destroy()
    end
end
_G.mode_indicator_ui = WebUI("ModeIndicator", "file://UI/mode-indicator.html", WidgetVisibility.Visible)

local browsing = false   -- true tant que le menu est ouvert (en cours de scroll, pas encore confirmé)
local browse_index = 1   -- position SURVOLÉE (pas encore confirmée) pendant le browsing
local browse_gen = 0     -- compteur de génération pour invalider les timers d'auto-fermeture obsolètes

-- ─── Demande les sorts au serveur au démarrage ────────────────────────────────

local ResyncCycleIndex  -- forward declaration (utilisée avant sa définition ci-dessous)

-- Le serveur envoie désormais uniquement "sorts" : la liste agrégée de
-- toutes les techniques débloquées, tous styles confondus (modèle
-- multi-style, voir Server/systems/jobs.lua → GetSortsDisponiblesMultiStyle).
-- Chaque entrée porte son propre champ ".style" (nécessaire pour LancerSort,
-- qui ne peut plus déduire le style d'une seule valeur globale du
-- personnage). Les anciens paramètres magie/pages n'existent plus.
Events.SubscribeRemote("UpdateSorts", function(sorts)
    sorts_disponibles = sorts or {}

    -- Ne présélectionne plus automatiquement une technique : elle doit être
    -- choisie explicitement à la molette. On garde sort_actif s'il est
    -- toujours valide dans la nouvelle liste (même style), sinon on l'efface.
    if sort_actif then
        local toujours_valide = false
        for _, s in pairs(sorts_disponibles) do
            if s.index == sort_actif.index and s.style == sort_actif.style then
                toujours_valide = true
                break
            end
        end
        if not toujours_valide then sort_actif = nil end
    end

    print(string.format("[TECHNIQUE] %d technique(s) disponible(s) (tous styles confondus)", #sorts_disponibles))

    if _G.hud_ui then
        if sort_actif then
            _G.hud_ui:CallEvent("UpdateSortActif", sort_actif.nom, sort_actif.mana)
        else
            _G.hud_ui:CallEvent("UpdateSortActif")
        end
    end

    ResyncCycleIndex()
end)

-- ─── Notifications serveur ───────────────────────────────────────────────────

Events.SubscribeRemote("NotifJob", function(pages, magie, royaume, job)
    print(string.format("[GRADE] Palier %d | Style: %s | %s → %s", pages, magie, royaume, job))
    if _G.hud_ui then
        _G.hud_ui:CallEvent("NotifJob", pages, magie, royaume, job)
    end
    -- Redemande les techniques mises à jour
    Events.CallRemote("RequestSorts")
end)

Events.SubscribeRemote("HitEffect", function(degats)
    if _G.hud_ui then _G.hud_ui:CallEvent("HitEffect", degats) end
end)

Events.SubscribeRemote("Mort", function()
    if _G.hud_ui then _G.hud_ui:CallEvent("Mort") end
    print("[COMBAT] Tu es mort ! Respawn dans 5 secondes...")
end)

Events.SubscribeRemote("Respawn", function()
    if _G.hud_ui then _G.hud_ui:CallEvent("Respawn") end
    -- Redemande les sorts après respawn
    Events.CallRemote("RequestSorts")
end)

Events.SubscribeRemote("SortRefus", function(message)
    if _G.hud_ui then _G.hud_ui:CallEvent("SortRefus", message) end
    print("[TECHNIQUE] Refus : " .. tostring(message))
end)

-- Confirmation serveur du mode combat actuel (au changement, ou à la
-- resynchro après un reload de package / F8 admin).
Events.SubscribeRemote("UpdateModeCombat", function(actif)
    mode_combat = actif and true or false
    if _G.hud_ui then
        _G.hud_ui:CallEvent("UpdateModeCombat", mode_combat)
    end
    ResyncCycleIndex()
end)

Events.SubscribeRemote("EffetSort", function(magie, index_sort)
    print(string.format("[TECHNIQUE] Effet : %s (technique %d)", magie, index_sort))
end)

-- Particule d'impact sur la cible touchée (base ou technique) — le serveur
-- ne peut pas spawn de Particle répliqué, donc chaque client le fait
-- localement à réception de l'event, à la position du personnage touché.
Events.SubscribeRemote("PlayHitFX", function(cible_id, asset_particule)
    local cible = Character.GetByID(cible_id)
    if cible then
        Particle(cible:GetLocation(), Rotator(0, 0, 0), asset_particule)
    end
end)

-- ─── Cycle molette : Mains → Combat → technique 1 → technique 2 → ... ────────

-- Les techniques n'apparaissent plus dans le cycle molette : elle ne sert
-- plus qu'à basculer Mains/Combat. La sélection d'une technique précise se
-- fait désormais uniquement via EquiperTechniqueSlot (slots du Journal Jutsu
-- / touches 1-6), chaque technique ayant vocation à avoir sa propre
-- animation et ses propres spécificités (voir ANIMATIONS_PAR_TECHNIQUE côté
-- serveur) — un simple défilement à la molette n'a plus de sens ici.
local function ListeCycle()
    return {
        { type = "mains" },
        { type = "combat" },
    }
end

-- Construit la liste affichable côté UI (icône/label/sous-texte par entrée)
local function ConstruireListeUI(liste)
    local items = {}
    for _, item in ipairs(liste) do
        if item.type == "mains" then
            table.insert(items, { icon = "🤚", label = "Mains", sub = "Aucune attaque" })
        elseif item.type == "combat" then
            table.insert(items, { icon = "⚔️", label = "Combat", sub = "Aucune technique" })
        else
            table.insert(items, { icon = "🎯", label = item.sort.nom, sub = "⚡ " .. item.sort.mana })
        end
    end
    return items
end

-- Recale cycle_index sur l'état serveur actuel (mode_combat + sort_actif),
-- pour que le prochain scroll parte de la bonne position même après une
-- resynchro externe (reload, changement de grade, respawn...).
ResyncCycleIndex = function()
    local liste = ListeCycle()

    if not mode_combat then
        cycle_index = 1
        return
    end

    if sort_actif then
        for i, item in ipairs(liste) do
            if item.type == "sort" and item.sort.index == sort_actif.index and item.sort.style == sort_actif.style then
                cycle_index = i
                return
            end
        end
    end

    cycle_index = 2  -- Combat, sans technique active
end

-- Applique réellement une sélection (confirmée) : appel serveur + HUD
local function AppliquerSelection(item)
    if item.type == "mains" then
        if mode_combat then
            Events.CallRemote("SetModeCombat", false)
        end
        sort_actif = nil
        if _G.hud_ui then _G.hud_ui:CallEvent("UpdateSortActif") end

    elseif item.type == "combat" then
        if not mode_combat then
            Events.CallRemote("SetModeCombat", true)
        end
        sort_actif = nil
        if _G.hud_ui then _G.hud_ui:CallEvent("UpdateSortActif") end

    else
        local s = item.sort
        if not mode_combat then
            Events.CallRemote("SetModeCombat", true)
        end
        sort_actif = s
        if _G.hud_ui then _G.hud_ui:CallEvent("UpdateSortActif", s.nom, s.mana) end
        print("[TECHNIQUE] Technique sélectionnée : " .. s.nom)
    end
end

-- ─── Équipement direct depuis le menu Compétences (F4) ou touches 1-6 ────────
-- Permet d'activer une technique sans passer par le cycle molette (ex: clic
-- sur un slot dans le Journal Jutsu, ou touche numérique 1-6). Exposée en
-- global (pas de "local") pour que Client/systems/competences.lua puisse
-- l'appeler directement, comme _CloseSelection/_OpenSelectionForPlayer
-- ailleurs dans le projet.
function EquiperTechniqueSlot(sort)
    if not sort then return end
    if not mode_combat then
        Events.CallRemote("SetModeCombat", true)
    end
    sort_actif = sort
    if _G.hud_ui then _G.hud_ui:CallEvent("UpdateSortActif", sort.nom, sort.mana) end
    ResyncCycleIndex()
    print("[TECHNIQUE] Technique équipée (slot) : " .. sort.nom)
end

-- Donne accès en lecture à la liste des techniques débloquées du joueur
-- (envoyée par le serveur via "UpdateSorts" ci-dessus), pour que le Journal
-- Jutsu (Client/systems/competences.lua) sache lesquelles sont assignables à
-- un slot 1-6, sans dupliquer l'état ni refaire un aller-retour serveur.
function GetSortsDisponiblesClient()
    return sorts_disponibles
end

-- Ferme le menu latéral (sans rien appliquer si pas confirmé)
local function FermerMenu()
    browsing = false
    _G.combat_browsing = false
    browse_gen = browse_gen + 1
    if _G.mode_indicator_ui then
        _G.mode_indicator_ui:CallEvent("HideMenu")
    end
end

-- Ouvre le menu (s'il ne l'est pas déjà) et déplace la surbrillance d'un cran
local function ParcourirMenu(direction)
    if _G.selection_ui or _G.creation_ui or _G.competences_ui or _G.admin_ui or _G.journal_ui then return end
    if _G.radial_ouvert then return end -- évite un conflit avec le menu contextuel E (radial.lua)

    local liste = ListeCycle()
    local n = #liste
    if n == 0 then return end

    if not browsing then
        browse_index = cycle_index  -- repart de la sélection confirmée actuelle
    end
    browsing = true
    _G.combat_browsing = true

    browse_index = ((browse_index - 1 + direction) % n) + 1

    if _G.mode_indicator_ui then
        _G.mode_indicator_ui:CallEvent("ShowMenu", ConstruireListeUI(liste), browse_index)
    end

    -- Auto-fermeture après 2.5s d'inactivité (compteur de génération pour
    -- invalider les timers obsolètes plutôt que d'annuler un Timer)
    browse_gen = browse_gen + 1
    local generation_actuelle = browse_gen
    Timer.SetTimeout(function()
        if browsing and generation_actuelle == browse_gen then
            FermerMenu()
        end
    end, 2500)
end

-- Confirme l'entrée actuellement survolée dans le menu
local function ConfirmerMenu()
    local liste = ListeCycle()
    local item = liste[browse_index]
    if item then
        cycle_index = browse_index
        AppliquerSelection(item)
    end
    FermerMenu()
end

-- "MouseScrollUp"/"MouseScrollDown" ne sont PAS des clés valides pour
-- Input.Register/Input.Bind malgré ce qu'indique la doc (testé sur le vrai
-- serveur : "WARNING Registering Input ... for an unknown Key"). La molette
-- passe par l'event brut Input.Subscribe("MouseScroll", ...) à la place
-- (confirmé dans le schéma officiel StaticClasses/Input.json).
-- Petit debounce (150ms) pour éviter de sauter plusieurs crans d'un coup
-- sur les molettes "sensibles" (un seul cran = un seul changement de
-- surbrillance dans le menu).
local SCROLL_DEBOUNCE_MS = 150
local scroll_en_cooldown = false

Input.Subscribe("MouseScroll", function(mouse_x, mouse_y, delta)
    if scroll_en_cooldown then return end
    if not delta or delta == 0 then return end

    scroll_en_cooldown = true
    Timer.SetTimeout(function()
        scroll_en_cooldown = false
    end, SCROLL_DEBOUNCE_MS)

    ParcourirMenu(delta > 0 and 1 or -1)
end)

-- ─── Visée d'une technique (LancerSort) ──────────────────────────────────────
-- Historiquement "LancerSort" envoyait toujours cible_id = 0 (aucune visée
-- réelle) : les techniques ne touchaient donc jamais personne, seul l'effet
-- visuel jouait. Corrigé ici en réutilisant la même trace caméra que le
-- menu radial (Client/systems/radial.lua) — TraceMode.ReturnEntity doit
-- être passé explicitement, sinon le champ Entity du résultat reste vide
-- même en cas de succès (voir combat-system-guide.md, section Trace).

local PORTEE_ATTAQUE = 300  -- portée d'une technique, un peu plus longue qu'un coup de poing

local function TrouverCibleAttaque()
    local player = Client.GetLocalPlayer()
    if not player then return 0 end
    local character = player:GetControlledCharacter()
    if not character then return 0 end

    local origine = player:GetCameraLocation()
    local rotation = player:GetCameraRotation()
    local destination = origine + rotation:GetForwardVector() * PORTEE_ATTAQUE

    local hit = Trace.LineSingle(origine, destination, CollisionChannel.Pawn, TraceMode.ReturnEntity, { character })
    if not hit or not hit.Success or not hit.Entity then return 0 end
    if not hit.Entity:IsA(Character) then return 0 end
    if hit.Entity == character then return 0 end

    return hit.Entity:GetID()
end

-- ─── Cooldowns individuels par technique ──────────────────────────────────────
-- Miroir client de Server/systems/combat.lua → COOLDOWNS_PAR_TECHNIQUE : ne
-- sert qu'à l'affichage (durée réelle du voile HUD) et à un blocage local
-- immédiat, en plus du generique "attaque_cooldown" (600ms, anti-spam clic).
-- Le SERVEUR reste la seule source de vérité (refuse via "SortRefus" de
-- toute façon si ce miroir est désynchronisé ou contourné) — voir
-- Server/systems/combat.lua → COOLDOWNS_TECHNIQUE_ACTIFS.
local COOLDOWNS_PAR_TECHNIQUE = {
    Pied = {
        [5] = 30000, -- Rhino Trample : 30s (ms)
    },
}
local COOLDOWN_TECHNIQUE_DEFAUT_MS = 600

local function CooldownTechniqueMs(style, tier)
    local par_style = COOLDOWNS_PAR_TECHNIQUE[style]
    local ms = par_style and par_style[tier]
    return ms or COOLDOWN_TECHNIQUE_DEFAUT_MS
end

local cooldowns_technique_actifs = {}  -- [style.."_"..palier] = true pendant la recharge

-- ─── Clic gauche : confirme le menu s'il est ouvert, sinon attaque avec la
-- technique active (mode Combat uniquement — comme la touche R) ─────────────

local attaque_cooldown = false

Input.Register("ClicAttaque", "LeftMouseButton")
Input.Bind("ClicAttaque", InputEvent.Pressed, function()
    if _G.selection_ui or _G.creation_ui or _G.competences_ui or _G.admin_ui or _G.journal_ui then return end
    if _G.radial_ouvert then return end -- le menu contextuel E (radial.lua) gère ce clic lui-même

    if browsing then
        ConfirmerMenu()
        return
    end

    if attaque_cooldown then return end

    if not mode_combat then
        print("[COMBAT] Scroll la molette jusqu'à \"Combat\" pour pouvoir attaquer !")
        return
    end

    if not sort_actif then
        print("[COMBAT] Aucune technique sélectionnée (scroll pour en choisir une, ou touche R pour l'attaque de base)")
        return
    end

    local technique_key = sort_actif.style .. "_" .. sort_actif.index
    if cooldowns_technique_actifs[technique_key] then
        print("[COMBAT] " .. sort_actif.nom .. " est encore en recharge !")
        return
    end

    Events.CallRemote("LancerSort", sort_actif.index, sort_actif.style, TrouverCibleAttaque())

    -- Anime la barre d'attaque du HUD (voir Client/UI/hud.html) : durée
    -- réelle de CETTE technique (voir CooldownTechniqueMs plus haut), pas
    -- systématiquement 600ms — certaines techniques développées (ex: Rhino
    -- Trample, Pied 5) ont un cooldown bien plus long.
    local duree_cooldown = CooldownTechniqueMs(sort_actif.style, sort_actif.index)
    if _G.hud_ui then
        _G.hud_ui:CallEvent("SlotCooldown", sort_actif.nom, sort_actif.style, duree_cooldown)
    end

    cooldowns_technique_actifs[technique_key] = true
    Timer.SetTimeout(function()
        cooldowns_technique_actifs[technique_key] = nil
    end, duree_cooldown)

    attaque_cooldown = true
    Timer.SetTimeout(function()
        attaque_cooldown = false
    end, 600)
end)

-- ─── Touche R = Attaque de base ──────────────────────────────────────────────

Input.Register("AttaqueBase", "R")
Input.Bind("AttaqueBase", InputEvent.Pressed, function()
    if _G.selection_ui or _G.creation_ui or _G.competences_ui or _G.admin_ui or _G.journal_ui then return end
    if _G.radial_ouvert then return end
    if attaque_cooldown then return end
    if not mode_combat then
        print("[COMBAT] Scroll la molette jusqu'à \"Combat\" pour pouvoir attaquer !")
        return
    end

    -- Envoie l'attaque de base au serveur
    Events.CallRemote("AttaqueBase")

    -- Cooldown local pour éviter le spam (0.6s) — partagé avec le clic
    -- gauche (LancerSort) pour empêcher de contourner le cooldown en
    -- alternant les deux touches.
    attaque_cooldown = true
    Timer.SetTimeout(function()
        attaque_cooldown = false
    end, 600)
end)

-- Au chargement, redemande les sorts. Délai de 1s (même pattern que
-- "RequestHUDData" dans hud.lua) : appelé sans délai, ce Remote Event part
-- avant que le serveur ait fini d'associer le Player à cette connexion,
-- d'où l'erreur log confirmée en jeu :
-- "Player not found for Remote Event 'RequestSorts'. Maybe it was called
-- too early by the Client?" — sans conséquence grave ici (la liste de
-- techniques est de toute façon revalidée à chaque changement de grade/
-- mode), mais évitable proprement avec le même délai déjà utilisé ailleurs.
Timer.SetTimeout(function()
    Events.CallRemote("RequestSorts")
end, 1000)