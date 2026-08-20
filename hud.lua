-- systems/hud.lua (CLIENT)
-- HUD toujours visible

-- Détruit TOUS les WebUI nommés "HUD" qui traînent (après reload)
for _, ui in pairs(WebUI.GetAll()) do
    if ui:GetName() == "HUD" then
        ui:Destroy()
    end
end

_G.hud_ui = nil

_G.hud_ui = WebUI("HUD", "file://UI/hud.html", WidgetVisibility.Visible)

-- ─── Mise à jour des stats (hp, mana, xp, niveau) ────────────────────────────
-- IMPORTANT : SubscribeRemote car envoyé par le SERVEUR via Events.CallRemote

Events.SubscribeRemote("UpdateHUD", function(hp, hp_max, mana, mana_max, niveau, xp, xp_max)
    if _G.hud_ui then
        _G.hud_ui:CallEvent("UpdateHUD", hp, hp_max, mana, mana_max, niveau, xp, xp_max)
    end
end)

-- ─── Mise à jour du nom et du genre ──────────────────────────────────────────

Events.SubscribeRemote("UpdateHUDNom", function(nom, genre)
    if _G.hud_ui then
        _G.hud_ui:CallEvent("UpdateHUDNom", nom, genre)
    end
end)

-- NOTE : l'event serveur "UpdateModeCombat" (Mains/Combat) est déjà relayé
-- vers le HUD depuis Client/systems/combat.lua (qui garde aussi l'état
-- local mode_combat pour le gating de la touche R) — pas besoin de le
-- réécouter ici.

-- ─── Demande les données au serveur dès que le HUD est prêt ─────────────────
-- Délai de 1s pour laisser le serveur réassocier le personnage après reload

_G.hud_ui:Subscribe("UIReady", function()
    Timer.SetTimeout(function()
        Events.CallRemote("RequestHUDData")
    end, 1000)
end)