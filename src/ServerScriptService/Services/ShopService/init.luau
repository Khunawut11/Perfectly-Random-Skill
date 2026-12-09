local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ShopConfig = require(ServerStorage.Configs.Misc.ShopConfig)
local ShopManager = require(script.ShopManager)

local ShopService = {}

local _shopEvent
local _itemsCache = {}

local _actionHandlers = {
	RequestData = function(player)
		if _shopEvent then
			_shopEvent:FireClient(player, "UpdateShopUI", _itemsCache)
		end
	end
}

local function _buildItemCache()
	_itemsCache = {}
	for _, item in ipairs(ShopConfig) do
		if item.IsOnSale then
			table.insert(_itemsCache, item)
		end
	end
end

function ShopService.Init()
	_G.ShopService = ShopService

	ShopManager.Init()

	local eventsFolder = ReplicatedStorage:FindFirstChild("Events") or Instance.new("Folder", ReplicatedStorage)
	eventsFolder.Name = "Events"

	_shopEvent = eventsFolder:FindFirstChild("ShopEvent") or Instance.new("RemoteEvent", eventsFolder)
	_shopEvent.Name = "ShopEvent"

	_buildItemCache()

	_shopEvent.OnServerEvent:Connect(function(player, action, arg1)
		local handler = _actionHandlers[action]
		if handler then
			handler(player, arg1)
		end
	end)

	if _G.MarketplaceService then
		for _, item in ipairs(ShopConfig) do
			if item.IsOnSale then
				_G.MarketplaceService.OnPurchaseFinished(
					item.ProductId,
					function(player, currencySpent)
						return ShopManager.ProcessPurchase(player, item, currencySpent)
					end,
					item.Type
				)
			end
		end
	else
		warn("[ShopService] MarketplaceService missing init.")
	end
end

return ShopService