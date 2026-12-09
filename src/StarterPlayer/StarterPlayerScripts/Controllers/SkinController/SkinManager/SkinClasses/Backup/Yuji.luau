local BaseClass = require(script.Parent.Parent.BaseClass)

local Yuji = setmetatable({}, { __index = BaseClass })
Yuji.__index = Yuji

function Yuji.New(character)
	local self = setmetatable(BaseClass.New(character), Yuji)
	return self
end

function Yuji:ApplyVisuals()
end

function Yuji:RemoveVisuals()
end

return Yuji