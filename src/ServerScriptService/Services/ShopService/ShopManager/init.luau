local ServerScriptService = game:GetService("ServerScriptService")

local ShopManager = {
	_registry = {}
}

function ShopManager.Init()
	local handlersFolder = script.Classes
	for _, module in ipairs(handlersFolder:GetChildren()) do
		if module:IsA("ModuleScript") then
			local ok, handler = pcall(require, module)
			if ok and handler.Category then
				ShopManager._registry[handler.Category] = handler
			else
				warn("[ShopManager] Failed to load handler:", module.Name)
			end
		end
	end
end

function ShopManager.ProcessPurchase(player, itemData, currencySpent)
	local productClass = ShopManager._registry[itemData.Category]
	if not productClass then
		warn("[ShopManager] No handler registered for category:", tostring(itemData.Category))
		return false
	end
	local productInstance = productClass.New(player, itemData, currencySpent)
	return productInstance:Grant()
end

return ShopManager