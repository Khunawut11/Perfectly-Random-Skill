local BaseSkill = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local SKILL_NAME = "BlackFlash"

local BlackFlashSkill = setmetatable({}, {__index = BaseSkill})
BlackFlashSkill.__index = BlackFlashSkill

function BlackFlashSkill.new(player, character)
	local self = BaseSkill.new(player, character)
	setmetatable(self, BlackFlashSkill)
	self.SpawnedParts = {}
	self.HitConfirmed = false
	self.ReadyToEmit = false
	self.AnimTrack = nil
	return self
end

function BlackFlashSkill:Cleanup()
	for _, obj in ipairs(self.SpawnedParts) do
		if obj and obj.Parent then obj:Destroy() end
	end
	self.SpawnedParts = {}
	self.HitConfirmed = false
	self.ReadyToEmit = false
	if self.AnimTrack then
		self.AnimTrack:Stop()
		self.AnimTrack = nil
	end
end

local function emitSpawnedParts(parts)
	for _, obj in ipairs(parts) do
		if obj and obj.Parent then
			if obj:IsA("ParticleEmitter") then
				obj:Emit(obj:GetAttribute("EmitCount") or 10)
			end
			for _, v in ipairs(obj:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v:Emit(v:GetAttribute("EmitCount") or 10)
				end
			end
		end
	end
end

local function playSound(character, soundAsset)
	if not soundAsset or not character then return end
	local hrp = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
	if not hrp then return end

	local sound = soundAsset:Clone()
	sound.Parent = hrp
	sound:Play()
	Debris:AddItem(sound, sound.TimeLength > 0 and sound.TimeLength + 1 or 5)
end

local function applyLightingImpact(character)
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		local flashLight = Instance.new("PointLight")
		flashLight.Color = Color3.fromRGB(255, 10, 10)
		flashLight.Range = 60
		flashLight.Brightness = 25
		flashLight.Shadows = true
		flashLight.Parent = hrp

		local lightTween = TweenService:Create(flashLight, TweenInfo.new(0.15, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Brightness = 0,
			Range = 0
		})
		lightTween:Play()
		Debris:AddItem(flashLight, 0.2)

		local cam = workspace.CurrentCamera
		local dist = (cam.CFrame.Position - hrp.Position).Magnitude

		if dist < 150 then
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Brightness = -0.4
			cc.Contrast = 3
			cc.Saturation = 2
			cc.TintColor = Color3.fromRGB(255, 30, 30)
			cc.Parent = Lighting

			local bloom = Instance.new("BloomEffect")
			bloom.Intensity = 4
			bloom.Size = 56
			bloom.Threshold = 0.8
			bloom.Parent = Lighting

			local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

			local ccTween = TweenService:Create(cc, tweenInfo, {
				Brightness = 0,
				Contrast = 0,
				Saturation = 0,
				TintColor = Color3.fromRGB(255, 255, 255)
			})

			local bloomTween = TweenService:Create(bloom, tweenInfo, {
				Intensity = 0,
				Size = 0
			})

			ccTween:Play()
			bloomTween:Play()

			Debris:AddItem(cc, 0.25)
			Debris:AddItem(bloom, 0.25)
		end
	end
end

function BlackFlashSkill:OnEvent(extraData)
	if not extraData then return end
	local phase = extraData.Phase

	if phase == "Startup" then
		self:Cleanup()

		local character = self.Character
		if not character then return end

		local localCharacter = Players.LocalPlayer.Character
		local isLocalPlayer = (character == localCharacter)

		if isLocalPlayer then
			local hum = character:FindFirstChildOfClass("Humanoid")
			local animator = hum and hum:FindFirstChildOfClass("Animator")
			if animator then
				local animAsset = ReplicatedStorage.Assets.Skill.BlackFlash:FindFirstChild("AnimBlackFlash")
				if animAsset and _G.AssetController then
					self.AnimTrack = _G.AssetController.GetAnimationTrack(animAsset)
					if self.AnimTrack then self.AnimTrack:Play() end
				end
			end
		end

		task.delay(0.17, function()
			local rightHand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
			if not rightHand then return end

			local playerGrip = rightHand:FindFirstChild("RightGripAttachment")
			if not playerGrip then return end

			local template = ReplicatedStorage.Assets.Skill.BlackFlash:FindFirstChild("RightGripAttachment")
			if not template then return end

			local cloned = template:Clone()
			for _, child in ipairs(cloned:GetChildren()) do
				child.Parent = playerGrip
				table.insert(self.SpawnedParts, child)
			end
			cloned:Destroy()
		end)

		task.delay(0.38, function()
			if self.HitConfirmed then
				emitSpawnedParts(self.SpawnedParts)
			else
				self.ReadyToEmit = true
			end
		end)

		task.delay(0.57, function()
			if self.Finished or self.Cancelled then return end
			local swingSound = ReplicatedStorage.Assets.Skill.BlackFlash:FindFirstChild("Swing")
			playSound(character, swingSound)
		end)

		task.delay(1.3, function()
			for _, obj in ipairs(self.SpawnedParts) do
				if obj and obj.Parent then obj:Destroy() end
			end
			self.SpawnedParts = {}
		end)

	elseif phase == "Hit" then
		local hitSound = ReplicatedStorage.Assets.Skill.BlackFlash:FindFirstChild("DivergentFistSound")
		playSound(self.Character, hitSound)

		applyLightingImpact(self.Character)

		if self.ReadyToEmit then
			self.ReadyToEmit = false
			self.HitConfirmed = false
			emitSpawnedParts(self.SpawnedParts)
		else
			self.HitConfirmed = true
		end

	elseif phase == "Recovery" then
		self:StartCooldown(SKILL_NAME, extraData.Cooldown or 0)
		self.Finished = true
	end
end

return BlackFlashSkill