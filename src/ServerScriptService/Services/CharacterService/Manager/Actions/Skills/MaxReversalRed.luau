-- MaxReversalRed
local BaseSkill = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MuchachoHitbox = require(ReplicatedStorage:WaitForChild("Util"):WaitForChild("MuchachoHitbox"))
local MaxReversalRedSkill = setmetatable({}, {__index = BaseSkill})
MaxReversalRedSkill.__index = MaxReversalRedSkill
function MaxReversalRedSkill.new(player, character, skillName)
	local self = BaseSkill.new(player, character, skillName)
	setmetatable(self, MaxReversalRedSkill)
	self.ClashWith = {}
	return self
end
function MaxReversalRedSkill:Execute(callbacks)
	self:Run({
		{
			state = "Startup",
			moveable = false,
			execute = function(self)
				self:Broadcast("Response", { Phase = "Startup" })
				if not self.Player then
					local animAsset = ReplicatedStorage.Assets.Skill["Max Reversal Red"]:FindFirstChild("AnimMax Reversal Red")
					self:PlayAnimation(animAsset)
				end
				task.wait(0.10)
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
				hitbox.Size = Vector3.new(10, 10, 40)
				hitbox.CFrame = hrp
				hitbox.Offset = CFrame.new(0, 0, -20)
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
					local damage = self.Stats.Damage or 25
					hum:TakeDamage(damage)
					local victimHRP = model:FindFirstChild("HumanoidRootPart")
					if victimHRP then
						self:ApplyKnockback(model, {
							direction = self:KnockbackDirectionFrom(hrp.CFrame, victimHRP, 0.25),
							force = 100,
							duration = 0.4,
						})
						self:ApplyRagdoll(model, 3)
					end
				end)
				hitbox:Start()
				task.wait(0.02)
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
return MaxReversalRedSkill