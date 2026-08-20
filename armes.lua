-- systems/commandes/armes.lua (SERVEUR)
-- Toutes les commandes console : armes, debug, stats
-- Ajouter ici les nouvelles commandes sans toucher aux autres systèmes

Server.Subscribe("Console", function(text)

    -- ─── Batte de baseball ──────────────────────────────────────────────────
    if text == "givebat" then
        for _, player in pairs(Player.GetAll()) do
            local char = player:GetControlledCharacter()
            if not char then return end
            local arme = Melee(char:GetLocation() + Vector(0,0,50), Rotator(0,90,90), "myasset::SM_Bat_001_01", CollisionType.Normal, true, HandlingMode.SingleHandedMelee)
            arme:SetBaseDamage(50)
            arme:SetCooldown(0.5)
            arme:SetDamageSettings(0.3, 0.5)
            arme:AddAnimationCharacterUse("nanos-world::AM_Mannequin_Melee_Slash_Attack")
            char:PickUp(arme)
            print("[ARME] Batte donnée à " .. player:GetName())
        end

    -- ─── Chaîne ──────────────────────────────────────────────────────────────
    elseif text == "givechain" then
        for _, player in pairs(Player.GetAll()) do
            local char = player:GetControlledCharacter()
            if not char then return end
            local arme = Melee(char:GetLocation() + Vector(0,0,50), Rotator(0,90,90), "myasset::SM_Chain_001_01", CollisionType.Normal, true, HandlingMode.SingleHandedMelee)
            arme:SetBaseDamage(75)
            arme:SetCooldown(0.8)
            arme:SetDamageSettings(0.3, 0.5)
            arme:AddAnimationCharacterUse("nanos-world::AM_Mannequin_Melee_Slash_Attack")
            char:PickUp(arme)
            print("[ARME] Chaîne donnée à " .. player:GetName())
        end

    -- ─── Tuyau en fer ────────────────────────────────────────────────────────
    elseif text == "givepipe" then
        for _, player in pairs(Player.GetAll()) do
            local char = player:GetControlledCharacter()
            if not char then return end
            local arme = Melee(char:GetLocation() + Vector(0,0,50), Rotator(0,90,90), "myasset::SM_Pipe_001_01", CollisionType.Normal, true, HandlingMode.DoubleHandedMelee)
            arme:SetBaseDamage(120)
            arme:SetCooldown(1.2)
            arme:SetDamageSettings(0.5, 0.8)
            arme:AddAnimationCharacterUse("nanos-world::AM_Mannequin_Melee_Slash_Attack")
            char:PickUp(arme)
            print("[ARME] Tuyau donné à " .. player:GetName())
        end

    -- ─── Couteau ─────────────────────────────────────────────────────────────
    elseif text == "giveknife" then
        for _, player in pairs(Player.GetAll()) do
            local char = player:GetControlledCharacter()
            if not char then return end
            local arme = Melee(char:GetLocation() + Vector(0,0,50), Rotator(0,90,90), "myasset::SM_Knife_001_01", CollisionType.Normal, true, HandlingMode.SingleHandedMelee)
            arme:SetBaseDamage(30)
            arme:SetCooldown(0.3)
            arme:SetDamageSettings(0.2, 0.3)
            arme:AddAnimationCharacterUse("nanos-world::AM_Mannequin_Melee_Slash_Attack")
            char:PickUp(arme)
            print("[ARME] Couteau donné à " .. player:GetName())
        end

    -- ─── Casque (jeté au sol / ramassé pour cogner) ────────────────────────────
    elseif text == "givehelmet" then
        for _, player in pairs(Player.GetAll()) do
            local char = player:GetControlledCharacter()
            if not char then return end
            local arme = Melee(char:GetLocation() + Vector(0,0,50), Rotator(0,90,90), "myasset::SM_Helmet_001_01", CollisionType.Normal, true, HandlingMode.DoubleHandedMelee)
            arme:SetBaseDamage(40)
            arme:SetCooldown(0.6)
            arme:SetDamageSettings(0.3, 0.5)
            arme:AddAnimationCharacterUse("nanos-world::AM_Mannequin_Melee_Slash_Attack")
            char:PickUp(arme)
            print("[ARME] Casque donné à " .. player:GetName())
        end

    -- ─── Debug création ──────────────────────────────────────────────────────
    elseif text == "creation" then
        for _, player in pairs(Player.GetAll()) do
            Events.CallRemote("OpenCreation", player)
        end

    -- ─── Stats du personnage ──────────────────────────────────────────────────
    -- ⚠️ Depuis la refonte de l'arbre de compétences (F4, voir Server/systems/
    -- competences.lua), les 5 anciennes stats (force/rage/endurance/vitesse/
    -- mana_comp) n'existent plus : elles sont remplacées par l'arbre "Stats"
    -- (stat_Force/stat_Robustesse/stat_Agilite/stat_Endurance) dont l'EFFET
    -- déjà appliqué est lu directement via bonus_hp/bonus_vitesse_pct/
    -- bonus_degats_pct/bonus_stamina (RecalculerBonusStats).
    elseif text == "getstats" then
        for _, player in pairs(Player.GetAll()) do
            local char = player:GetControlledCharacter()
            if char then
                local stat_force      = char:GetValue("stat_Force")      or 0
                local stat_robustesse = char:GetValue("stat_Robustesse") or 0
                local stat_agilite    = char:GetValue("stat_Agilite")    or 0
                local stat_endurance  = char:GetValue("stat_Endurance")  or 0
                print("=== Stats de " .. (char:GetValue("nom") or "?") .. " ===")
                print("Force       : niveau " .. stat_force      .. " (+" .. (char:GetValue("bonus_degats_pct")  or 0) .. "% dégâts)")
                print("Robustesse  : niveau " .. stat_robustesse .. " (+" .. (char:GetValue("bonus_hp")          or 0) .. " HP max)")
                print("Agilité     : niveau " .. stat_agilite    .. " (+" .. (char:GetValue("bonus_vitesse_pct") or 0) .. "% vitesse)")
                print("Endurance   : niveau " .. stat_endurance  .. " (+" .. (char:GetValue("bonus_stamina")     or 0) .. " stamina max)")
                print("HP          : " .. (char:GetValue("hp") or 0) .. "/" .. (char:GetValue("hp_max") or 0))
                print("Adrénaline  : " .. (char:GetValue("mana") or 0) .. "/" .. (char:GetValue("mana_max") or 0))
                print("Niveau      : " .. (char:GetValue("niveau") or 1))
                print("Points      : " .. (char:GetValue("points_dispo") or 0))
            end
        end

    -- ─── Test vitesse ─────────────────────────────────────────────────────────
    elseif text == "testspeed" then
        for _, player in pairs(Player.GetAll()) do
            local char = player:GetControlledCharacter()
            if char then
                local ok, err = pcall(function()
                    char:SetSpeedMultiplier(2.0)
                end)
                if ok then
                    print("[TEST] SetSpeedMultiplier(2.0) appliqué !")
                else
                    print("[TEST] ERREUR : " .. tostring(err))
                end
            end
        end

    -- ─── Stats au max (debug/test) : "maxstats" ou "maxstats <nom>" ────────────
    -- Sans nom → tous les joueurs connectés ; avec nom → uniquement ce
    -- personnage. Remet HP/Adrénaline à leur max actuel, Faim/Stamina à 100
    -- (voir Server/systems/survie.lua) et pousse les mises à jour au client
    -- (HUD + barres faim/stamina) pour un retour immédiat en jeu.
    elseif text == "maxstats" or string.match(text, "^maxstats%s+.+$") then
        local nom_filtre = string.match(text, "^maxstats%s+(.+)$")

        for _, p in pairs(Player.GetAll()) do
            local char = p:GetControlledCharacter()
            if char then
                local nom_perso = char:GetValue("nom") or ""
                -- Correspondance PARTIELLE (contient), pas une égalité stricte
                -- comme givexp/donnerfaim : plus pratique pour un usage test
                -- rapide ("maxstats chineki" matche "Chineki Notaru").
                if not nom_filtre or string.find(string.lower(nom_perso), string.lower(nom_filtre), 1, true) then
                    local hp_max   = char:GetValue("hp_max")   or 200
                    local mana_max = char:GetValue("mana_max") or 100

                    -- Stamina : plafond réel via GetStaminaMax (bonus arbre
                    -- Endurance inclus, voir Server/systems/survie.lua) —
                    -- pas un 100 fixe qui ignorerait ce bonus.
                    local stamina_max = GetStaminaMax(char)

                    char:SetValue("hp",      hp_max)
                    char:SetValue("mana",    mana_max)
                    char:SetValue("faim",    100)
                    char:SetValue("stamina", stamina_max)

                    local niveau = char:GetValue("niveau") or 1
                    local xp     = char:GetValue("xp")     or 0
                    local xp_max = char:GetValue("xp_max") or 100
                    Events.CallRemote("UpdateHUD",    p, hp_max, hp_max, mana_max, mana_max, niveau, xp, xp_max)
                    Events.CallRemote("UpdateSurvie", p, 100, stamina_max, stamina_max)

                    print("[DEBUG] Stats au max pour " .. nom_perso .. " (HP/Adrénaline/Faim/Stamina)")
                end
            end
        end

    end  -- fin du if/elseif
end)     -- fin du Server.Subscribe