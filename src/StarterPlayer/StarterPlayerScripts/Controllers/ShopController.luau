-- ShopController.lua (Client)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopController = {}

local _shopEvent

local _actionHandlers = {
	UpdateShopUI = function(itemsData)
		if _G.ShopUIController then
			_G.ShopUIController.LoadShopItems(itemsData)
		end
	end
}

function ShopController.Init()
	_G.ShopController = ShopController
	local eventsFolder = ReplicatedStorage:WaitForChild("Events")
	_shopEvent = eventsFolder:WaitForChild("ShopEvent")
	_shopEvent.OnClientEvent:Connect(function(action, arg1)
		local handler = _actionHandlers[action]
		if handler then
			handler(arg1)
		end
	end)
end

function ShopController.RequestShopData()
	if _shopEvent then
		_shopEvent:FireServer("RequestData")
	end
end

return ShopController