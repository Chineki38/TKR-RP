-- systems/jobs.lua (SERVEUR)
-- Gangs, grades, styles de combat, techniques Tokyo Revengers RP

-- ─── Gangs et grades avec stats de base ──────────────────────────────────────
-- ⚠️ Depuis la demande explicite ("les grades pour tout les gang c'est ça"),
-- les 4 gangs (Toman, Black Dragon, Valhalla, Moebius) partagent DÉSORMAIS
-- LA MÊME hiérarchie de 10 grades (au lieu de 4 grades différents nommés
-- par gang) — un "Boss" de Toman a exactement le même titre et les mêmes
-- stats de base qu'un "Boss" de Moebius ; seul `character:GetValue("royaume")`
-- distingue à quel gang il appartient (le job/grade ne le fait plus).
-- GRADES_GANG est ordonné du PLUS BAS (index 1) au PLUS HAUT (dernier index
-- = boss), comme l'exige RangDe/EstBoss plus bas dans ce fichier — c'est
-- l'inverse de l'ordre "Boss en premier" tel que donné par l'utilisateur.
-- Progression HP/Adrénaline/Vitesse/Résistance : valeurs par défaut
-- raisonnables (non précisées par l'utilisateur), qui prolongent en douceur
-- l'ancien intervalle à 4 paliers sur les 10 nouveaux paliers.
GRADES_GANG = {
    "Subalterne Du Gang",
    "Recrue",
    "Membre De Division",
    "Membre Confirmé",
    "Membre Ancien",
    "Vice Capitaine",
    "Capitaine",
    "Cadre Commandant",
    "Second",
    "Boss",
}

JOBS_DATA = {
    -- ── Hiérarchie de gang partagée (Toman / Black Dragon / Valhalla / Moebius) ──
    ["Subalterne Du Gang"] = { royaume="Gang", hp=350, mana=60,  vitesse=1.00, resistance=0  },
    ["Recrue"]              = { royaume="Gang", hp=380, mana=70,  vitesse=1.00, resistance=2  },
    ["Membre De Division"]  = { royaume="Gang", hp=410, mana=85,  vitesse=1.00, resistance=4  },
    ["Membre Confirmé"]     = { royaume="Gang", hp=440, mana=100, vitesse=1.02, resistance=6  },
    ["Membre Ancien"]       = { royaume="Gang", hp=470, mana=120, vitesse=1.03, resistance=8  },
    ["Vice Capitaine"]      = { royaume="Gang", hp=500, mana=150, vitesse=1.05, resistance=10 },
    ["Capitaine"]           = { royaume="Gang", hp=530, mana=190, vitesse=1.06, resistance=12 },
    ["Cadre Commandant"]    = { royaume="Gang", hp=560, mana=230, vitesse=1.08, resistance=14 },
    ["Second"]              = { royaume="Gang", hp=600, mana=280, vitesse=1.10, resistance=17 },
    ["Boss"]                = { royaume="Gang", hp=650, mana=350, vitesse=1.15, resistance=20 },

    -- ── Police (job civil : pas de gang, pas de style de combat assigné) ───
    ["Agent"]                = { royaume="Police",       hp=350, mana=60,  vitesse=1.0, resistance=5  },
    ["Brigadier"]             = { royaume="Police",       hp=380, mana=70,  vitesse=1.0, resistance=8  },
    ["Lieutenant"]            = { royaume="Police",       hp=400, mana=80,  vitesse=1.0, resistance=10 },
    ["Capitaine de Police"]   = { royaume="Police",       hp=420, mana=90,  vitesse=1.0, resistance=12 },
    ["Commissaire"]           = { royaume="Police",       hp=450, mana=100, vitesse=1.0, resistance=15 },

    -- ── Enseignement (job civil : pas de gang, pas de style de combat) ─────
    ["Professeur de Collège"] = { royaume="Enseignement", hp=300, mana=50, vitesse=1.0, resistance=0 },
    ["Professeur de Lycée"]   = { royaume="Enseignement", hp=320, mana=50, vitesse=1.0, resistance=0 },
}

-- ─── Hiérarchie des grades par gang ───────────────────────────────────────────
-- ⚠️ IMPORTANT — clés : `character:GetValue("royaume")` ne contient JAMAIS le
-- champ décoratif `royaume` de JOBS_DATA ci-dessus. Il contient la clé BRUTE
-- envoyée par Client/UI/admin.html (`Events.Call("SetJob", ..., royaume, ...)`
-- où `royaume` = la clé de l'objet ROYAUMES : "toman", "blackdragon",
-- "valhalla", "moebius" — en minuscules, sans espace. C'est une incohérence
-- préexistante dans le code d'origine (le champ JOBS_DATA.royaume n'est en
-- fait jamais comparé à `character:GetValue("royaume")` nulle part), pas un
-- bug introduit ici — mais du coup CETTE table doit utiliser les MÊMES clés
-- que celles réellement stockées, pas le texte décoratif.
--
-- Les 4 vrais gangs pointent maintenant vers LA MÊME table GRADES_GANG (même
-- référence, pas une copie) : RangDe/EstBoss/GradeSuivant/GradePrecedent
-- fonctionnent sans changement puisqu'ils indexent toujours par le royaume
-- du joueur, qui reste distinct même si les intitulés de grade sont partagés.
ROYAUME_GRADES = {
    toman        = GRADES_GANG,
    blackdragon  = GRADES_GANG,
    valhalla     = GRADES_GANG,
    moebius      = GRADES_GANG,

    -- Jobs civils : présents ici uniquement pour que RangDe/EstBoss
    -- fonctionnent (ex: afficher le grade), mais PAS dans GANGS ci-dessous
    -- donc jamais éligibles aux actions gang (recruter/promouvoir/etc.)
    police       = { "Agent", "Brigadier", "Lieutenant", "Capitaine de Police", "Commissaire" },
    enseignement = { "Professeur de Collège", "Professeur de Lycée" },
}

-- Sous-ensemble de ROYAUME_GRADES qui correspond à de VRAIS gangs (avec
-- style de combat, recrutement, promotion...). Les jobs civils (Police,
-- Enseignement) ne sont PAS des gangs : le menu radial (recruter/promouvoir/
-- rétrograder/exclure) ne doit s'appliquer qu'aux royaumes listés ici.
GANGS = {
    toman       = true,
    blackdragon = true,
    valhalla    = true,
    moebius     = true,
}

-- Retourne le rang (1 = grade le plus bas) du job dans son royaume, ou nil
-- si le royaume ou le job n'existe pas dans la hiérarchie (ex: jobs civils).
function RangDe(royaume, job)
    local grades = ROYAUME_GRADES[royaume]
    if not grades then return nil end
    for i, g in ipairs(grades) do
        if g == job then return i end
    end
    return nil
end

-- Vrai si le personnage a le grade le plus haut de son gang (= chef/boss).
-- Seul un boss peut promouvoir/rétrograder/exclure/recruter (menu radial).
function EstBoss(character)
    local royaume = character:GetValue("royaume") or ""
    local job      = character:GetValue("job")     or ""
    local grades   = ROYAUME_GRADES[royaume]
    if not grades then return false end
    local rang = RangDe(royaume, job)
    return rang ~= nil and rang == #grades
end

-- Nom du grade suivant (plus haut) dans le même royaume, ou nil si déjà au sommet
function GradeSuivant(royaume, job)
    local grades = ROYAUME_GRADES[royaume]
    if not grades then return nil end
    local rang = RangDe(royaume, job)
    if not rang or rang >= #grades then return nil end
    return grades[rang + 1]
end

-- Nom du grade précédent (plus bas) dans le même royaume, ou nil si déjà au
-- grade le plus bas (rétrograder depuis le grade le plus bas n'a pas de sens
-- ici — pour retirer complètement du gang, voir ExclureDuGang côté radial.lua)
function GradePrecedent(royaume, job)
    local grades = ROYAUME_GRADES[royaume]
    if not grades then return nil end
    local rang = RangDe(royaume, job)
    if not rang or rang <= 1 then return nil end
    return grades[rang - 1]
end

-- ─── Techniques par style de combat et par palier ────────────────────────────
-- 1 palier = technique basique, 10 paliers = ultime.
--
-- ⚠️ Premier style "reconstruit" après la suppression complète du catalogue
-- (voir historique) : 3 styles Attaque, chacun avec 10 paliers (au lieu de
-- 4 avant) — Poing (coups de poing), Pied (coups de pied), TCG (coups de
-- Tête/Coude/Genou, corps-à-corps rapproché). Voir aussi
-- Server/systems/competences.lua → STYLES_ATTAQUE/COUT_ATTAQUE/
-- MAX_TIER_ATTAQUE (mis à jour EN MIROIR : c'est cette table-là qui pilote
-- les branches/coûts affichés dans F4 → Combat → Attaque), et
-- Server/systems/save.lua → STYLES_ATTAQUE (idem, pour la persistance).
SORTS_PAR_MAGIE = {
    Poing = {
        [1]  = { nom="Direct Basique",       degats=40,  mana=10, desc="Un coup de poing rapide et précis." },
        [2]  = { nom="Crochet Rapide",       degats=75,  mana=17, desc="Un crochet lancé avec vivacité." },
        [3]  = { nom="Combo Éclair",         degats=110, mana=24, desc="Un enchaînement de deux coups de poing." },
        [4]  = { nom="Uppercut Sec",         degats=150, mana=32, desc="Un uppercut qui déstabilise l'adversaire." },
        [5]  = { nom="Enchaînement Brutal",  degats=190, mana=40, desc="Une série de coups portés sans relâche." },
        [6]  = { nom="Poing de Fer",         degats=230, mana=48, desc="Un coup chargé de toute la force du bras." },
        [7]  = { nom="Rafale de Poings",     degats=270, mana=56, desc="Une rafale de coups impossible à parer." },
        [8]  = { nom="Uppercut Dévastateur", degats=310, mana=64, desc="Un uppercut capable d'assommer net." },
        [9]  = { nom="Furie des Poings",     degats=355, mana=73, desc="Une furie de coups portée à pleine puissance." },
        [10] = { nom="Poing Ultime",         degats=400, mana=82, desc="Le coup de poing ultime, la signature du combattant." },
    },
    Pied = {
        [1]  = { nom="Coup de Pied Sec",          degats=42,  mana=10, desc="Un coup de pied direct et rapide." },
        [2]  = { nom="Balayage au Sol",           degats=78,  mana=17, desc="Un balayage qui déséquilibre l'adversaire." },
        [3]  = { nom="Coup de Pied Circulaire",   degats=113, mana=25, desc="Un coup de pied circulaire puissant." },
        [4]  = { nom="Coup de Pied Retourné",     degats=153, mana=33, desc="Un coup de pied retourné, difficile à anticiper." },
        [5]  = { nom="Rafale de Coups de Pied",   degats=40,  mana=41, desc="Une série de coups de pied enchaînés." },
        [6]  = { nom="Coup de Pied Sauté",        degats=233, mana=49, desc="Un coup de pied porté en sautant." },
        [7]  = { nom="Tempête de Kicks",          degats=275, mana=57, desc="Une tempête de coups de pied ininterrompue." },
        [8]  = { nom="Kick Tournant Dévastateur", degats=315, mana=65, desc="Un coup de pied tournant d'une puissance rare." },
        [9]  = { nom="Déferlante de Jambes",      degats=360, mana=74, desc="Une déferlante de coups de jambe." },
        [10] = { nom="Kick Ultime",               degats=405, mana=83, desc="Le coup de pied ultime, redouté de tous." },
    },
    TCG = {
        [1]  = { nom="Coup de Genou",               degats=44,  mana=11, desc="Un coup de genou rapproché." },
        [2]  = { nom="Coup de Coude",                degats=80,  mana=18, desc="Un coup de coude sec et précis." },
        [3]  = { nom="Coup de Tête",                 degats=116, mana=26, desc="Un coup de tête frontal brutal." },
        [4]  = { nom="Genou Sauté",                  degats=157, mana=34, desc="Un coup de genou porté en sautant." },
        [5]  = { nom="Coude Tranchant",              degats=198, mana=42, desc="Un coup de coude tranchant, difficile à bloquer." },
        [6]  = { nom="Enchaînement Tête-Coude-Genou",degats=239, mana=50, desc="Un enchaînement rapproché dévastateur." },
        [7]  = { nom="Genou Dévastateur",            degats=282, mana=59, desc="Un coup de genou d'une puissance brute." },
        [8]  = { nom="Coude Brisant",                degats=323, mana=67, desc="Un coup de coude capable de briser une garde." },
        [9]  = { nom="Rage TCG",                     degats=369, mana=76, desc="Une rage de coups rapprochés, tête-coude-genou enchaînés." },
        [10] = { nom="TCG Ultime",                   degats=415, mana=85, desc="La technique de corps-à-corps ultime : tête, coude et genou en un seul geste fatal." },
    },
}

-- ─── Applique les stats grade + compétences ──────────────────────────────────
-- ⚠️ Depuis la refonte de l'arbre de compétences (Server/systems/competences.lua,
-- image 5 du projet), les bonus HP/vitesse ne viennent plus des anciennes
-- clés "endurance"/"vitesse" (système à 5 barres, retiré) mais de deux
-- valeurs PRÉ-CALCULÉES par RecalculerBonusStats() à chaque déblocage de
-- nœud : "bonus_hp" (plat) et "bonus_vitesse_pct" (pourcentage). Ce fichier
-- se contente de les lire, il ne connaît pas la structure de l'arbre.

function AppliquerJob(character)
    local job              = character:GetValue("job")               or ""
    local bonus_hp         = character:GetValue("bonus_hp")          or 0
    local bonus_vitesse_pct= character:GetValue("bonus_vitesse_pct") or 0

    local j = JOBS_DATA[job]
    if not j then
        -- Pas de grade assigné → stats par défaut
        j = { hp=200, mana=100, vitesse=1.0, resistance=0 }
    end

    local hp_max   = j.hp   + bonus_hp
    -- Adrénaline (mana) : plus de bonus par point de compétence depuis la
    -- refonte (l'arbre de stats n'a que 4 colonnes : Force/Robustesse/
    -- Agilité/Endurance, pas d'Adrénaline) — uniquement basée sur le grade.
    local mana_max = j.mana
    local speed    = j.vitesse * (1.0 + (bonus_vitesse_pct / 100))

    local hp   = math.min(character:GetValue("hp")   or hp_max, hp_max)
    local mana = math.min(character:GetValue("mana") or mana_max, mana_max)
    if hp   <= 0 then hp   = hp_max   end
    if mana <= 0 then mana = mana_max end

    character:SetValue("hp_max",    hp_max)
    character:SetValue("mana_max",  mana_max)
    character:SetValue("hp",        hp)
    character:SetValue("mana",      mana)
    character:SetValue("resistance",j.resistance)
    character:SetSpeedMultiplier(speed)

    print(string.format("[GRADE] %s (%s) → HP:%d/%d | Adrénaline:%d/%d | Vitesse:x%.2f | Résist:%d%%",
        character:GetValue("nom") or "?", job,
        hp, hp_max, mana, mana_max, speed, j.resistance))
end

-- ─── Retourne les techniques disponibles selon style + paliers ───────────────
-- Ancienne version : un seul style actif par personnage (character:GetValue
-- ("magie")/"pages"). Gardée pour compat (pas appelée en interne ci-dessous).

function GetSortsDisponibles(magie, pages)
    local sorts = {}
    local liste = SORTS_PAR_MAGIE[magie]
    if not liste then return sorts end
    for i = 1, pages do
        if liste[i] then
            table.insert(sorts, {
                index = i,
                nom   = liste[i].nom,
                degats= liste[i].degats,
                mana  = liste[i].mana,
                desc  = liste[i].desc,
            })
        end
    end
    return sorts
end

-- ─── Nouvelle version (arbre de compétences) : agrège les techniques de
-- TOUS les styles où le personnage a débloqué au moins un palier, via les
-- clés "tier_<Style>" posées par Server/systems/competences.lua. Un joueur
-- peut donc avoir des techniques Poings ET Casque en même temps — d'où le
-- champ "style" ajouté à chaque entrée, nécessaire pour que LancerSort sache
-- quelle animation jouer (Server/systems/combat.lua).
--
-- ⚠️ Ne renvoie QUE les techniques "développées" (TechniqueEstDeveloppee,
-- Server/systems/combat.lua — a une animation propre). C'est le SEUL
-- endroit qui filtre : que le palier "tier_<Style>" ait été atteint
-- normalement (DebloquerNoeud, déjà gated) OU forcé par l'admin
-- (AdminSetGrade, outil de test qui peut légitimement monter un palier au-
-- delà de ce qui est développé pour préparer la suite), le joueur ne reçoit
-- jamais une technique injouable dans sa barre/molette — se donner un grade
-- élevé en admin ne "débloque" donc pas d'un coup tout un style.
function GetSortsDisponiblesMultiStyle(character)
    local sorts = {}
    for style, tiers in pairs(SORTS_PAR_MAGIE) do
        local debloque = character:GetValue("tier_" .. style) or 0
        for i = 1, debloque do
            if tiers[i] and TechniqueEstDeveloppee(style, i) then
                table.insert(sorts, {
                    index  = i,
                    style  = style,
                    nom    = tiers[i].nom,
                    degats = tiers[i].degats,
                    mana   = tiers[i].mana,
                    desc   = tiers[i].desc,
                })
            end
        end
    end
    return sorts
end

-- ─── Admin assigne grade + palier + style de combat ──────────────────────────

-- ⚠️ Depuis la refonte de l'arbre de compétences, le style/palier de combat
-- n'est plus assigné manuellement par l'admin — le joueur les débloque
-- lui-même dans F4 en dépensant ses points (voir Server/systems/
-- competences.lua → "DebloquerNoeud"). Ce handler reste disponible comme
-- outil de test/override : le champ "magie" force le déblocage d'UN style
-- au palier "grade_num" (en plus de ce que le joueur a déjà débloqué —
-- jamais en retrait, pour ne pas écraser sa progression par erreur). Le
-- royaume/job (grade de gang) restent assignés par l'admin comme avant,
-- c'est un système totalement séparé du style de combat.

Events.SubscribeRemote("AdminSetGrade", function(player, cible_nom, grade_num, magie, royaume, job)
    local pages = tonumber(grade_num) or 0

    local cible = nil
    for _, p in pairs(Player.GetAll()) do
        local char = p:GetControlledCharacter()
        if char then
            local nom = char:GetValue("nom") or ""
            if string.lower(nom) == string.lower(cible_nom) then
                cible = p
                break
            end
        end
    end

    if not cible then
        Events.CallRemote("AdminJobError", player, "Joueur '" .. cible_nom .. "' introuvable.")
        return
    end

    local char = cible:GetControlledCharacter()
    char:SetValue("royaume", royaume or "")
    char:SetValue("job",     job     or "")

    if magie and magie ~= "" and magie ~= "Aucune" and SORTS_PAR_MAGIE[magie] then
        local actuel = char:GetValue("tier_" .. magie) or 0
        -- ⚠️ 10 = MAX_TIER_ATTAQUE (Server/systems/competences.lua), dupliqué
        -- ici car cette constante est locale à ce fichier-là.
        char:SetValue("tier_" .. magie, math.max(actuel, math.min(10, pages)))
    end

    AppliquerJob(char)
    SavePlayer(cible, char)

    -- Envoie les techniques disponibles au client (tous styles confondus)
    local sorts = GetSortsDisponiblesMultiStyle(char)
    Events.CallRemote("UpdateSorts", cible, sorts)
    Events.CallRemote("NotifJob", cible, pages, magie, royaume, job)

    -- Confirme à l'admin
    local grade_nom = "Palier " .. pages
    Events.CallRemote("AdminJobSuccess", player, cible_nom, grade_nom)

    -- HUD
    local hp      = char:GetValue("hp")      or 0
    local hp_max  = char:GetValue("hp_max")  or 0
    local mana    = char:GetValue("mana")    or 0
    local mana_max= char:GetValue("mana_max")or 0
    local niveau  = char:GetValue("niveau")  or 1
    local xp      = char:GetValue("xp")      or 0
    local xp_max  = char:GetValue("xp_max")  or 100
    Events.CallRemote("UpdateHUD", cible, hp, hp_max, mana, mana_max, niveau, xp, xp_max)

    print(string.format("[GRADE] %s → %s | Style:%s | Palier %d",
        cible_nom, job, magie, pages))
end)

-- ─── Admin réinitialise ENTIÈREMENT un personnage ────────────────────────────
-- ⚠️ Demande explicite ("un [bouton] en mode admin qui réinitialise tout le
-- perso"), confirmée "absolument tout" : remet le personnage dans l'état
-- d'un personnage tout juste créé (mêmes valeurs par défaut que
-- Server/systems/creation.lua) — HP/Adrénaline/faim/stamina, niveau/XP,
-- gang/grade, ET toute la progression F4 (techniques débloquées, Stats,
-- Défense, Combo, points de compétence). Le nom/genre/taille du personnage
-- (identité, pas progression) ne sont PAS touchés. Irréversible : aucune
-- sauvegarde de l'état précédent, comme demandé.
Events.SubscribeRemote("AdminReinitialiserPerso", function(player, cible_nom)
    local cible = nil
    for _, p in pairs(Player.GetAll()) do
        local char = p:GetControlledCharacter()
        if char then
            local nom = char:GetValue("nom") or ""
            if string.lower(nom) == string.lower(cible_nom) then
                cible = p
                break
            end
        end
    end

    if not cible then
        Events.CallRemote("AdminJobError", player, "Joueur '" .. cible_nom .. "' introuvable.")
        return
    end

    local char = cible:GetControlledCharacter()

    -- Gang / grade
    char:SetValue("royaume", "")
    char:SetValue("job", "")

    -- Vitals (mêmes valeurs par défaut qu'à la création du personnage)
    char:SetValue("hp",       200)
    char:SetValue("hp_max",   200)
    char:SetValue("mana",     100)
    char:SetValue("mana_max", 100)
    char:SetValue("faim",     100)
    char:SetValue("stamina",  100)

    -- Niveau / XP
    char:SetValue("niveau", 1)
    char:SetValue("xp",     0)
    char:SetValue("xp_max", 100)

    -- Progression F4 : remet tier_<Style>/stat_<Colonne>/def_<Branche>/
    -- combo_<Branche>/points_dispo à 0, recalcule les bonus (à 0) et
    -- réapplique le grade (civil par défaut, plus de gang) — voir
    -- Server/systems/competences.lua → InitCompetences.
    InitCompetences(char, {})

    SavePlayer(cible, char)

    -- Resynchronise le client : techniques (vidées), grade, HUD
    local sorts = GetSortsDisponiblesMultiStyle(char)
    Events.CallRemote("UpdateSorts", cible, sorts)
    Events.CallRemote("NotifJob", cible, 0, "Aucune", "", "")
    Events.CallRemote("UpdateHUD", cible, 200, 200, 100, 100, 1, 0, 100)
    Events.CallRemote("UpdateHUDNom", cible, char:GetValue("nom") or "?", char:GetValue("genre") or "")

    Events.CallRemote("AdminJobSuccess", player, cible_nom, "Personnage réinitialisé")
    Chat.SendMessage(cible, "⚠️ Ton personnage a été entièrement réinitialisé par un administrateur.")

    print(string.format("[ADMIN] Réinitialisation totale du personnage de %s", cible_nom))
end)

-- ─── Données pour le panel admin ─────────────────────────────────────────────

-- ⚠️ Depuis le modèle multi-style, il n'y a plus de "pages"/"magie" uniques
-- par personnage (voir GetSortsDisponiblesMultiStyle plus haut) — un joueur
-- peut avoir progressé dans plusieurs styles à la fois. "grade_nom"/"magie"
-- gardent le même NOM DE CHAMP que l'ancien système (pour ne pas devoir
-- retoucher Client/UI/admin.html qui les affiche déjà), mais leur contenu
-- résume maintenant TOUS les styles débloqués.
Events.SubscribeRemote("AdminRequestJobData", function(player)
    local liste = {}
    for _, p in pairs(Player.GetAll()) do
        local char = p:GetControlledCharacter()
        if char then
            local max_palier = 0
            local styles_resume = {}
            for style, _ in pairs(SORTS_PAR_MAGIE) do
                local tier = char:GetValue("tier_" .. style) or 0
                if tier > 0 then
                    table.insert(styles_resume, style .. "·" .. tier)
                    if tier > max_palier then max_palier = tier end
                end
            end
            table.sort(styles_resume)

            table.insert(liste, {
                nom     = char:GetValue("nom")     or "Inconnu",
                royaume = char:GetValue("royaume") or "Aucun",
                job     = char:GetValue("job")     or "Aucun",
                pages   = max_palier,
                grade_nom = "Palier max " .. max_palier,
                magie   = #styles_resume > 0 and table.concat(styles_resume, ", ") or "Aucune",
                niveau  = char:GetValue("niveau")  or 1,
                xp      = char:GetValue("xp")      or 0,
                xp_max  = char:GetValue("xp_max")  or 100,
            })
        end
    end
    Events.CallRemote("AdminJobData", player, liste)
end)

-- ─── Au spawn : renvoie les techniques au client ─────────────────────────────

Events.SubscribeRemote("RequestSorts", function(player)
    local char = player:GetControlledCharacter()
    if not char then return end
    local sorts = GetSortsDisponiblesMultiStyle(char)
    Events.CallRemote("UpdateSorts", player, sorts)
end)

-- ─── Touche B (Journal) : catalogue complet + techniques débloquées ─────────
-- Contrairement à "RequestSorts"/"UpdateSorts" (qui n'envoie QUE les
-- techniques débloquées, consommé par Client/systems/combat.lua pour le
-- cycle molette), le Journal a besoin du catalogue COMPLET (SORTS_PAR_MAGIE)
-- pour afficher aussi les techniques encore verrouillées (grisées) à côté
-- des débloquées.

Events.SubscribeRemote("RequestJournal", function(player)
    local char = player:GetControlledCharacter()
    if not char then return end
    local sorts = GetSortsDisponiblesMultiStyle(char)
    Events.CallRemote("OpenJournal", player, SORTS_PAR_MAGIE, sorts)
end)

Package.Export("AppliquerJob",                  AppliquerJob)
Package.Export("GetSortsDisponibles",           GetSortsDisponibles)
Package.Export("GetSortsDisponiblesMultiStyle", GetSortsDisponiblesMultiStyle)
Package.Export("ROYAUME_GRADES",       ROYAUME_GRADES)
Package.Export("GANGS",                GANGS)
Package.Export("RangDe",               RangDe)
Package.Export("EstBoss",              EstBoss)
Package.Export("GradeSuivant",         GradeSuivant)
Package.Export("GradePrecedent",       GradePrecedent)