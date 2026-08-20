-- systems/radial.lua (CLIENT)
-- Menu contextuel : appuyer sur E en visant un autre joueur ouvre un menu
-- (Se présenter/Voir le profil/Défier + actions de gang réservées aux
-- chefs) affiché sur le côté GAUCHE de l'écran. La molette fait défiler les
-- options, le clic gauche confirme celle survolée, un nouvel appui sur E
-- (ou 6s d'inactivité) ferme le menu sans rien faire.
--
-- NOTE DE CONCEPTION : une souris libre suivie en survol (comme une vraie
-- roulette façon GMod) suppose que le curseur soit "dégagé" pendant que E
-- est maintenu, ce qui n'est PAS confirmé dans ce moteur (le mouvement
-- souris pourrait rester capté par la caméra FPS — même catégorie de piège
-- que "MouseScrollUp/Down" documentés mais non fonctionnels). Ce fichier
-- réutilise donc volontairement le mécanisme scroll+clic déjà vérifié en
-- jeu pour le menu Mode Combat (Client/systems/combat.lua), qui ne dépend
-- d'aucun curseur libre.

local PORTEE_RADIAL = 350  -- unités ; doit rester cohérent avec Server/systems/radial.lua

for _, ui in pairs(WebUI.GetAll()) do
    if ui:GetName() == "Radial" then
        ui:Destroy()
    end
end
_G.radial_ui = WebUI("Radial", "file://UI/radial.html", WidgetVisibility.Visible)

_G.radial_ouvert = false   -- exposé globalement : combat.lua l'utilise pour ignorer scroll/clic pendant que ce menu est ouvert
local en_attente = false   -- true entre l'envoi de "OpenRadial" et la réponse serveur "ShowRadial"
local cible_id_actuelle = nil
local cible_nom_actuelle = nil
local actions_actuelles = {}  -- liste reçue du serveur : { {action, icon, label}, ... }
local browse_index = 1
local radial_gen = 0  -- compteur de génération pour l'auto-fermeture (mêmes principes que combat.lua)

-- ─── Trace : trouve un personnage visé par la caméra, à portée ───────────────
-- ReturnEntity DOIT être explicitement demandé dans trace_mode, sinon le
-- champ "Entity" du résultat reste vide même quand Success = true (piège
-- confirmé dans le schéma StaticClasses/Trace.json : TraceMode est un champ
-- de bits à composer, pas un simple "trace complète oui/non").
local function TrouverCible()
    local player = Client.GetLocalPlayer()
    if not player then return nil end
    local character = player:GetControlledCharacter()
    if not character then return nil end

    local origine = player:GetCameraLocation()
    local rotation = player:GetCameraRotation()
    local destination = origine + rotation:GetForwardVector() * PORTEE_RADIAL

    local hit = Trace.LineSingle(origine, destination, CollisionChannel.Pawn, TraceMode.ReturnEntity, { character })
    if not hit or not hit.Success or not hit.Entity then return nil end
    if not hit.Entity:IsA(Character) then return nil end
    if hit.Entity == character then return nil end

    return hit.Entity:GetID()
end

local function ConstruireItemsUI(actions)
    local items = {}
    for _, a in ipairs(actions) do
        table.insert(items, { icon = a.icon, label = a.label })
    end
    return items
end

local function FermerRadial()
    _G.radial_ouvert = false
    en_attente = false
    cible_id_actuelle = nil
    cible_nom_actuelle = nil
    actions_actuelles = {}
    browse_index = 1
    radial_gen = radial_gen + 1
    if _G.radial_ui then
        _G.radial_ui:CallEvent("HideRadial")
    end
end

-- Réponse serveur à "OpenRadial" : le serveur a déjà tout revalidé et ne
-- renvoie que les actions réellement permises.
Events.SubscribeRemote("ShowRadial", function(cible_id, cible_nom, actions)
    if not en_attente or cible_id ~= cible_id_actuelle then return end -- réponse obsolète/annulée entretemps

    en_attente = false
    _G.radial_ouvert = true
    cible_nom_actuelle = cible_nom
    actions_actuelles = actions or {}
    browse_index = 1

    if _G.radial_ui then
        _G.radial_ui:CallEvent("ShowRadial", cible_nom_actuelle, ConstruireItemsUI(actions_actuelles), browse_index)
    end

    -- Auto-fermeture après 6s d'inactivité
    radial_gen = radial_gen + 1
    local generation_actuelle = radial_gen
    Timer.SetTimeout(function()
        if _G.radial_ouvert and generation_actuelle == radial_gen then
            FermerRadial()
        end
    end, 6000)
end)

-- ─── Touche E : ouvre / ferme le menu ────────────────────────────────────────

Input.Register("MenuContextuel", "E")

Input.Bind("MenuContextuel", InputEvent.Pressed, function()
    if _G.selection_ui or _G.creation_ui or _G.competences_ui or _G.admin_ui or _G.journal_ui then return end
    if _G.combat_browsing then return end -- évite un conflit si le menu Mode Combat est en cours de défilement

    if _G.radial_ouvert then
        FermerRadial()
        return
    end
    if en_attente then return end

    local cible_id = TrouverCible()
    if not cible_id then return end

    en_attente = true
    cible_id_actuelle = cible_id
    Events.CallRemote("OpenRadial", cible_id)
end)

-- ─── Molette : fait défiler les options tant que le menu est ouvert ──────────

Input.Subscribe("MouseScroll", function(mouse_x, mouse_y, delta)
    if not _G.radial_ouvert then return end
    if not delta or delta == 0 then return end

    local n = #actions_actuelles
    if n == 0 then return end

    browse_index = ((browse_index - 1 + (delta > 0 and 1 or -1)) % n) + 1

    if _G.radial_ui then
        _G.radial_ui:CallEvent("ShowRadial", cible_nom_actuelle, ConstruireItemsUI(actions_actuelles), browse_index)
    end

    -- Relance le délai d'auto-fermeture
    radial_gen = radial_gen + 1
    local generation_actuelle = radial_gen
    Timer.SetTimeout(function()
        if _G.radial_ouvert and generation_actuelle == radial_gen then
            FermerRadial()
        end
    end, 6000)
end)

-- ─── Clic gauche : confirme l'option survolée ────────────────────────────────
-- Enregistré sous un nom distinct de "ClicAttaque" (combat.lua) mais sur la
-- même touche physique : les deux callbacks se déclenchent au même clic,
-- combat.lua ignore le sien tant que _G.radial_ouvert est vrai (voir le
-- garde ajouté dans Client/systems/combat.lua).

Input.Register("ConfirmerRadial", "LeftMouseButton")
Input.Bind("ConfirmerRadial", InputEvent.Pressed, function()
    if not _G.radial_ouvert then return end

    local item = actions_actuelles[browse_index]
    if item and cible_id_actuelle then
        Events.CallRemote("RadialAction", cible_id_actuelle, item.action)
    end

    FermerRadial()
end)