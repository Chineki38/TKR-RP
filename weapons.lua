-- Spawne un arc
local arc = Weapon(
    Vector(0, 0, 100),
    Rotator(0, 0, 0),
    "MyAssetPack::SM_Bow_001_01"  -- ton mesh
)

-- Munitions
arc:SetAmmoSettings(
    30,    -- munitions dans le chargeur
    90     -- munitions en réserve
)

-- Dégâts et cadence
arc:SetDamage(75)
arc:SetFireRate(1.0)        -- tirs par seconde
arc:SetSpread(0.5)          -- précision (0 = parfait, 1 = large)

-- Type de tir
arc:SetBulletSettings(
    1,      -- balles par tir
    5000,   -- vitesse de la balle
    5000,   -- distance max
    Color(1, 0.5, 0)  -- couleur de la balle (orange)
)

-- Donne l'arme au joueur
local character = player:GetControlledCharacter()
if character then
    character:PickUp(arc)
end