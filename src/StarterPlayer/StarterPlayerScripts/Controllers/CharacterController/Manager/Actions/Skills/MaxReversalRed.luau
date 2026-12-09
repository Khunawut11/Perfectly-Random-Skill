local BaseSkill         = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local Lighting          = game:GetService("Lighting")

local DEBUG = false
local function log(...) if DEBUG then print(...) end end

local SKILL_NAME = "MaxReversalRed"
local camera     = workspace.CurrentCamera

local MaxReversalRedSkill   = setmetatable({}, {__index = BaseSkill})
MaxReversalRedSkill.__index = MaxReversalRedSkill

function MaxReversalRedSkill.new(player, character)
	local self           = BaseSkill.new(player, character)
	setmetatable(self, MaxReversalRedSkill)
	self.ReversalModel   = nil
	self.ClonedEffects   = {}
	self.AnimTrack       = nil
	self.ColorCorrection = nil
	self.BloomEffect     = nil
	self.ShakeConnection = nil
	self._origBloom      = nil
	self._origAtmo       = nil
	return self
end

local function tweenFOV(fov, duration, style, dir)
	TweenService:Create(camera,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		{ FieldOfView = fov }
	):Play()
end

function MaxReversalRedSkill:_createColorCorrection()
	local cc          = Instance.new("ColorCorrectionEffect")
	cc.TintColor      = Color3.fromRGB(255, 255, 255)
	cc.Saturation     = 0
	cc.Brightness     = 0
	cc.Contrast       = 0
	cc.Parent         = Lighting
	self.ColorCorrection = cc
	return cc
end

function MaxReversalRedSkill:_removeColorCorrection()
	if self.ColorCorrection and self.ColorCorrection.Parent then
		self.ColorCorrection:Destroy()
		self.ColorCorrection = nil
	end
end

function MaxReversalRedSkill:_createBloom()
	local bloom       = Instance.new("BloomEffect")
	bloom.Intensity   = 0
	bloom.Size        = 24
	bloom.Threshold   = 0.95
	bloom.Parent      = Lighting
	self.BloomEffect  = bloom
	return bloom
end

function MaxReversalRedSkill:_removeBloom()
	if self.BloomEffect and self.BloomEffect.Parent then
		self.BloomEffect:Destroy()
		self.BloomEffect = nil
	end
end

function MaxReversalRedSkill:_startShake(intensity, duration, freq)
	self:_stopShake()
	local startTime = tick()
	local f = freq or 1
	self.ShakeConnection = RunService.RenderStepped:Connect(function()
		if tick() - startTime >= duration then
			self:_stopShake()
			return
		end
		local t         = tick() - startTime
		local remaining = 1 - (t / duration)
		local shake     = intensity * remaining
		local wave      = math.sin(t * math.pi * f * 2)
		camera.CFrame   = camera.CFrame * CFrame.new(
			math.random(-100, 100) / 100 * shake,
			wave * shake * 0.6,
			0
		)
	end)
end

function MaxReversalRedSkill:_stopShake()
	if self.ShakeConnection then
		self.ShakeConnection:Disconnect()
		self.ShakeConnection = nil
	end
end

function MaxReversalRedSkill:Cleanup()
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
	self:_removeBloom()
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

function MaxReversalRedSkill:OnEvent(extraData)
	if not extraData then return end
	local phase = extraData.Phase
	log(string.format("[MaxReversalRedSkill Client] Phase: %s", tostring(phase)))

	if phase == "Startup" then
		self:Cleanup()

		local character     = self.Character
		local hrp           = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		local isLocalPlayer = (character == Players.LocalPlayer.Character)

		if isLocalPlayer then
			local hum      = character:FindFirstChildOfClass("Humanoid")
			local animator = hum and hum:FindFirstChildOfClass("Animator")
			if animator then
				local animAsset = ReplicatedStorage.Assets.Skill["Max Reversal Red"]:FindFirstChild("AnimMax Reversal Red")
				if animAsset and _G.AssetController then
					self.AnimTrack = _G.AssetController.GetAnimationTrack(animAsset)
					if self.AnimTrack then self.AnimTrack:Play() end
				else
					warn("[MaxReversalRedSkill Client] AnimMax Reversal Red not found")
				end
			end

			-- Startup: FOV ดึงเข้าเร็ว + atmosphere สีแดงค่อยๆ คลุม
			tweenFOV(58, 0.10, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

			local cc = self:_createColorCorrection()
			TweenService:Create(cc, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TintColor  = Color3.fromRGB(255, 30, 30),
				Saturation = 1.2,
				Brightness = 0.08,
				Contrast   = 0.25,
			}):Play()

			local bloom = self:_createBloom()
			TweenService:Create(bloom, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Intensity = 1.8,
				Threshold = 0.5,
			}):Play()
		end

		local modelTemplate = ReplicatedStorage.Assets.Skill["Max Reversal Red"]:FindFirstChild("Max Reversal Red")
		if not modelTemplate then
			warn("[MaxReversalRedSkill Client] Model template not found")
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
			warn("[MaxReversalRedSkill Client] Model has no PrimaryPart")
		end
		self.ReversalModel = model

		local rightArm       = character:FindFirstChild("Right Arm")
		local playerGrip     = rightArm and rightArm:FindFirstChild("RightGripAttachment")
		local effectTemplate = ReplicatedStorage.Assets.Skill["Max Reversal Red"]:FindFirstChild("RightGripAttachment")

		if playerGrip and effectTemplate then
			for _, child in ipairs(effectTemplate:GetChildren()) do
				local cloned  = child:Clone()
				cloned.Parent = playerGrip
				table.insert(self.ClonedEffects, cloned)
			end
		else
			warn("[MaxReversalRedSkill Client] RightGripAttachment not found")
		end

		local m    = model
		local grip = playerGrip

		task.delay(0.00, function()
			if not m.Parent then return end
			setEnabled(grip, true)
		end)

		task.delay(0.10, function()
			if not m.Parent then return end
			setEnabled(grip, false)
		end)

		task.delay(0.12, function()
			if not m.Parent then return end
			emitAll(m)

			if isLocalPlayer then
				-- Impact: FOV kick กระแทกแล้ว spring กลับ
				tweenFOV(85, 0.04, Enum.EasingStyle.Linear)
				task.delay(0.04, function()
					tweenFOV(75, 0.08, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
					task.delay(0.08, function()
						tweenFOV(70, 0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
					end)
				end)

				-- สั่นกล้องแรง มี wave
				self:_startShake(0.45, 0.7, 18)

				-- flash ขาววาบแล้วคลายแดง
				if self.ColorCorrection then
					TweenService:Create(self.ColorCorrection, TweenInfo.new(0.04, Enum.EasingStyle.Linear), {
						TintColor  = Color3.fromRGB(255, 200, 200),
						Brightness = 0.35,
						Saturation = 0.3,
					}):Play()
					task.delay(0.04, function()
						if not self.ColorCorrection then return end
						TweenService:Create(self.ColorCorrection, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							TintColor  = Color3.fromRGB(255, 255, 255),
							Saturation = 0,
							Brightness = 0,
							Contrast   = 0,
						}):Play()
						task.delay(0.9, function()
							self:_removeColorCorrection()
						end)
					end)
				end

				-- bloom จางลง
				if self.BloomEffect then
					TweenService:Create(self.BloomEffect, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Intensity = 0,
						Threshold = 0.95,
					}):Play()
					task.delay(0.9, function()
						self:_removeBloom()
					end)
				end
			end
		end)

		task.delay(3.00, function()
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

return MaxReversalRedSkill