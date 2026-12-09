local BaseProduct = require(script.Parent.Parent.BaseProduct)

local DonationProduct = setmetatable({}, { __index = BaseProduct })
DonationProduct.__index = DonationProduct
DonationProduct.Category = "Donations"

function DonationProduct.New(player, itemData, currencySpent)
	return setmetatable(BaseProduct.New(player, itemData, currencySpent), DonationProduct)
end

function DonationProduct:Grant()
	local profile = self:GetProfile()
	if not profile then return false end
	profile.Data.purchases.totalDonatedRobux += self.currencySpent
	return true
end

return DonationProduct