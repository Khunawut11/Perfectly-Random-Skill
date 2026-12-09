local BaseProduct = require(script.Parent.Parent.BaseProduct)

local PassProduct = setmetatable({}, { __index = BaseProduct })
PassProduct.__index = PassProduct
PassProduct.Category = "Passes"

function PassProduct.New(player, itemData, currencySpent)
	return setmetatable(BaseProduct.New(player, itemData, currencySpent), PassProduct)
end

function PassProduct:Grant()
	local profile = self:GetProfile()
	if not profile then return false end
	profile.Data.purchases.ownedGamepasses[self.itemData.Id] = true
	self.player:SetAttribute(self.itemData.Id, true)
	return true
end

return PassProduct