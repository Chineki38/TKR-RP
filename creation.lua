Events.SubscribeRemote("OpenCreation", function()
    print("OpenCreation reçu côté client !")
    if _G.creation_ui then
        _G.creation_ui:Destroy()
    end
    _G.creation_ui = WebUI("Creation", "file://UI/creation.html", WidgetVisibility.Visible)
    _G.creation_ui:SetFocus()
    Input.SetMouseEnabled(true)

_G.creation_ui:Subscribe("SubmitCreation", function(nom, genre, taille)
    print("SubmitCreation reçu : " .. nom)
    Events.CallRemote("PlayerCreated", nom, genre, taille)
end)

    _G.creation_ui:Subscribe("CloseCreationLocal", function()
        print("Fermeture création !")
        if _G.creation_ui then
            _G.creation_ui:Destroy()
            _G.creation_ui = nil
        end
        Input.SetMouseEnabled(false)
    end)
end)

Events.SubscribeRemote("CloseCreation", function()
    if _G.creation_ui then
        _G.creation_ui:Destroy()
        _G.creation_ui = nil
    end
    Input.SetMouseEnabled(false)
end)