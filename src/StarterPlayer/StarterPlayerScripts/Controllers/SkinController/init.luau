local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local _G = getfenv(0)._G
local SkinController = { _manager = nil }
local _skinEvent = nil

local _actionHandlers = {
	UpdateData = function(skinData, configs)
		if _G.SkinUIController then
			_G.SkinUIController.UpdateForcefully(skinData.ownedskin, skinData.selectedskin, configs)
		end
	end,
	EquipVisual = function(entityKey, skinName)
		local character = (typeof(entityKey) == "Instance" and entityKey:IsA("Player")) and entityKey.Character or entityKey
		if character then
			SkinController._manager.Equip(character, skinName)
		end
	end,
	Visual = function(entityKey, skinName, extraData)
		local character = (typeof(entityKey) == "Instance" and entityKey:IsA("Player")) and entityKey.Character or entityKey
		if character then
			SkinController._manager.PlayVisual(character, skinName, extraData)
		end
	end,
}

function SkinController.Init()
	SkinController._manager = require(script.SkinManager)
	SkinController._manager.Init()
	_G.SkinController = SkinController

	local eventsFolder = ReplicatedStorage:WaitForChild("Events")
	_skinEvent = eventsFolder:WaitForChild("SkinEvent")

	_skinEvent.OnClientEvent:Connect(function(action, arg1, arg2, arg3)
		local handler = _actionHandlers[action]
		if handler then
			if action == "Visual" then
				handler(arg1, arg2, arg3)
			else
				handler(arg1, arg2)
			end
		end
	end)

	_skinEvent:FireServer("RequestData", true)
end

function SkinController.RequestSelectSkin(skinName)
	if _skinEvent then _skinEvent:FireServer("SelectSkin", skinName) end
end

function SkinController.RequestData()
	if _skinEvent then _skinEvent:FireServer("RequestData", true) end
end

function SkinController.RequestBuySkin(skinName)
	if _skinEvent then _skinEvent:FireServer("BuySkin", skinName) end
end

return SkinController