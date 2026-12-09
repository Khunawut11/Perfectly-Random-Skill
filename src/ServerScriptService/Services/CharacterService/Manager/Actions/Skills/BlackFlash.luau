-- BlackFlash
local BaseSkill = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MuchachoHitbox = require(ReplicatedStorage:WaitForChild("Util"):WaitForChild("MuchachoHitbox"))
local BlackFlashSkill = setmetatable({}, {__index = BaseSkill})
BlackFlashSkill.__index = BlackFlashSkill
function BlackFlashSkill.new(player, character, skillName)
	local self = BaseSkill.new(player, character, skillName)
	setmetatable(self, BlackFlashSkill)
	self.ClashWith = {}
	return self
end
function BlackFlashSkill:Execute(callbacks)
	self:Run({
		{
			state = "Startup",
			moveable = true,
			execute = function(self)
				self:Broadcast("Response", { Phase = "Startup" })
				if not self.Player then
					local animAsset = ReplicatedStorage.Assets.Skill.BlackFlash:FindFirstChild("AnimBlackFlash")
					self:PlayAnimation(animAsset)
				end
				task.wait(0.55)
			end,
		},
		{
			state = "Active",
			moveable = true,
			execute = function(self)
				self:Broadcast("Response", { Phase = "Active" })
				if self.Cancelled then return end
				local hrp = self.Character:FindFirstChild("HumanoidRootPart")
				if not hrp then return end
				local hitRegistry = {}
				local hitbox = MuchachoHitbox.CreateHitbox()
				hitbox.Size = Vector3.new(6, 6, 6)
				hitbox.CFrame = hrp
				hitbox.Offset = CFrame.new(0, 0, -4)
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
					local damage = self.Stats.Damage or 40
					hum:TakeDamage(damage)
					local victimHRP = model:FindFirstChild("HumanoidRootPart")
					if victimHRP then
						self:ApplyKnockback(model, {
							direction = self:KnockbackDirectionFrom(hrp.CFrame * hitbox.Offset, victimHRP, 0.3),
							force = 80,
							duration = 0.3,
						})
						self:Broadcast("Response", { Phase = "Hit" })
					end
				end)
				hitbox:Start()
				task.wait(0.70)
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
				task.wait(0.05)
			end,
		},
	}, callbacks)
end
return BlackFlashSkill