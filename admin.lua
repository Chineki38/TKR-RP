-- systems/admin.lua (CLIENT)
-- Panel admin F8 : donner XP + assigner jobs/grades

local function OpenAdmin()
    if _G.admin_ui then
        _G.admin_ui:Destroy()
        _G.admin_ui = nil
    end

    _G.admin_ui = WebUI("Admin", "file://UI/admin.html", WidgetVisibility.Visible)
    _G.admin_ui:SetFocus()
    Input.SetMouseEnabled(true)

    -- HTML prêt → demande les deux listes
    _G.admin_ui:Subscribe("UIReady", function()
        if _G.admin_ui then
            Events.CallRemote("AdminRequestPlayers")
            Events.CallRemote("AdminRequestJobData")
        end
    end)

    -- ─── Onglet XP ───────────────────────────────────────────────────────────
    _G.admin_ui:Subscribe("GiveXP", function(nom, montant)
        print("[ADMIN] GiveXP → " .. tostring(nom) .. " x" .. tostring(montant))
        Events.CallRemote("AdminGiveXP", nom, montant)
    end)

    _G.admin_ui:Subscribe("RequestPlayers", function()
        Events.CallRemote("AdminRequestPlayers")
    end)

    -- ─── Onglet Jobs ─────────────────────────────────────────────────────────
    _G.admin_ui:Subscribe("SetJob", function(nom, grade, magie, royaume, job)
        print("[ADMIN] SetJob → " .. tostring(nom) .. " | " .. tostring(job) .. " | " .. tostring(magie))
        Events.CallRemote("AdminSetGrade", nom, grade, magie, royaume, job)
    end)

    _G.admin_ui:Subscribe("RequestJobData", function()
        Events.CallRemote("AdminRequestJobData")
    end)

    -- Réinitialisation totale d'un personnage (bouton rouge, danger zone) —
    -- relaie vers Server/systems/jobs.lua → "AdminReinitialiserPerso".
    _G.admin_ui:Subscribe("AdminReinitialiserPerso", function(nom)
        print("[ADMIN] Réinitialisation totale demandée → " .. tostring(nom))
        Events.CallRemote("AdminReinitialiserPerso", nom)
    end)

    -- ─── Fermeture ───────────────────────────────────────────────────────────
    _G.admin_ui:Subscribe("FermerAdmin", function()
        _CloseAdmin()
    end)
end

function _CloseAdmin()
    if _G.admin_ui then
        _G.admin_ui:Destroy()
        _G.admin_ui = nil
    end
    Input.SetMouseEnabled(false)
end

-- ─── Événements serveur → HTML ───────────────────────────────────────────────

-- Onglet XP
Events.SubscribeRemote("AdminPlayersList", function(liste)
    if _G.admin_ui then
        _G.admin_ui:CallEvent("AdminPlayersList", liste)
    end
end)

Events.SubscribeRemote("AdminXPSuccess", function(nom, montant)
    if _G.admin_ui then
        _G.admin_ui:CallEvent("AdminXPSuccess", nom, montant)
    end
end)

-- Onglet Jobs
Events.SubscribeRemote("AdminJobData", function(liste)
    if _G.admin_ui then
        _G.admin_ui:CallEvent("AdminJobData", liste)
    end
end)

Events.SubscribeRemote("AdminJobSuccess", function(nom, grade_nom)
    if _G.admin_ui then
        _G.admin_ui:CallEvent("AdminJobSuccess", nom, grade_nom)
    end
end)

Events.SubscribeRemote("AdminJobError", function(msg)
    if _G.admin_ui then
        _G.admin_ui:CallEvent("AdminJobError", msg)
    end
end)

-- ─── Touche F8 ───────────────────────────────────────────────────────────────

Input.Register("AdminPanel", "F8")

Input.Bind("AdminPanel", InputEvent.Pressed, function()
    if _G.creation_ui or _G.selection_ui or _G.competences_ui or _G.journal_ui then return end

    if _G.admin_ui then
        _CloseAdmin()
    else
        OpenAdmin()
    end
end)