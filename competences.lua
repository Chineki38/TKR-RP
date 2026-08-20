-- systems/competences.lua (CLIENT)
-- Touche F4 : écran de progression plein écran — le joueur y VOIT et
-- DÉBLOQUE des nœuds (Attaque/Stats/Défense/Combo) en dépensant ses points
-- de compétence. Rien ne s'équipe ici : équiper une technique débloquée
-- dans un slot 1-6 se fait depuis le Journal (touche B, systems/journal.lua).
--
-- Anciennement ce fichier gérait aussi le Journal Jutsu (avant la refonte
-- du menu F4 en écran de progression à arbre de nœuds, scindé en
-- systems/journal.lua pour la partie "voir/équiper").

local pending_data = nil

-- ─── Ouverture ───────────────────────────────────────────────────────────────

local function OpenCompetences(etat, sorts_catalogue, stats_catalogue, defense_catalogue, combo_catalogue)
    if _G.competences_ui then
        _G.competences_ui:Destroy()
        _G.competences_ui = nil
    end

    pending_data = {
        etat               = etat,
        sorts_catalogue    = sorts_catalogue,
        stats_catalogue    = stats_catalogue,
        defense_catalogue  = defense_catalogue,
        combo_catalogue    = combo_catalogue,
    }

    _G.competences_ui = WebUI("Competences", "file://UI/competences.html", WidgetVisibility.Visible)
    _G.competences_ui:SetFocus()
    Input.SetMouseEnabled(true)

    -- Attend que le HTML soit prêt
    _G.competences_ui:Subscribe("UIReady", function()
        if _G.competences_ui and pending_data then
            _G.competences_ui:CallEvent("SetProgression",
                pending_data.etat,
                pending_data.sorts_catalogue,
                pending_data.stats_catalogue,
                pending_data.defense_catalogue,
                pending_data.combo_catalogue
            )
            pending_data = nil
        end
    end)

    -- Le joueur clique "Débloquer" sur un nœud (categorie: "attaque"/
    -- "stats"/"defense"/"combo", branche: nom du style/colonne/branche)
    _G.competences_ui:Subscribe("DebloquerNoeud", function(categorie, branche)
        print("[COMP-CLIENT] Déblocage demandé : " .. tostring(categorie) .. "/" .. tostring(branche))
        Events.CallRemote("DebloquerNoeud", categorie, branche)
    end)

    -- Le joueur clique "Réinitialiser" sur une catégorie (respec) — relaie
    -- vers Server/systems/competences.lua → "ReinitialiserCategorie".
    _G.competences_ui:Subscribe("ReinitialiserCategorie", function(categorie)
        print("[COMP-CLIENT] Réinitialisation demandée : " .. tostring(categorie))
        Events.CallRemote("ReinitialiserCategorie", categorie)
    end)

    -- Le joueur ferme le menu
    _G.competences_ui:Subscribe("FermerCompetences", function()
        _CloseCompetences()
    end)
end

function _CloseCompetences()
    pending_data = nil
    if _G.competences_ui then
        _G.competences_ui:Destroy()
        _G.competences_ui = nil
    end
    Input.SetMouseEnabled(false)
end

-- ─── Événements serveur ──────────────────────────────────────────────────────

Events.SubscribeRemote("OpenCompetences", function(etat, sorts_catalogue, stats_catalogue, defense_catalogue, combo_catalogue)
    print("[COMP-CLIENT] OpenCompetences reçu.")
    OpenCompetences(etat, sorts_catalogue, stats_catalogue, defense_catalogue, combo_catalogue)
end)

-- Renvoyé après un déblocage réussi (DebloquerNoeud) : rafraîchit l'écran
-- déjà ouvert sans avoir à le refermer/rouvrir.
Events.SubscribeRemote("UpdateProgression", function(etat)
    if _G.competences_ui then
        _G.competences_ui:CallEvent("RefreshProgression", etat)
    end
end)

Events.SubscribeRemote("CompetenceRefus", function(message)
    print("[COMP-CLIENT] Refus : " .. tostring(message))
    if _G.competences_ui then
        _G.competences_ui:CallEvent("Refus", message)
    end
end)

-- ─── Touche F4 (ouvre/ferme le menu) ─────────────────────────────────────────

Input.Register("CompetencesMenu", "F4")

Input.Bind("CompetencesMenu", InputEvent.Pressed, function()
    if _G.creation_ui or _G.selection_ui or _G.journal_ui then return end

    if _G.competences_ui then
        _CloseCompetences()
    else
        Events.CallRemote("RequestCompetences")
    end
end)