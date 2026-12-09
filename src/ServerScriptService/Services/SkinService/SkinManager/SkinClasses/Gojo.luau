-- Gojo.lua (Server)
local BaseClass = require(script.Parent.Parent.BaseClass)
local _G = getfenv(0)._G

local Gojo = setmetatable({}, { __index = BaseClass })
Gojo.__index = Gojo

function Gojo.New(player, character, skinName)
	local self = setmetatable(BaseClass.New(player, character, skinName), Gojo)
	self.infinityUsed = false
	return self
end

function Gojo:BindStates()
	BaseClass.BindStates(self)
	self:BindPassive()
end

function Gojo:BindPassive()
	if not self.humanoid then return end
	local healthConnection
	healthConnection = self.humanoid.HealthChanged:Connect(function(currentHealth)
		local threshold = self.humanoid.MaxHealth * 0.3
		if not self.infinityUsed and currentHealth <= threshold and currentHealth > 0 then
			self:ActivateInfinity()
		end
	end)
	table.insert(self.connections, healthConnection)
end

function Gojo:ActivateInfinity()
	self.infinityUsed = true
	if not self.character then return end
	if _G.StateManagerService then
		_G.StateManagerService.SetSkinInvincible(self.character, true)
	end
	if _G.SkinService then
		_G.SkinService.BroadcastVisual(self.player, "Gojo", { event = "InfinityActivated" })
	end
	task.delay(5, function()
		if self.character and _G.StateManagerService then
			_G.StateManagerService.SetSkinInvincible(self.character, false)
		end
	end)
end

function Gojo:GetSkillWeightModifiers()
	return { ["Gojo"] = 1.2 }
end

return Gojo