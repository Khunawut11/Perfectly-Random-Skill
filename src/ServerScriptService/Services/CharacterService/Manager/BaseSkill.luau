local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ClashService = require(script.Parent.ClashService)
local Knockback = require(script.Parent.Knockback)
local Ragdoll = require(script.Parent.Ragdoll)
local SkillEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkillEvent")

local BaseSkill = {}
BaseSkill.__index = BaseSkill

function BaseSkill.new(player, character, skillName)
	local self = setmetatable({}, BaseSkill)
	self.Player = player
	self.Character = character
	self.EntityKey = player or character
	self.Name = skillName
	self.Cancelled = false
	self.IsClashing = false
	self.ClashWith = {}
	self.ClashRange = 15
	self.HitTargets = {}
	self.HitResults = {}
	self.ClashEvent = Instance.new("BindableEvent")

	local actionConfigs = ServerStorage:FindFirstChild("Configs")
	if actionConfigs then actionConfigs = actionConfigs:FindFirstChild("Actions") end

	local configModule = actionConfigs and actionConfigs:FindFirstChild(skillName)
	local data = configModule and require(configModule)

	if data then
		self.Tags = data.Tags or {}
		self.Stats = data.Stats or {}
		self.Cooldown = self.Stats.Cooldown or 0
	else
		self.Tags = {}
		self.Stats = {}
		self.Cooldown = 0
	end

	return self
end

function BaseSkill:Broadcast(action, extraData)
	SkillEvent:FireAllClients(self.EntityKey, action, self.Name, extraData)
end

-- [เพิ่ม] เล่น animation บน Server สำหรับบอท
-- animAsset คือ Animation object จาก ReplicatedStorage
-- Roblox จะ replicate animation ให้ทุก Client เห็นอัตโนมัติ
function BaseSkill:PlayAnimation(animAsset)
	if not animAsset then return nil end
	local hum      = self.Character and self.Character:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end

	local ok, track = pcall(function()
		return animator:LoadAnimation(animAsset)
	end)
	if not ok or not track then return nil end

	track:Play()
	return track
end

function BaseSkill:Run(phases, callbacks)
	local sms = _G.StateManagerService
	if sms then sms.SetActing(self.Character, true) end

	for _, phase in ipairs(phases) do
		if self.Cancelled then break end
		if sms then
			sms.SetPhase(self.Character, phase.state)
			sms.SetCanInterrupt(self.Character, phase.canInterrupt or false)
			sms.SetInvincible(self.Character, phase.iFrame or false)
		end

		if self.Player then
			SkillEvent:FireClient(self.Player, self.Player, "Moveable", nil, {
				Moveable = phase.moveable ~= false and true or false,
			})
		end

		if phase.state == "Startup" or phase.state == "Active" then
			ClashService.CheckClash(self.EntityKey, self, callbacks)
		end

		if self.IsClashing then
			self.ClashEvent.Event:Wait()
			if self.Cancelled then break end
		end

		if self.Cancelled then break end

		if phase.onEnter then pcall(phase.onEnter, self) end
		pcall(phase.execute, self)
		if phase.onExit then pcall(phase.onExit, self) end

		if self.IsClashing then
			self.ClashEvent.Event:Wait()
			if self.Cancelled then break end
		end
	end

	if self.Player then
		SkillEvent:FireClient(self.Player, self.Player, "Moveable", nil, {
			Moveable = true,
		})
	end
	if sms then sms.SetActing(self.Character, false) end
	self.ClashEvent:Destroy()
end

function BaseSkill:ApplyKnockback(targetCharacter, options) Knockback.Apply(targetCharacter, options) end
function BaseSkill:KnockbackDirectionFrom(originCF, victimHRP, liftRatio)
	if liftRatio then return Knockback.DirectionFromWithLift(originCF, victimHRP, liftRatio) end
	return Knockback.DirectionFrom(originCF, victimHRP)
end
function BaseSkill:KnockbackDirectionUp() return Knockback.DirectionUp() end
function BaseSkill:KnockbackDirectionCustom(vec) return Knockback.DirectionCustom(vec) end
function BaseSkill:ApplyRagdoll(targetCharacter, duration) Ragdoll.Apply(targetCharacter, duration) end
function BaseSkill:RemoveRagdoll(targetCharacter) Ragdoll.Remove(targetCharacter) end
function BaseSkill:IsRagdolled(targetCharacter) return Ragdoll.IsRagdolled(targetCharacter) end

function BaseSkill:Execute() end

function BaseSkill:Cancel()
	self.Cancelled = true
	if self.IsClashing and self.ClashEvent then
		self.ClashEvent:Fire()
	end
end

return BaseSkill