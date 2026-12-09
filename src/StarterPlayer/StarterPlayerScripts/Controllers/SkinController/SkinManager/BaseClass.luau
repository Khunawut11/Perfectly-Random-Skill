local BaseClass = {}
BaseClass.__index = BaseClass

function BaseClass.New(character, skinName)
	local self = setmetatable({}, BaseClass)
	self.character = character
	self.skinName = skinName
	return self
end

function BaseClass:ApplyVisuals() end
function BaseClass:RemoveVisuals() end

function BaseClass:Destroy()
	self:RemoveVisuals()
end

return BaseClass