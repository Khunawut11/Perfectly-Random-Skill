-- StarterPlayerScripts/CharacterController/Actions/Skills/Amaterasu (ModuleScript)
local BaseSkill         = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Amaterasu   = setmetatable({}, {__index = BaseSkill})
Amaterasu.__index = Amaterasu

function Amaterasu.new(player, character)
	local self = BaseSkill.new(player, character)
	setmetatable(self, Amaterasu)
	return self
end

function Amaterasu:Execute(extraData)
	if not extraData then return end
	local phase = extraData.Phase

	if phase == "Cast" then
		task.delay(0.08, function()
			local hrp = self.Character and self.Character:FindFirstChild("HumanoidRootPart")
			if not hrp then return end

			local userModel    = ReplicatedStorage.Assets.Skill.Amaterasu["Amaterasu(User)"]:Clone()
			userModel.Parent   = workspace
			userModel:PivotTo(hrp.CFrame)  -- ใช้ PivotTo แทน

			local primaryPart  = userModel.PrimaryPart or userModel:FindFirstChildOfClass("Part")
			local weld         = Instance.new("WeldConstraint")
			weld.Part0         = hrp
			weld.Part1         = primaryPart
			weld.Parent        = userModel

			for _, obj in pairs(userModel:GetDescendants()) do
				if obj:IsA("ParticleEmitter") then
					obj:Emit(obj:GetAttribute("EmitCount") or 10)
				end
			end
		end)

	elseif phase == "Hit" then
		if not extraData.VictimData then return end

		for _, data in ipairs(extraData.VictimData) do
			task.delay(0.13, function()
				local victimChar  = workspace:FindFirstChild(data.CharacterName)
				local victimHRP   = victimChar and victimChar:FindFirstChild("HumanoidRootPart")

				local victimModel  = ReplicatedStorage.Assets.Skill.Amaterasu["Amaterasu(Victim)"]:Clone()
				victimModel.Parent = workspace
				victimModel:PivotTo(data.CF)  -- ใช้ PivotTo แทน

				if victimHRP then
					local primaryPart  = victimModel.PrimaryPart or victimModel:FindFirstChildOfClass("Part")
					local weld         = Instance.new("WeldConstraint")
					weld.Part0         = victimHRP
					weld.Part1         = primaryPart
					weld.Parent        = victimModel
				end

				for _, obj in pairs(victimModel["Amaterasu(Victim)"].END.sharingan:GetDescendants()) do
					if obj:IsA("ParticleEmitter") then
						obj:Emit(obj:GetAttribute("EmitCount") or 10)
					end
				end

				local duration = 3
				for _, obj in pairs(victimModel:GetDescendants()) do
					if obj:IsA("ParticleEmitter") then
						obj.Enabled = true
						task.delay(duration, function()
							if obj and obj.Parent then
								obj.Enabled = false
							end
						end)
					end
				end
			end)
		end
	end
end

return Amaterasu