-- systems/journal.lua (CLIENT)
-- Touche B : Journal Jutsu plein écran — VOIR toutes les techniques
-- (débloquées ou non, tous styles confondus) et glisser celles débloquées
-- dans la barre d'attaque (slots 1-6). On n'apprend RIEN ici : ce fichier ne
-- dépense aucun point, il ne fait que lire l'état envoyé par le serveur
-- (RequestJournal/OpenJournal, Server/systems/jobs.lua) et gérer
-- l'équipement local des slots.
--
-- Anciennement une partie de systems/competences.lua (avant la refonte du
-- menu F4 en écran de progression à arbre de nœuds) — voir competences.lua
-- pour la partie "apprentissage".

local pending_data = nil

-- Cache de la dernière liste de techniques DÉBLOQUÉES reçue (tous styles
-- confondus, avec leur champ .style) — utilisée pour valider un
-- AssignerSlot (on ne peut pas équiper une technique verrouillée), séparée
-- du catalogue complet (qui inclut aussi les techniques verrouillées,
-- affichées grisées dans la grille).
local dernier_sorts_disponibles = {}

-- Slots d'équipement 1-6 : { [1] = {index, style, nom, degats, mana, desc}, ... }
-- Vit uniquement côté client (pas sauvegardé serveur pour l'instant — se
-- réinitialise à la reconnexion, comme sort_actif dans combat.lua).
local slots_equipes = {}

-- Pousse l'état des slots vers le HUD (barre d'attaque visible en mode
-- Combat, voir Client/UI/hud.html) à chaque changement.
local function SyncSlotsVersHUD()
    if _G.hud_ui then
        _G.hud_ui:CallEvent("UpdateSlots", slots_equipes)
    end
end

-- Exposé pour que Client/systems/hud.lua (ou tout autre système) puisse lire
-- les slots sans dupliquer l'état.
function GetSlotsEquipesClient()
    return slots_equipes
end

-- ─── Ouverture ───────────────────────────────────────────────────────────────

local function OpenJournal(catalogue, sorts)
    dernier_sorts_disponibles = sorts or {}

    if _G.journal_ui then
        _G.journal_ui:Destroy()
        _G.journal_ui = nil
    end

    pending_data = { catalogue = catalogue or {}, sorts = dernier_sorts_disponibles }

    _G.journal_ui = WebUI("Journal", "file://UI/journal.html", WidgetVisibility.Visible)
    _G.journal_ui:SetFocus()
    Input.SetMouseEnabled(true)

    _G.journal_ui:Subscribe("UIReady", function()
        if _G.journal_ui and pending_data then
            _G.journal_ui:CallEvent("SetJournal", pending_data.catalogue, pending_data.sorts, slots_equipes)
            pending_data = nil
        end
    end)

    -- Le joueur assigne une technique débloquée à un slot 1-6
    _G.journal_ui:Subscribe("AssignerSlot", function(slot_num, sort_index, sort_style)
        local trouve = nil
        for _, s in pairs(dernier_sorts_disponibles) do
            if s.index == sort_index and s.style == sort_style then
                trouve = s
                break
            end
        end
        if not trouve then
            print("[JOURNAL] Technique introuvable/pas débloquée (style=" .. tostring(sort_style) .. ", index=" .. tostring(sort_index) .. ")")
            return
        end
        slots_equipes[slot_num] = trouve
        print("[JOURNAL] Slot " .. slot_num .. " ← " .. trouve.nom)
        if _G.journal_ui then
            _G.journal_ui:CallEvent("RefreshSlots", slots_equipes)
        end
        SyncSlotsVersHUD()
    end)

    -- Le joueur retire une technique d'un slot
    _G.journal_ui:Subscribe("DesequiperSlot", function(slot_num)
        slots_equipes[slot_num] = nil
        if _G.journal_ui then
            _G.journal_ui:CallEvent("RefreshSlots", slots_equipes)
        end
        SyncSlotsVersHUD()
    end)

    -- Le joueur ferme le menu
    _G.journal_ui:Subscribe("FermerJournal", function()
        _CloseJournal()
    end)
end

function _CloseJournal()
    pending_data = nil
    if _G.journal_ui then
        _G.journal_ui:Destroy()
        _G.journal_ui = nil
    end
    Input.SetMouseEnabled(false)
end

-- ─── Événements serveur ──────────────────────────────────────────────────────

Events.SubscribeRemote("OpenJournal", function(catalogue, sorts)
    print("[JOURNAL] OpenJournal reçu.")
    OpenJournal(catalogue, sorts)
end)

-- Resynchronise la liste des techniques débloquées si le journal est ouvert
-- au moment où le serveur renvoie une mise à jour (ex: déblocage dans F4
-- pendant que B est resté ouvert sur un autre écran — cas rare mais géré).
Events.SubscribeRemote("UpdateSorts", function(sorts)
    dernier_sorts_disponibles = sorts or {}
    if _G.journal_ui then
        _G.journal_ui:CallEvent("RefreshDisponibles", dernier_sorts_disponibles)
    end
end)

-- ─── Touche B (ouvre/ferme le journal) ───────────────────────────────────────

Input.Register("JournalMenu", "B")

Input.Bind("JournalMenu", InputEvent.Pressed, function()
    if _G.creation_ui or _G.selection_ui or _G.competences_ui or _G.admin_ui then return end
    if _G.radial_ouvert then return end

    if _G.journal_ui then
        _CloseJournal()
    else
        Events.CallRemote("RequestJournal")
    end
end)

-- ─── Touches 1-6 : équipent directement le slot correspondant ───────────────
-- Actives en permanence (pas seulement journal ouvert), comme R/molette dans
-- Client/systems/combat.lua — permet de changer de technique en plein combat
-- sans ouvrir B, une fois les slots configurés une première fois.
-- ⚠️ Noms de touches "One".."Six" non testés en jeu (calqués sur l'énum
-- EKeys d'Unreal) — si le serveur log un WARNING "unknown Key" comme pour
-- MouseScrollUp/Down (voir combat-system-guide.md), il faudra les remplacer
-- par le nom exact que nanos world attend.

local TOUCHES_SLOTS = { "One", "Two", "Three", "Four", "Five", "Six" }

for i, touche in ipairs(TOUCHES_SLOTS) do
    local slot_num = i
    local input_name = "Slot" .. slot_num
    Input.Register(input_name, touche)
    Input.Bind(input_name, InputEvent.Pressed, function()
        if _G.selection_ui or _G.creation_ui or _G.competences_ui or _G.admin_ui or _G.journal_ui then return end
        if _G.radial_ouvert then return end

        local sort = slots_equipes[slot_num]
        if not sort then
            print("[JOURNAL] Slot " .. slot_num .. " vide.")
            return
        end
        if EquiperTechniqueSlot then
            EquiperTechniqueSlot(sort)
        end
    end)
end