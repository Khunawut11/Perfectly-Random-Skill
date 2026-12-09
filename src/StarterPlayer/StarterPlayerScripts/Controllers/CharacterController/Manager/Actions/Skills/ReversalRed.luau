local BaseSkill         = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local Debris            = game:GetService("Debris")

local DEBUG = false
local function log(...) if DEBUG then print(...) end end

local SKILL_NAME = "ReversalRed"
local camera     = workspace.CurrentCamera

local ReversalRedSkill   = setmetatable({}, {__index = BaseSkill})
ReversalRedSkill.__index = ReversalRedSkill

function ReversalRedSkill.new(player, character)
	local self           = BaseSkill.new(player, character)
	setmetatable(self, ReversalRedSkill)
	self.ReversalModel   = nil
	self.ClonedEffects   = {}
	self.AnimTrack       = nil
	self.ColorCorrection = nil
	self.ShakeConnection = nil
	return self
end

function ReversalRedSkill:_createColorCorrection()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.TintColor  = Color3.fromRGB(255, 255, 255)
	cc.Saturation = 0
	cc.Brightness = 0
	cc.Contrast   = 0
	cc.Parent     = game:GetService("Lighting")
	self.ColorCorrection = cc
	return cc
end

function ReversalRedSkill:_removeColorCorrection()
	if self.ColorCorrection and self.ColorCorrection.Parent then
		self.ColorCorrection:Destroy()
		self.ColorCorrection = nil
	end
end

function ReversalRedSkill:_startShake(intensity, duration)
	self:_stopShake()
	local startTime = tick()
	self.ShakeConnection = RunService.RenderStepped:Connect(function()
		if tick() - startTime >= duration then
			self:_stopShake()
			return
		end
		local remaining = 1 - ((tick() - startTime) / duration)
		local shake = intensity * remaining
		camera.CFrame = camera.CFrame * CFrame.new(
			math.random(-100, 100) / 100 * shake,
			math.random(-100, 100) / 100 * shake,
			0
		)
	end)
end

function ReversalRedSkill:_stopShake()
	if self.ShakeConnection then
		self.ShakeConnection:Disconnect()
		self.ShakeConnection = nil
	end
end

function ReversalRedSkill:Cleanup()
	if self.ReversalModel and self.ReversalModel.Parent then
		self.ReversalModel:Destroy()
		self.ReversalModel = nil
	end
	for _, effect in ipairs(self.ClonedEffects) do
		if effect and effect.Parent then effect:Destroy() end
	end
	self.ClonedEffects = {}
	if self.AnimTrack then
		self.AnimTrack:Stop()
		self.AnimTrack = nil
	end
	self:_stopShake()
	self:_removeColorCorrection()
end

local function setEnabled(obj, value)
	if not obj then return end
	for _, v in ipairs(obj:GetDescendants()) do
		if v:IsA("ParticleEmitter") or v:IsA("Beam") then
			v.Enabled = value
		end
	end
end

local function emitAll(obj)
	if not obj then return end
	for _, p in ipairs(obj:GetDescendants()) do
		if p:IsA("ParticleEmitter") then
			p:Emit(p:GetAttribute("EmitCount") or 10)
		end
	end
end

local function tweenFOV(fov, duration)
	TweenService:Create(camera, TweenInfo.new(duration), {
		FieldOfView = fov
	}):Play()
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

function ReversalRedSkill:OnEvent(extraData)
	if not extraData then return end
	local phase = extraData.Phase
	log(string.format("[ReversalRedSkill Client] Phase: %s", tostring(phase)))

	if phase == "Startup" then
		self:Cleanup()

		local character = self.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		local isLocalPlayer = (character == Players.LocalPlayer.Character)

		if isLocalPlayer then
			local hum      = character:FindFirstChildOfClass("Humanoid")
			local animator = hum and hum:FindFirstChildOfClass("Animator")
			if animator then
				local animAsset = ReplicatedStorage.Assets.Skill["Reversal Red"]:FindFirstChild("AnimReversal Red")
				if animAsset and _G.AssetController then
					self.AnimTrack = _G.AssetController.GetAnimationTrack(animAsset)
					if self.AnimTrack then self.AnimTrack:Play() end
				else
					warn("[ReversalRedSkill Client] AnimReversal Red not found")
				end
			end

			tweenFOV(65, 0.54)
			local cc = self:_createColorCorrection()
			TweenService:Create(cc, TweenInfo.new(0.54, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TintColor  = Color3.fromRGB(255, 80, 80),
				Saturation = 0.8,
				Brightness = 0.04,
				Contrast   = 0.15,
			}):Play()
		end

		local modelTemplate = ReplicatedStorage.Assets.Skill["Reversal Red"]:FindFirstChild("Reversal Red")
		if not modelTemplate then
			warn("[ReversalRedSkill Client] Model template not found")
			return
		end

		local model  = modelTemplate:Clone()
		model.Parent = workspace

		local primaryPart = model.PrimaryPart
		if primaryPart then
			model:PivotTo(hrp.CFrame)
			local weld  = Instance.new("WeldConstraint")
			weld.Part0  = hrp
			weld.Part1  = primaryPart
			weld.Parent = primaryPart
		else
			warn("[ReversalRedSkill Client] Model has no PrimaryPart")
		end
		self.ReversalModel = model

		local rightArm       = character:FindFirstChild("Right Arm")
		local playerGrip     = rightArm and rightArm:FindFirstChild("RightGripAttachment")
		local effectTemplate = ReplicatedStorage.Assets.Skill["Reversal Red"]:FindFirstChild("RightGripAttachment")

		if playerGrip and effectTemplate then
			for _, child in ipairs(effectTemplate:GetChildren()) do
				local cloned  = child:Clone()
				cloned.Parent = playerGrip
				table.insert(self.ClonedEffects, cloned)
			end
		else
			warn("[ReversalRedSkill Client] RightGripAttachment not found")
		end

		local m    = model
		local grip = playerGrip

		task.delay(0.12, function()
			if not m.Parent then return end
			setEnabled(grip, true)
		end)

		-- เล่นเสียงตรงนี้ (0.45 วินาที)
		task.delay(0.3, function()
			if self.Finished or self.Cancelled or not self.Character then return end
			local soundAsset = ReplicatedStorage.Assets.Skill["Reversal Red"]:FindFirstChild("SoundReversal Red")
			playSound(self.Character, soundAsset)
		end)

		task.delay(0.54, function()
			if not m.Parent then return end
			setEnabled(grip, false)
		end)

		task.delay(1.00, function()
			if not m.Parent then return end
			emitAll(m)

			if isLocalPlayer then
				tweenFOV(80, 0.06)
				task.delay(0.06, function() tweenFOV(70, 0.5) end)
				self:_startShake(0.28, 0.5)
				if self.ColorCorrection then
					TweenService:Create(self.ColorCorrection, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						TintColor  = Color3.fromRGB(255, 255, 255),
						Saturation = 0,
						Brightness = 0,
						Contrast   = 0,
					}):Play()
					task.delay(0.8, function()
						self:_removeColorCorrection()
					end)
				end
			end
		end)

		task.delay(4.00, function()
			if m and m.Parent then
				m:Destroy()
				self.ReversalModel = nil
			end
			for _, effect in ipairs(self.ClonedEffects) do
				if effect and effect.Parent then effect:Destroy() end
			end
			self.ClonedEffects = {}
		end)

	elseif phase == "Recovery" then
		self:StartCooldown(SKILL_NAME, extraData.Cooldown or 0)
		self.Finished = true
	end
end

return ReversalRedSkill