-- ServerScriptService/CharacterService/Actions/Skills/Amaterasu (ModuleScript)
local BaseSkill  = require(script.Parent.Parent.Parent.BaseSkill)
local SkillEvent = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("SkillEvent")

local Amaterasu   = setmetatable({}, {__index = BaseSkill})
Amaterasu.__index = Amaterasu

function Amaterasu.new(player, character)
	local self    = BaseSkill.new(player, character)
	setmetatable(self, Amaterasu)
	self.Name     = "Amaterasu"
	self.Cooldown = 4
	return self
end

function Amaterasu:Execute()
	local hrp = self.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	self:Run({

		{
			state   = "Active",
			execute = function(self)
				local hitboxCF   = hrp.CFrame
				local hitboxSize = Vector3.new(10, 10, 10)

				SkillEvent:FireAllClients(self.Player, "Response", "Amaterasu", {
					Phase    = "Cast",
					CasterCF = hrp.CFrame,
				})

				local params = OverlapParams.new()
				params.FilterDescendantsInstances = {self.Character}
				params.FilterType = Enum.RaycastFilterType.Exclude

				for _, part in ipairs(workspace:GetPartBoundsInBox(hitboxCF, hitboxSize, params)) do
					local model = part:FindFirstAncestorOfClass("Model")
					if model and not self.HitTargets[model] then
						local hum = model:FindFirstChildOfClass("Humanoid")
						if hum and hum.Health > 0 then
							self.HitTargets[model] = true
							table.insert(self.HitResults, { Model = model, Humanoid = hum })
						end
					end
				end
			end,
		},

		{
			state   = "HitConfirm",
			execute = function(self)
				if #self.HitResults == 0 then return end

				local victimData = {}
				for _, hit in ipairs(self.HitResults) do
					hit.Humanoid:TakeDamage(30)
					local root = hit.Model:FindFirstChild("HumanoidRootPart")
					if root then
						table.insert(victimData, {
							CF            = root.CFrame,
							CharacterName = hit.Model.Name,
						})
					end
				end

				SkillEvent:FireAllClients(self.Player, "Response", "Amaterasu", {
					Phase      = "Hit",
					VictimData = victimData,
				})
			end,
		},

		{
			state        = "Recovery",
			canInterrupt = true,
			execute      = function(self)
				task.wait(0.8)
			end,
		},

	})
end

return Amaterasu