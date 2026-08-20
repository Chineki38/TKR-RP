-- systems/survie.lua (CLIENT)
-- Faim et Stamina : capte Maj gauche (sprint) et relaie l'état au serveur ;
-- relaie les mises à jour serveur (UpdateSurvie) vers le HUD. Voir
-- Server/systems/survie.lua pour la logique complète (le serveur reste
-- seul autoritaire sur les valeurs) et la note sur pourquoi ce fichier
-- capte lui-même Maj gauche plutôt que de faire confiance à GetGaitMode().

Events.SubscribeRemote("UpdateSurvie", function(faim, stamina, stamina_max)
    if _G.hud_ui then
        _G.hud_ui:CallEvent("UpdateSurvie", faim, stamina, stamina_max)
    end
end)

-- ─── Touche Maj gauche : signale au serveur si le sprint est tenu ────────────
-- N'interfère pas avec le déplacement natif (Input.Register n'est qu'une
-- souscription additive, comme R/E/clic gauche déjà utilisés ailleurs dans
-- ce projet) : Maj gauche continue de faire sprinter le personnage
-- normalement, ce binding sert uniquement à informer le serveur.

Input.Register("Sprint", "LeftShift")

Input.Bind("Sprint", InputEvent.Pressed, function()
    Events.CallRemote("SetSprinting", true)
end)

Input.Bind("Sprint", InputEvent.Released, function()
    Events.CallRemote("SetSprinting", false)
end)