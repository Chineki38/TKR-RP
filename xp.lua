-- systems/xp.lua (CLIENT)
-- Affiche les notifications de level up

-- ─── Notification Level Up ───────────────────────────────────────────────────

Events.SubscribeRemote("LevelUp", function(niveau, levels_gagnes, points_dispo)
    print("[XP-CLIENT] Level up ! Niveau " .. tostring(niveau))

    if _G.levelup_ui then
        _G.levelup_ui:Destroy()
        _G.levelup_ui = nil
    end

    _G.levelup_ui = WebUI("LevelUp", "file://UI/levelup.html", WidgetVisibility.Visible)

    Timer.SetTimeout(function()
        if _G.levelup_ui then
            _G.levelup_ui:CallEvent("ShowLevelUp", niveau, levels_gagnes, points_dispo)
        end
    end, 200)

    -- Disparaît automatiquement après 4 secondes
    Timer.SetTimeout(function()
        if _G.levelup_ui then
            _G.levelup_ui:Destroy()
            _G.levelup_ui = nil
        end
    end, 4500)
end)