local Players = game:GetService("Players")
local MarketplaceServiceEngine = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local MarketplaceService = {}

local _devProductCallbacks = {}
local _gamePassCallbacks = {}

local MAX_RECEIPTS = 50

local function _getCurrencySpent(productId, receiptCurrencySpent)
	if receiptCurrencySpent and receiptCurrencySpent > 0 then
		return receiptCurrencySpent
	end
	local success, productInfo = pcall(function()
		return MarketplaceServiceEngine:GetProductInfo(productId, Enum.InfoType.Product)
	end)
	if success and productInfo and productInfo.PriceInRobux then
		return productInfo.PriceInRobux
	end
	return 0
end

local function _executeCallback(callbackTable, player, productId, ...)
	local args = {...}
	local action = callbackTable[productId]
	if action then
		local success, result = pcall(function()
			return action(player, table.unpack(args))
		end)
		if not success then
			warn("[MarketplaceService] Callback error for ProductId " .. tostring(productId) .. ": " .. tostring(result))
			return false
		end
		return result == true
	end
	return false
end

function MarketplaceService.Init()
	MarketplaceServiceEngine.ProcessReceipt = function(receiptInfo)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local profile = _G.ProfileStore and _G.ProfileStore.getProfile(player)
		if not profile then
			warn("[MarketplaceService] Cannot fetch profile for: " .. player.Name)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local purchases = profile.Data.purchases
		local receiptId = tostring(receiptInfo.ReceiptId)

		if not RunService:IsStudio() then
			if purchases.receiptHistoryDict[receiptId] then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end

		local currencySpent = _getCurrencySpent(receiptInfo.ProductId, receiptInfo.CurrencySpent)
		local success = _executeCallback(_devProductCallbacks, player, receiptInfo.ProductId, currencySpent)

		if success then
			if not RunService:IsStudio() then
				purchases.receiptHistoryDict[receiptId] = true
				table.insert(purchases.receiptHistoryList, receiptId)

				if #purchases.receiptHistoryList > MAX_RECEIPTS then
					local oldest = table.remove(purchases.receiptHistoryList, 1)
					purchases.receiptHistoryDict[oldest] = nil
				end
			end

			return Enum.ProductPurchaseDecision.PurchaseGranted
		end

		warn("[MarketplaceService] ProcessReceipt: ProductId " .. tostring(receiptInfo.ProductId) .. " ไม่ได้รับการประมวลผล")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	MarketplaceServiceEngine.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if wasPurchased then
			_executeCallback(_gamePassCallbacks, player, passId)
		else
			if MarketplaceService.OnPromptCancelled then
				MarketplaceService.OnPromptCancelled(player.UserId, passId)
			end
		end
	end)

	MarketplaceServiceEngine.PromptProductPurchaseFinished:Connect(function(userId, productId, wasPurchased)
		if not wasPurchased then
			if MarketplaceService.OnPromptCancelled then
				MarketplaceService.OnPromptCancelled(userId, productId)
			end
		end
	end)

	_G.MarketplaceService = MarketplaceService
end

function MarketplaceService.OnPurchaseFinished(productId, callback, productType)
	if productType == "GamePass" then
		_gamePassCallbacks[productId] = callback
	else
		_devProductCallbacks[productId] = callback
	end
end

function MarketplaceService.PromptPurchase(player, productId, productType)
	if productType == "DevProduct" then
		MarketplaceServiceEngine:PromptProductPurchase(player, productId)
	elseif productType == "GamePass" then
		MarketplaceServiceEngine:PromptGamePassPurchase(player, productId)
	end
end

return MarketplaceService