local SkinManager = { 
	_registry = {}, 
	_activeSkins = {} 
}

function SkinManager.Init()
	local skinClassesFolder = script:WaitForChild("SkinClasses")
	for _, module in ipairs(skinClassesFolder:GetChildren()) do
		if module:IsA("ModuleScript") and module.Name ~= "BaseClass" then
			SkinManager._registry[module.Name] = require(module)
		end
	end
end

function SkinManager.Equip(character, skinName)
	SkinManager.Unequip(character)

	local skinClass = SkinManager._registry[skinName]
	if not skinClass then return end

	local newSkin = skinClass.New(character, skinName)
	newSkin:ApplyVisuals()
	SkinManager._activeSkins[character] = newSkin
end

function SkinManager.Unequip(character)
	local activeSkin = SkinManager._activeSkins[character]
	if activeSkin then
		activeSkin:Destroy()
		SkinManager._activeSkins[character] = nil
	end
end

function SkinManager.GetActive(character)
	return SkinManager._activeSkins[character]
end

function SkinManager.PlayVisual(character, skinName, extraData)
	local skinClass = SkinManager._registry[skinName]
	if skinClass and type(skinClass.OnEvent) == "function" then
		skinClass.OnEvent(character, extraData)
	end
end

return SkinManager