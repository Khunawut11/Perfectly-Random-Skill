-- ReversalRed
local BaseSkill = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MuchachoHitbox = require(ReplicatedStorage:WaitForChild("Util"):WaitForChild("MuchachoHitbox"))
local ReversalRedSkill = setmetatable({}, {__index = BaseSkill})
ReversalRedSkill.__index = ReversalRedSkill
function ReversalRedSkill.new(player, character, skillName)
	local self = BaseSkill.new(player, character, skillName)
	setmetatable(self, ReversalRedSkill)
	self.ClashWith = {}
	return self
end
function ReversalRedSkill:Execute(callbacks)
	self:Run({
		{
			state = "Startup",
			moveable = false,
			iFrame = true,
			execute = function(self)
				self:Broadcast("Response", { Phase = "Startup" })
				if not self.Player then
					local animAsset = ReplicatedStorage.Assets.Skill["Reversal Red"]:FindFirstChild("AnimReversal Red")
					self:PlayAnimation(animAsset)
				end
				task.wait(0.8)
			end,
		},
		{
			state = "Active",
			moveable = false,
			execute = function(self)
				self:Broadcast("Response", { Phase = "Active" })
				local hrp = self.Character:FindFirstChild("HumanoidRootPart")
				if not hrp then return end
				local hitRegistry = {}
				local hitbox = MuchachoHitbox.CreateHitbox()
				hitbox.Size = Vector3.new(30, 30, 30)
				hitbox.CFrame = hrp
				hitbox.Visualizer = true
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
					local damage = self.Stats.Damage or 10
					hum:TakeDamage(damage)
					local victimHRP = model:FindFirstChild("HumanoidRootPart")
					if victimHRP then
						self:ApplyKnockback(model, {
							direction = self:KnockbackDirectionFrom(hrp.CFrame, victimHRP, 0.2),
							force = 40,
							duration = 0.2,
						})
					end
				end)
				hitbox:Start()
				task.wait(0.46)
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
return ReversalRedSkill