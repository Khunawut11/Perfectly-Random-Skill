local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SkillEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkillEvent")

local DEBUG = false
local function log(...) if DEBUG then print(...) end end

local CLASH_DURATION = 1.5

local ClashService = {}
local activeClashes  = {}
local activeSkillsRef = nil

-- [แก้] helper: resolve character จาก entityKey (รองรับทั้ง Player และ bot model)
local function resolveCharacter(entityKey)
	if typeof(entityKey) == "Instance" and entityKey:IsA("Player") then
		return entityKey.Character
	end
	return entityKey
end

function ClashService.SetActiveSkills(ref)
	activeSkillsRef = ref
end

function ClashService.CheckClash(entityKey, instance, callbacks)
	if not activeSkillsRef then
		warn("[ClashService] CheckClash — activeSkillsRef not set")
		return
	end

	-- [แก้] ใช้ resolveCharacter แทนการเรียก .Character ตรงๆ
	local character = resolveCharacter(entityKey)
	if not character then return end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	log(string.format("[ClashService] CheckClash — %s scanning (phase: %s)",
		tostring(entityKey), tostring(character:GetAttribute("CurrentPhase"))))

	for otherKey, skills in pairs(activeSkillsRef) do
		if otherKey == entityKey then continue end

		-- [แก้] resolve character ของฝั่งตรงข้ามด้วย
		local otherChar = resolveCharacter(otherKey)
		if not otherChar then continue end

		local otherPhase = otherChar:GetAttribute("CurrentPhase")
		if otherPhase ~= "Startup" and otherPhase ~= "Active" then continue end
		if otherChar:GetAttribute("IsClashing") then continue end

		local otherHRP = otherChar:FindFirstChild("HumanoidRootPart")
		if not otherHRP then continue end

		local dist = (hrp.Position - otherHRP.Position).Magnitude
		if dist > instance.ClashRange then continue end

		for otherSkillName, otherInst in pairs(skills) do
			local canClash = type(instance.ClashWith) == "table"
				and instance.ClashWith[otherSkillName] ~= nil

			if not canClash then continue end

			log(string.format("[ClashService] CLASH TRIGGERED — %s vs %s",
				tostring(entityKey), tostring(otherKey)))
			ClashService.TryClash(instance, entityKey, otherInst, otherKey, callbacks)
			return
		end
	end
end

function ClashService.TryClash(instanceA, entityA, instanceB, entityB, callbacks)
	log(string.format("[ClashService] TryClash — %s vs %s", tostring(entityA), tostring(entityB)))

	if activeClashes[entityA] or activeClashes[entityB] then
		warn(string.format("[ClashService] Blocked — %s or %s already in clash",
			tostring(entityA), tostring(entityB)))
		return
	end

	activeClashes[entityA] = true
	activeClashes[entityB] = true

	local sms = _G.StateManagerService

	-- [แก้] resolve character สำหรับทั้งสองฝั่ง
	local charA = resolveCharacter(entityA)
	local charB = resolveCharacter(entityB)

	instanceA.IsClashing = true
	instanceB.IsClashing = true
	sms.SetClashing(charA, true)
	sms.SetClashing(charB, true)
	log(string.format("[ClashService] Frozen — %s and %s", tostring(entityA), tostring(entityB)))

	local clashConfig = instanceA.ClashWith[instanceB.Name]

	if clashConfig and clashConfig.onClashStart then
		pcall(clashConfig.onClashStart, instanceA, entityA, entityB)
	end

	local duration = clashConfig and clashConfig.duration or CLASH_DURATION
	log(string.format("[ClashService] Waiting %.2fs", duration))
	task.wait(duration)

	-- [แก้] ตรวจสอบว่า entity ยังอยู่ใน workspace (รองรับทั้ง Player และ bot)
	local entityAValid = (typeof(entityA) == "Instance" and entityA:IsA("Player"))
		and entityA.Parent ~= nil
		or (typeof(entityA) == "Instance" and entityA.Parent ~= nil)
	local entityBValid = (typeof(entityB) == "Instance" and entityB:IsA("Player"))
		and entityB.Parent ~= nil
		or (typeof(entityB) == "Instance" and entityB.Parent ~= nil)

	if not entityAValid or not entityBValid then
		activeClashes[entityA] = nil
		activeClashes[entityB] = nil
		return
	end

	local roll         = math.random(0, 1)
	local winnerEntity = roll == 0 and entityA or entityB
	local loserEntity  = winnerEntity == entityA and entityB or entityA
	local winnerInst   = winnerEntity == entityA and instanceA or instanceB
	local loserInst    = winnerEntity == entityA and instanceB or instanceA
	local winnerChar   = resolveCharacter(winnerEntity)
	local loserChar    = resolveCharacter(loserEntity)

	log(string.format("[ClashService] Winner: %s | Loser: %s",
		tostring(winnerEntity), tostring(loserEntity)))

	if clashConfig and clashConfig.onClashEnd then
		pcall(clashConfig.onClashEnd, instanceA, winnerEntity, loserEntity)
	end

	-- Loser → Cancel
	loserInst.IsClashing = false
	loserInst:Cancel()
	sms.SetClashing(loserChar, false)
	sms.SetActing(loserChar, false)
	local loserCooldown = (loserInst.Cooldown or 0) * 0.75
	if loserCooldown > 0 then
		callbacks.setCooldown(loserEntity, loserInst.Name, loserCooldown)
	end

	-- Winner → Cancel แล้ว restart
	winnerInst.IsClashing = false
	winnerInst:Cancel()
	sms.SetClashing(winnerChar, false)
	sms.SetActing(winnerChar, false)
	local winnerCooldown = winnerInst.Cooldown or 0
	if winnerCooldown > 0 then
		callbacks.setCooldown(winnerEntity, winnerInst.Name, winnerCooldown)
	end

	task.wait(0.1)
	callbacks.useSkill(winnerEntity, winnerInst.Name)
	log(string.format("[ClashService] Clash resolved — %s vs %s",
		tostring(entityA), tostring(entityB)))

	activeClashes[entityA] = nil
	activeClashes[entityB] = nil
end

function ClashService.ClearPlayer(entityKey)
	activeClashes[entityKey] = nil
end

return ClashService