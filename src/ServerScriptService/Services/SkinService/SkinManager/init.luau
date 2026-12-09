local SkinManager = { 
	_registry = {}, 
	_activeSkins = {} 
}

function SkinManager.Init()
	local skinClassesFolder = script:WaitForChild("SkinClasses")
	if skinClassesFolder then
		for _, module in ipairs(skinClassesFolder:GetChildren()) do
			if module:IsA("ModuleScript") and module.Name ~= "BaseClass" then
				SkinManager._registry[module.Name] = require(module)
			end
		end
	end
end

function SkinManager.Equip(entityKey, character, skinName)
	local key = entityKey or character
	if not key then return end
	SkinManager.Unequip(key)
	local skinClass = SkinManager._registry[skinName]
	if not skinClass then return end
	local player = (typeof(key) == "Instance" and key:IsA("Player")) and key or nil
	local newSkin = skinClass.New(player, character, skinName)
	newSkin:ApplyStats()
	newSkin:BindStates()
	SkinManager._activeSkins[key] = newSkin
	if typeof(key) == "Instance" then
		key:SetAttribute("EquippedSkin", skinName)
	end
end

function SkinManager.Unequip(entityKey)
	if not entityKey then return end
	local activeSkin = SkinManager._activeSkins[entityKey]
	if activeSkin then
		activeSkin:Destroy()
		SkinManager._activeSkins[entityKey] = nil
	end
	if typeof(entityKey) == "Instance" then
		entityKey:SetAttribute("EquippedSkin", nil)
	end
end

function SkinManager.GetActive(entityKey)
	if not entityKey then return nil end
	return SkinManager._activeSkins[entityKey]
end

return SkinManager