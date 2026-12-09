local BaseProduct = {}
BaseProduct.__index = BaseProduct

function BaseProduct.New(player, itemData, currencySpent)
	local self = setmetatable({}, BaseProduct)
	self.player = player
	self.itemData = itemData
	self.currencySpent = currencySpent
	return self
end

function BaseProduct:GetProfile()
	return _G.ProfileStore and _G.ProfileStore.getProfile(self.player)
end

function BaseProduct:Grant()
	return false
end

return BaseProduct