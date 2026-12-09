local BaseClass = require(script.Parent.Parent.BaseClass)
local _G = getfenv(0)._G

local RandomGuy = setmetatable({}, { __index = BaseClass })
RandomGuy.__index = RandomGuy

function RandomGuy.New(player, character, skinName)
	local self = setmetatable(BaseClass.New(player, character, skinName), RandomGuy)
	self._rolls = {0, 0, 0}
	self._luckySevens = 0
	self._isJackpot = false
	return self
end

function RandomGuy:_rollLuck()
	self._luckySevens = 0
	self._rolls = {}

	for i = 1, 3 do
		local num = math.random(0, 9)
		self._rolls[i] = num
		if num == 7 then 
			self._luckySevens += 1 
		end
	end

	self._isJackpot = (self._rolls[1] == self._rolls[2] and self._rolls[2] == self._rolls[3])

	if self._isJackpot and self.character then
		local humanoid = self.character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = humanoid.MaxHealth
			local healConn
			healConn = humanoid.HealthChanged:Connect(function(hp)
				if hp < humanoid.MaxHealth then
					humanoid.Health = humanoid.MaxHealth
				end
			end)

			task.delay(4.11, function()
				if healConn then healConn:Disconnect() end
			end)
		end
	end
end

function RandomGuy:GetGuaranteedTags()
	self:_rollLuck()

	local tags = {}
	local ultCount = math.min(self._luckySevens, 4)

	for i = 1, ultCount do
		table.insert(tags, {"Ultimate"})
	end

	for i = ultCount + 1, 4 do
		table.insert(tags, {})
	end

	return tags
end

function RandomGuy:OnMatchStart()
	if _G.SkinService then
		_G.SkinService.BroadcastVisual(self.entityKey, "RandomGuy", { 
			rolls = self._rolls, 
			isJackpot = self._isJackpot 
		})
	end
end

return RandomGuy