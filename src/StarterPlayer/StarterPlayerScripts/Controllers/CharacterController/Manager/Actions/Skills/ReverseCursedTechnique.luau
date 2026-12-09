local BaseSkill         = require(script.Parent.Parent.Parent.BaseSkill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local SKILL_NAME = "ReverseCursedTechnique"

local R6_PARTS = {
	"Head",
	"Torso",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
}

local RCTSkill   = setmetatable({}, {__index = BaseSkill})
RCTSkill.__index = RCTSkill

function RCTSkill.new(player, character)
	local self          = BaseSkill.new(player, character)
	setmetatable(self, RCTSkill)
	self.SpawnedParts   = {}
	self.AnimTrack      = nil
	return self
end

function RCTSkill:Cleanup()
	for _, obj in ipairs(self.SpawnedParts) do
		if obj and obj.Parent then obj:Destroy() end
	end
	self.SpawnedParts = {}
	if self.AnimTrack then
		self.AnimTrack:Stop()
		self.AnimTrack = nil
	end
end

function RCTSkill:OnEvent(extraData)
	if not extraData then return end
	local phase = extraData.Phase

	if phase == "Startup" then
		self:Cleanup()

		local character = self.Character
		if not character then return end

		-- [แก้] เช็คว่า caster เป็น LocalPlayer ไหม
		-- VFX ของ RCT spawn บน body parts ของ caster → ทุกคนเห็น แต่ animation เฉพาะ LocalPlayer
		local isLocalPlayer = (character == Players.LocalPlayer.Character)

		local templateFolder = ReplicatedStorage.Assets.Skill:FindFirstChild("Reverse Cursed Technique")
		if not templateFolder then
			warn("[RCTSkill Client] Reverse Cursed Technique folder not found")
			return
		end

		local templateContainer = templateFolder:FindFirstChild("Reverse Cursed Technique")
		if not templateContainer then
			warn("[RCTSkill Client] Reverse Cursed Technique model not found")
			return
		end

		-- เก็บ particles ทั้งหมดจาก template
		local particles = {}
		for _, v in ipairs(templateContainer:GetChildren()) do
			if v:IsA("ParticleEmitter") then
				table.insert(particles, v)
			end
		end

		-- clone particle แต่ละอันไปใส่ทุก part ของ R6 ของ caster (ทุกคนเห็น)
		for _, partName in ipairs(R6_PARTS) do
			local bodyPart = character:FindFirstChild(partName)
			if not bodyPart then
				warn("[RCTSkill Client] Body part not found: " .. partName)
				continue
			end
			for _, particle in ipairs(particles) do
				local cloned = particle:Clone()
				cloned.Parent = bodyPart
				table.insert(self.SpawnedParts, cloned)
			end
		end

	elseif phase == "HealStart" then
		-- VFX ทำงานต่อไปเรื่อยๆ ระหว่าง heal ไม่ต้องทำอะไร

	elseif phase == "Recovery" then
		-- heal จบแล้ว clean VFX
		self:Cleanup()
		-- [แก้] StartCooldown skip อัตโนมัติถ้า self.Player == nil (บอท)
		self:StartCooldown(SKILL_NAME, extraData.Cooldown or 0)
		self.Finished = true
	end
end

return RCTSkill