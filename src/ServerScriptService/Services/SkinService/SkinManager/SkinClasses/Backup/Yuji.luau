local BaseClass = require(script.Parent.Parent.BaseClass)

local Yuji = setmetatable({}, { __index = BaseClass })
Yuji.__index = Yuji

function Yuji.New(player, character, skinName)
	local self = setmetatable(BaseClass.New(player, character, skinName), Yuji)
	return self
end

return Yuji