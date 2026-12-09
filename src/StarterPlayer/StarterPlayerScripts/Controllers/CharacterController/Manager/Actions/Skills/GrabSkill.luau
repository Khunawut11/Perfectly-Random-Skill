local BaseSkill = require(script.Parent.Parent.Parent.BaseSkill)

local DEBUG = false
local function log(...) if DEBUG then print(...) end end

local SKILL_NAME = "GrabSkill"

local GrabSkill   = setmetatable({}, {__index = BaseSkill})
GrabSkill.__index = GrabSkill

function GrabSkill.new(player, character)
	local self       = BaseSkill.new(player, character)
	setmetatable(self, GrabSkill)
	self.ActiveBall  = nil
	self.ClashEffect = nil
	return self
end

function GrabSkill:Cleanup()
	if self.ActiveBall and self.ActiveBall.Parent then
		self.ActiveBall:Destroy()
		self.ActiveBall = nil
	end
	if self.ClashEffect and self.ClashEffect.Parent then
		self.ClashEffect:Destroy()
		self.ClashEffect = nil
	end
end

function GrabSkill:OnEvent(extraData)
	if not extraData then return end
	local phase = extraData.Phase
	log(string.format("[GrabSkill Client] Phase: %s", tostring(phase)))

	if phase == "Startup" then
		self:Cleanup()
		self.ActiveBall              = Instance.new("Part")
		self.ActiveBall.Name         = "GrabBall"
		self.ActiveBall.Anchored     = true
		self.ActiveBall.CanCollide   = false
		self.ActiveBall.CastShadow   = false
		self.ActiveBall.Shape        = Enum.PartType.Ball
		self.ActiveBall.Size         = Vector3.new(2, 2, 2)
		self.ActiveBall.Color        = Color3.fromRGB(80, 180, 255)
		self.ActiveBall.Material     = Enum.Material.Neon
		self.ActiveBall.Transparency = 0.2
		self.ActiveBall.CFrame       = extraData.StartCFrame * CFrame.new(0, 0, -3)
		self.ActiveBall.Parent       = workspace

		local light      = Instance.new("PointLight")
		light.Color      = Color3.fromRGB(80, 180, 255)
		light.Brightness = 3
		light.Range      = 12
		light.Parent     = self.ActiveBall

	elseif phase == "Active" then
		if self.ActiveBall and self.ActiveBall.Parent then
			local ball      = self.ActiveBall
			self.ActiveBall = nil
			task.spawn(function()
				for i = 1, 3 do
					ball.Transparency = 0.1
					task.wait(0.04)
					ball.Transparency = 0.8
					task.wait(0.04)
				end
				ball:Destroy()
			end)
		end

		if extraData.DidHit and extraData.TargetCF then
			self:SpawnImpact(extraData.TargetCF, Vector3.new(6, 6, 6), Color3.fromRGB(255, 200, 50))
		end

	elseif phase == "HitConfirm" then
		self:SpawnImpact(extraData.TargetCF, Vector3.new(5, 5, 5), Color3.fromRGB(255, 60, 60))

	elseif phase == "Recovery" then
		self:StartCooldown(SKILL_NAME, extraData.Cooldown or 0)
		self.Finished = true

	elseif phase == "ClashStart" then
		self:Cleanup()

		local charA = extraData.PlayerA and extraData.PlayerA.Character
		local charB = extraData.PlayerB and extraData.PlayerB.Character
		local hrpA  = charA and charA:FindFirstChild("HumanoidRootPart")
		local hrpB  = charB and charB:FindFirstChild("HumanoidRootPart")

		local midCF = (hrpA and hrpB)
			and CFrame.new((hrpA.Position + hrpB.Position) / 2)
			or CFrame.new(0, 0, 0)

		self.ClashEffect              = Instance.new("Part")
		self.ClashEffect.Name         = "ClashEffect"
		self.ClashEffect.Anchored     = true
		self.ClashEffect.CanCollide   = false
		self.ClashEffect.CastShadow   = false
		self.ClashEffect.Shape        = Enum.PartType.Ball
		self.ClashEffect.Size         = Vector3.new(1, 1, 1)
		self.ClashEffect.Color        = Color3.fromRGB(255, 255, 100)
		self.ClashEffect.Material     = Enum.Material.Neon
		self.ClashEffect.Transparency = 0.1
		self.ClashEffect.CFrame       = midCF
		self.ClashEffect.Parent       = workspace

		local light      = Instance.new("PointLight")
		light.Color      = Color3.fromRGB(255, 220, 50)
		light.Brightness = 8
		light.Range      = 30
		light.Parent     = self.ClashEffect

		local effect = self.ClashEffect
		task.spawn(function()
			while effect and effect.Parent do
				effect.Size         = Vector3.new(4, 4, 4)
				effect.Transparency = 0.1
				task.wait(0.15)
				effect.Size         = Vector3.new(2, 2, 2)
				effect.Transparency = 0.5
				task.wait(0.15)
			end
		end)

	elseif phase == "ClashEnd" then
		if self.ClashEffect and self.ClashEffect.Parent then
			local effect     = self.ClashEffect
			self.ClashEffect = nil
			task.spawn(function()
				for i = 1, 5 do
					effect.Transparency = 0.1
					effect.Size         = Vector3.new(5 + i, 5 + i, 5 + i)
					task.wait(0.05)
					effect.Transparency = 0.8
					task.wait(0.05)
				end
				effect:Destroy()
			end)
		end

		local winnerChar = extraData.Winner and extraData.Winner.Character
		local winnerHRP  = winnerChar and winnerChar:FindFirstChild("HumanoidRootPart")
		if winnerHRP then
			self:SpawnImpact(winnerHRP.CFrame, Vector3.new(8, 8, 8), Color3.fromRGB(100, 255, 100))
		end

		local isLoser = extraData.Loser == self.Player
		local cd      = (extraData.Cooldown or 0) * (isLoser and 0.75 or 1)
		self:StartCooldown(SKILL_NAME, cd)
		self.Finished = true
	end
end

function GrabSkill:SpawnImpact(cf, size, color)
	local impact          = Instance.new("Part")
	impact.Anchored       = true
	impact.CanCollide     = false
	impact.CastShadow     = false
	impact.Size           = size
	impact.CFrame         = cf
	impact.Color          = color
	impact.Material       = Enum.Material.Neon
	impact.Transparency   = 0.3
	impact.Shape          = Enum.PartType.Ball
	impact.Parent         = workspace

	task.spawn(function()
		for i = 1, 4 do
			impact.Transparency = 0.2
			impact.Size         = size * (1 + i * 0.15)
			task.wait(0.04)
			impact.Transparency = 0.7
			task.wait(0.04)
		end
		impact:Destroy()
	end)
end

return GrabSkill