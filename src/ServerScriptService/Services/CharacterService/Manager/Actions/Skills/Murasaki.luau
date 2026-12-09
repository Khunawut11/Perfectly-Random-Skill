-- Murasaki
local BaseSkill = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MuchachoHitbox = require(ReplicatedStorage:WaitForChild("Util"):WaitForChild("MuchachoHitbox"))
local MurasakiSkill = setmetatable({}, {__index = BaseSkill})
MurasakiSkill.__index = MurasakiSkill
function MurasakiSkill.new(player, character, skillName)
	local self = BaseSkill.new(player, character, skillName)
	setmetatable(self, MurasakiSkill)
	self.ClashWith = {}
	return self
end
function MurasakiSkill:Execute(callbacks)
	self:Run({
		{
			state = "Startup",
			moveable = false,
			iFrame = true,
			execute = function(self)
				self:Broadcast("Response", { Phase = "Startup" })
				if not self.Player then
					local animAsset = ReplicatedStorage.Assets.Skill.Murasaki:FindFirstChild("AnimMurasaki")
					self:PlayAnimation(animAsset)
				end
				task.wait(2.20)
			end,
		},
		{
			state = "Active",
			moveable = false,
			iFrame = true,
			execute = function(self)
				self:Broadcast("Response", { Phase = "Active" })
				task.wait(0.15)
				if self.Cancelled then return end
				local hrp = self.Character:FindFirstChild("HumanoidRootPart")
				if not hrp then return end
				local hitRegistry = {}
				local hitbox = MuchachoHitbox.CreateHitbox()
				hitbox.Size = Vector3.new(14, 14, 14)
				hitbox.CFrame = hrp.CFrame
				hitbox.Visualizer = false
				local params = OverlapParams.new()
				params.FilterDescendantsInstances = {self.Character}
				params.FilterType = Enum.RaycastFilterType.Exclude
				hitbox.OverlapParams = params
				hitbox.Touched:Connect(function(hit, hum)
					local model = hum.Parent
					if not model then return end
					if hitRegistry[model] then return end
					hitRegistry[model] = true
					if model:GetAttribute("IsInvincible") or model:GetAttribute("SkinInvincible") then return end
					local damage = self.Stats.Damage or 80
					hum:TakeDamage(damage)
					local victimHRP = model:FindFirstChild("HumanoidRootPart")
					if victimHRP then
						self:ApplyKnockback(model, {
							direction = self:KnockbackDirectionFrom(hitbox.CFrame, victimHRP, 0.3),
							force = 200,
							duration = 0.6,
						})
						self:ApplyRagdoll(model, 3)
					end
				end)
				hitbox:Start()
				local startTime = tick()
				local startCF = hrp.CFrame
				local targetCF = startCF * CFrame.new(0, 0, -100)
				local duration = 0.5
				while tick() - startTime < duration do
					if self.Cancelled then break end
					local alpha = (tick() - startTime) / duration
					hitbox.CFrame = startCF:Lerp(targetCF, alpha)
					task.wait()
				end
				hitbox:Stop()
			end,
		},
		{
			state = "Recovery",
			moveable = true,
			canInterrupt = false,
			execute = function(self)
				if self.Cancelled then return end
				self:Broadcast("Response", {
					Phase = "Recovery",
					Cooldown = self.Cooldown,
				})
				task.wait(0.5)
			end,
		},
	}, callbacks)
end
return MurasakiSkill