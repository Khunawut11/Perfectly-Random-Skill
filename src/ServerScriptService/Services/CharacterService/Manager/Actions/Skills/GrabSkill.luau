local BaseSkill = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SkillEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkillEvent")
local MuchachoHitbox = require(ReplicatedStorage:WaitForChild("Util"):WaitForChild("MuchachoHitbox"))

local GrabSkill = setmetatable({}, {__index = BaseSkill})
GrabSkill.__index = GrabSkill

function GrabSkill.new(player, character)
	local self = BaseSkill.new(player, character)
	setmetatable(self, GrabSkill)
	self.Name = "GrabSkill"
	self.Cooldown = 4
	self.ClashRange = 20
	self.ClashWith = {
		["GrabSkill"] = {
			duration = 1.5,
			onClashStart = function(inst, playerA, playerB)
				SkillEvent:FireAllClients(playerA, "Response", "GrabSkill", {
					Phase = "ClashStart",
					PlayerA = playerA,
					PlayerB = playerB,
				})
			end,
			onClashEnd = function(inst, winner, loser)
				SkillEvent:FireAllClients(winner, "Response", "GrabSkill", {
					Phase = "ClashEnd",
					Winner = winner,
					Loser = loser,
				})
			end,
		},
	}
	return self
end

function GrabSkill:Execute(callbacks)
	local hrp = self.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	self:Run({
		{
			state = "Startup",
			execute = function(self)
				SkillEvent:FireAllClients(self.Player, "Response", "GrabSkill", {
					Phase = "Startup",
					StartCFrame = hrp.CFrame,
				})
				task.wait(0.2)
			end,
		},
		{
			state = "Active",
			execute = function(self)
				local travelTime = 0.4
				local traveled = 0
				local stepTime = 0.05
				local stepDist = 8

				local hitbox = MuchachoHitbox.CreateHitbox()
				hitbox.Size = Vector3.new(3, 3, 3)
				hitbox.CFrame = hrp
				hitbox.DetectionMode = "HitOnce"
				hitbox.Visualizer = false

				local params = OverlapParams.new()
				params.FilterDescendantsInstances = {self.Character}
				params.FilterType = Enum.RaycastFilterType.Exclude
				hitbox.OverlapParams = params
				
				hitbox.Touched:Connect(function(hit, hum)
					local model = hum.Parent
					if model and hum.Health > 0 and not self.HitTargets[model] then
						self.HitTargets[model] = true
						table.insert(self.HitResults, { Model = model, Humanoid = hum, HitCF = hitbox.CFrame * hitbox.Offset })
					end
				end)

				hitbox:Start()

				while traveled < travelTime and #self.HitResults == 0 and not self.Cancelled do
					hitbox.Offset = CFrame.new(0, 0, -(4 + traveled * stepDist / stepTime))
					traveled = traveled + stepTime
					task.wait(stepTime)
				end

				hitbox:Stop()

				if self.IsClashing then return end

				SkillEvent:FireAllClients(self.Player, "Response", "GrabSkill", {
					Phase = "Active",
					StartCF = hrp.CFrame,
					DidHit = #self.HitResults > 0,
					TargetCF = #self.HitResults > 0
						and self.HitResults[1].Model:FindFirstChild("HumanoidRootPart")
						and self.HitResults[1].Model:FindFirstChild("HumanoidRootPart").CFrame
						or nil,
				})
			end,
		},
		{
			state = "HitConfirm",
			execute = function(self)
				if #self.HitResults == 0 then return end

				local target = self.HitResults[1]
				local targetRoot = target.Model:FindFirstChild("HumanoidRootPart")
				if not targetRoot then return end

				hrp.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3)

				for i = 1, 5 do
					if self.Cancelled then break end
					if target.Humanoid.Health <= 0 then break end
					target.Humanoid:TakeDamage(10)
					task.wait(0.12)
				end

				SkillEvent:FireAllClients(self.Player, "Response", "GrabSkill", {
					Phase = "HitConfirm",
					TeleportCF = hrp.CFrame,
					TargetCF = targetRoot.CFrame,
				})
				task.wait(0.2)
			end,
		},
		{
			state = "Recovery",
			execute = function(self)
				if self.Cancelled then return end
				SkillEvent:FireAllClients(self.Player, "Response", "GrabSkill", {
					Phase = "Recovery",
					Cooldown = self.Cooldown,
				})
				task.wait(0.5)
			end,
		},
	}, callbacks)
end

return GrabSkill