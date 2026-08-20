-- systems/selection.lua (CLIENT)
-- UI de sélection : ouverture auto + raccourcis F6/F7

local pending_slots = nil  -- stocke les données en attente que le HTML soit prêt

-- ─── Ouverture ───────────────────────────────────────────────────────────────

local function OpenSelection(slot1, slot2, slot3)
    if _G.selection_ui then
        _G.selection_ui:Destroy()
        _G.selection_ui = nil
    end

    pending_slots = { slot1, slot2, slot3 }

    _G.selection_ui = WebUI("Selection", "file://UI/selection.html", WidgetVisibility.Visible)
    _G.selection_ui:SetFocus()
    Input.SetMouseEnabled(true)

    -- Le HTML envoie "UIReady" quand React est monté et prêt à recevoir
    _G.selection_ui:Subscribe("UIReady", function()
        print("[SELECT-CLIENT] HTML prêt, envoi des données.")
        if _G.selection_ui and pending_slots then
            _G.selection_ui:CallEvent("SetSelectionData",
                pending_slots[1],
                pending_slots[2],
                pending_slots[3]
            )
            pending_slots = nil
        end
    end)

    -- Slot rempli → jouer
    _G.selection_ui:Subscribe("SelectionPlay", function(slot_index)
        print("[SELECT-CLIENT] Slot joué : " .. tostring(slot_index))
        Events.CallRemote("SelectionPlay", slot_index)
        _CloseSelection()
    end)

    -- Slot vide → création
    _G.selection_ui:Subscribe("SelectionCreateNew", function()
        print("[SELECT-CLIENT] Création demandée.")
        Events.CallRemote("SelectionCreateNew")
        _CloseSelection()
    end)
end

function _CloseSelection()
    pending_slots = nil
    if _G.selection_ui then
        _G.selection_ui:Destroy()
        _G.selection_ui = nil
    end
    Input.SetMouseEnabled(false)
end

-- ─── Événements serveur ──────────────────────────────────────────────────────

Events.SubscribeRemote("OpenSelection", function(slot1, slot2, slot3)
    print("[SELECT-CLIENT] OpenSelection reçu.")
    OpenSelection(slot1, slot2, slot3)
end)

Events.SubscribeRemote("CloseSelection", function()
    _CloseSelection()
end)

-- ─── Raccourcis F6 / F7 ──────────────────────────────────────────────────────

Input.Register("SelectionOpen",  "F6")

Input.Bind("SelectionOpen", InputEvent.Pressed, function()
    if _G.creation_ui then return end
    if _G.selection_ui then
        _CloseSelection()
    else
        Events.CallRemote("RequestSelectionData")
    end
end)

