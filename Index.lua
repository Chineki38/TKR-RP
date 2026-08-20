print("[CLIENT] Tokyo Revengers RP - Client chargé !")

Package.Require("systems/hud.lua")         -- HUD toujours présent
Package.Require("systems/selection.lua")   -- F6/F7 + ouverture auto
Package.Require("systems/creation.lua")    -- OpenCreation + SubmitCreation
Package.Require("systems/competences.lua") -- F4 : écran de progression (arbre de nœuds)
Package.Require("systems/journal.lua")     -- B  : journal jutsu (voir/équiper les slots 1-6)
Package.Require("systems/xp.lua")          -- Notifications level up
Package.Require("systems/admin.lua")       -- F8 + panel admin
Package.Require("systems/combat.lua")      -- Techniques touches 1-8 + effets
Package.Require("systems/radial.lua")      -- Touche E : menu contextuel sur un autre joueur
Package.Require("systems/survie.lua")      -- Maj gauche (sprint) + relais faim/stamina vers le HUD