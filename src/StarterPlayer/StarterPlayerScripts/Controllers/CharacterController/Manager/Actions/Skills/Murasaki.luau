local BaseSkill         = require(script.Parent.Parent.Parent.BaseSkill)
local TweenService      = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")

local DEBUG = false
local function log(...) if DEBUG then print(...) end end

local SKILL_NAME = "Murasaki"
local camera     = workspace.CurrentCamera

local MurasakiSkill   = setmetatable({}, {__index = BaseSkill})
MurasakiSkill.__index = MurasakiSkill

function MurasakiSkill.new(player, character)
	local self         = BaseSkill.new(player, character)
	setmetatable(self, MurasakiSkill)
	self.MurasakiModel    = nil
	self.AnimTrack        = nil
	self.ColorCorrection  = nil
	self.ShakeConnection  = nil
	return self
end

function MurasakiSkill:_createColorCorrection()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.TintColor  = Color3.fromRGB(255, 255, 255)
	cc.Saturation = 0
	cc.Brightness = 0
	cc.Contrast   = 0
	cc.Parent     = game:GetService("Lighting")
	self.ColorCorrection = cc
	return cc
end

function MurasakiSkill:_removeColorCorrection()
	if self.ColorCorrection and self.ColorCorrection.Parent then
		self.ColorCorrection:Destroy()
		self.ColorCorrection = nil
	end
end

function MurasakiSkill:_tweenColorCorrection(tintColor, saturation, brightness, contrast, duration)
	if not self.ColorCorrection then return end
	TweenService:Create(self.ColorCorrection, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TintColor  = tintColor,
		Saturation = saturation,
		Brightness = brightness,
		Contrast   = contrast,
	}):Play()
end

function MurasakiSkill:_startShake(intensity, duration)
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

function MurasakiSkill:_stopShake()
	if self.ShakeConnection then
		self.ShakeConnection:Disconnect()
		self.ShakeConnection = nil
	end
end

function MurasakiSkill:Cleanup()
	if self.MurasakiModel and self.MurasakiModel.Parent then
		self.MurasakiModel:Destroy()
		self.MurasakiModel = nil
	end
	if self.AnimTrack then
		self.AnimTrack:Stop()
		self.AnimTrack = nil
	end
	self:_stopShake()
	self:_removeColorCorrection()
end

local function tweenTransparency(part, transparency, duration)
	if not part or not part:IsA("BasePart") then return end
	TweenService:Create(part, TweenInfo.new(duration), {
		Transparency = transparency
	}):Play()
end

local function tweenFOV(fov, duration)
	TweenService:Create(camera, TweenInfo.new(duration), {
		FieldOfView = fov
	}):Play()
end

local function moveToMarkLoop(part, mark, duration)
	task.spawn(function()
		local startTime = tick()
		local startPos  = part.Position
		while tick() - startTime < duration do
			if not part.Parent or not mark.Parent then break end
			local alpha   = (tick() - startTime) / duration
			part.Position = startPos:Lerp(mark.Position, alpha)
			task.wait()
		end
		if part.Parent and mark.Parent then
			part.Position = mark.Position
		end
	end)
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

function MurasakiSkill:OnEvent(extraData)
	if not extraData then return end
	local phase = extraData.Phase
	log(string.format("[MurasakiSkill Client] Phase: %s", tostring(phase)))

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
				local animAsset = ReplicatedStorage.Assets.Skill.Murasaki:FindFirstChild("AnimMurasaki")
				if animAsset and _G.AssetController then
					self.AnimTrack = _G.AssetController.GetAnimationTrack(animAsset)
					if self.AnimTrack then self.AnimTrack:Play() end
				else
					warn("[MurasakiSkill Client] AnimMurasaki not found")
				end
			end

			-- ColorCorrection เริ่มจากขาว ค่อยๆ shift ไปม่วงตลอด 2.2 วิ ตอนชาร์จ
			local cc = self:_createColorCorrection()
			cc.TintColor  = Color3.fromRGB(255, 255, 255)
			cc.Saturation = 0
			TweenService:Create(cc, TweenInfo.new(2.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				TintColor  = Color3.fromRGB(180, 100, 255),
				Saturation = 0.4,
				Brightness = 0.05,
				Contrast   = 0.1,
			}):Play()
		end

		local modelTemplate = ReplicatedStorage.Assets.Skill.Murasaki:FindFirstChild("Murasaki")
		if not modelTemplate then
			warn("[MurasakiSkill Client] Model template not found")
			return
		end

		local model  = modelTemplate:Clone()
		model.Parent = workspace

		local primaryPart = model:FindFirstChild("Murasaki")
		if primaryPart then
			primaryPart.CFrame = hrp.CFrame
			local weld  = Instance.new("WeldConstraint")
			weld.Part0  = hrp
			weld.Part1  = primaryPart
			weld.Parent = primaryPart
		else
			warn("[MurasakiSkill Client] Murasaki part not found")
		end

		self.MurasakiModel = model

		local m         = model
		local red       = m:FindFirstChild("Redmurahi",      true)
		local blue      = m:FindFirstChild("Bluemurahi",     true)
		local redMark   = m:FindFirstChild("RedmurahiMark",  true)
		local blueMark  = m:FindFirstChild("BluemurahiMark", true)
		local vfx       = m:FindFirstChild("VFXmurahi",      true)
		local emit      = m:FindFirstChild("EmitMurahi",     true)
		local mini      = m:FindFirstChild("minimurahi",     true)
		local hollow    = m:FindFirstChild("HollowPurplehi", true)
		local suckthing = m:FindFirstChild("suckthingmuhi",  true)

		task.delay(0.08, function()
			if not m.Parent then return end
			tweenTransparency(red,  0, 0.2)
			tweenTransparency(blue, 0, 0.2)
			setEnabled(red,  true)
			setEnabled(blue, true)
		end)

		task.delay(0.14, function()
			if not m.Parent then return end
			emitAll(vfx)
		end)

		task.delay(0.28, function()
			if not m.Parent then return end
			moveToMarkLoop(red,  redMark,  0.23)
			moveToMarkLoop(blue, blueMark, 0.23)
			tweenTransparency(red,  1, 0.23)
			tweenTransparency(blue, 1, 0.23)
		end)

		task.delay(0.29, function()
			if not m.Parent then return end
			if isLocalPlayer then tweenFOV(80, 0.05) end
		end)

		task.delay(0.32, function()
			if not m.Parent then return end
			emitAll(emit)
		end)

		task.delay(0.33, function()
			if not m.Parent then return end
			setEnabled(blue, false)
		end)

		task.delay(0.34, function()
			if not m.Parent then return end
			setEnabled(red, false)
			if isLocalPlayer then tweenFOV(70, 0.07) end
		end)

		task.delay(0.41, function()
			if not m.Parent then return end
			if isLocalPlayer then tweenFOV(60, 1.99633333333) end
		end)

		task.delay(1.11, function()
			if not m.Parent then return end
			setEnabled(mini, true)
		end)

		task.delay(1.31, function()
			if not m.Parent then return end
			setEnabled(hollow, true)
		end)

		task.delay(1.45, function()
			if not m.Parent then return end
			if hollow and hollow:IsA("BasePart") then
				TweenService:Create(hollow, TweenInfo.new(0.34), {
					Size = Vector3.new(14, 14, 14)
				}):Play()
			end
		end)

		task.delay(2.00, function()
			if not m.Parent then return end
			setEnabled(mini, false)
		end)

		task.delay(2.19, function()
			if not m.Parent then return end
			if isLocalPlayer then
				tweenFOV(80, 5)
				-- ปล่อยแล้ว สั่นกล้องเบาๆ และคลาย color correction กลับปกติ
				self:_startShake(0.18, 0.6)
				self:_tweenColorCorrection(
					Color3.fromRGB(255, 255, 255),
					0, 0, 0,
					1.2
				)
				task.delay(1.2, function()
					self:_removeColorCorrection()
				end)
			end
		end)

		task.delay(2.21, function()
			if not m.Parent then return end
			emitAll(suckthing)
		end)

		task.delay(2.24, function()
			if not m.Parent then return end
			if isLocalPlayer then tweenFOV(70, 0.10) end
		end)

		task.delay(2.35, function()
			if not m.Parent then return end
			if primaryPart and hollow then
				hollow.Anchored = true
				for _, w in ipairs(primaryPart:GetChildren()) do
					if w:IsA("WeldConstraint") or w:IsA("Weld") then
						if w.Part0 == hollow or w.Part1 == hollow then
							w:Destroy()
						end
					end
				end
			end
			setEnabled(hollow, false)
			if hollow and hollow:IsA("BasePart") then
				TweenService:Create(hollow, TweenInfo.new(0.5, Enum.EasingStyle.Linear), {
					CFrame = hollow.CFrame * CFrame.new(0, 0, 100)
				}):Play()
			end
		end)

		task.delay(4.35, function()
			if hollow and hollow.Parent then hollow:Destroy() end
			if m and m.Parent then
				m:Destroy()
				self.MurasakiModel = nil
			end
		end)

	elseif phase == "Recovery" then
		self:StartCooldown(SKILL_NAME, extraData.Cooldown or 0)
		self.Finished = true
	end
end

return MurasakiSkill