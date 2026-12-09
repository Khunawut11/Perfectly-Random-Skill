local BaseSkill = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RCTSkill = setmetatable({}, {__index = BaseSkill})
RCTSkill.__index = RCTSkill

function RCTSkill.new(player, character, skillName)
	local self = BaseSkill.new(player, character, skillName)
	setmetatable(self, RCTSkill)
	self.ClashWith = {}
	return self
end

function RCTSkill:Execute(callbacks)
	self:Run({
		{
			state = "Startup",
			moveable = true,
			execute = function(self)
				self:Broadcast("Response", { Phase = "Startup" })

				-- [เพิ่ม] บอทไม่มี Player → เล่น animation ฝั่ง Server
				-- RCT อาจไม่มี anim asset แยก ถ้าไม่มีก็ข้ามไปเงียบๆ
				if not self.Player then
					local skillFolder = ReplicatedStorage.Assets.Skill:FindFirstChild("Reverse Cursed Technique")
					local animAsset = skillFolder and skillFolder:FindFirstChild("AnimReverseCursedTechnique")
					if animAsset then
						self:PlayAnimation(animAsset)
					end
				end

				task.wait(0.3)
			end,
		},
		{
			state = "Recovery",
			moveable = true,
			canInterrupt = false,
			execute = function(self)
				if self.Cancelled then return end

				self:Broadcast("Response", { Phase = "HealStart" })

				local character = self.Character
				local entityKey = self.EntityKey

				task.spawn(function()
					local hum = character and character:FindFirstChildOfClass("Humanoid")
					if not hum then return end

					local ticks       = self.Stats.Ticks     or 5
					local interval    = self.Stats.Interval  or 1
					local healPerTick = self.Stats.HealAmount or 5

					for i = 1, ticks do
						task.wait(interval)
						if not character or not character.Parent then break end
						hum = character:FindFirstChildOfClass("Humanoid")
						if not hum or hum.Health <= 0 then break end

						hum.Health = math.min(hum.Health + healPerTick, hum.MaxHealth)
					end

					callbacks.setCooldown(entityKey, self.Name, self.Cooldown)

					self:Broadcast("Response", {
						Phase = "Recovery",
						Cooldown = self.Cooldown,
					})
				end)

				task.wait(0.05)
			end,
		},
	}, callbacks)
end

return RCTSkill