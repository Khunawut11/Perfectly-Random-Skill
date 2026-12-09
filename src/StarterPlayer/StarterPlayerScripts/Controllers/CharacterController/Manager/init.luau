local Players = game:GetService("Players")

local Manager         = {}
local skillsFolder    = script.Actions.Skills
local activeInstances = {}
local DEBUG           = false

local function log(...) if DEBUG then print(...) end end

local function getSkillModule(skillName)
	local m = skillsFolder:FindFirstChild(skillName)
	if not m then
		warn("[Client Manager] Skill not found:", skillName)
		return nil
	end
	local ok, result = pcall(require, m)
	if not ok then
		warn("[Client Manager] Failed to require:", skillName, result)
		return nil
	end
	return result
end

-- [แก้] helper: สร้าง display key สำหรับ log และ instanceKey ที่ใช้กับ activeInstances
-- entityKey อาจเป็น Player หรือ Model (บอท)
local function entityName(entityKey)
	if typeof(entityKey) == "Instance" then
		return entityKey.Name
	end
	return tostring(entityKey)
end

function Manager.Initialize(player, character)
	activeInstances[player] = {}
end

function Manager.PlaySkill(entityKey, casterCharacter, skillName, extraData)
	-- [แก้] ใช้ entityKey เป็น key ใน activeInstances
	if not activeInstances[entityKey] then
		activeInstances[entityKey] = {}
	end

	local phase = extraData.Phase

	if phase == "ClashStart" or phase == "ClashEnd" then
		log(string.format("[Client Manager] Broadcasting %s — %s", phase, skillName))
		local toRemove = {}
		for key, skills in pairs(activeInstances) do
			local inst = skills[skillName]
			if inst then
				inst:OnEvent(extraData)
				if inst.Finished then
					table.insert(toRemove, { key = key, skillName = skillName })
				end
			end
		end
		for _, entry in ipairs(toRemove) do
			activeInstances[entry.key][entry.skillName] = nil
			log(string.format("[Client Manager] Removed — %s / %s", entityName(entry.key), entry.skillName))
		end
		return
	end

	if phase == "Startup" then
		local existing = activeInstances[entityKey][skillName]
		if existing then
			if existing.Cleanup then existing:Cleanup() end
		end

		local SkillClass = getSkillModule(skillName)
		if not SkillClass then return end

		-- [แก้] ตรวจว่า entityKey เป็น Player หรือบอท
		-- ถ้าเป็นบอท → player = nil, character = casterCharacter (Model บอท)
		-- ถ้าเป็นผู้เล่น → player = entityKey, character = casterCharacter
		local isPlayer = typeof(entityKey) == "Instance" and entityKey:IsA("Player")
		local instancePlayer    = isPlayer and entityKey or nil
		local instanceCharacter = casterCharacter

		activeInstances[entityKey][skillName] = SkillClass.new(instancePlayer, instanceCharacter)
		log(string.format("[Client Manager] Created — %s / %s", entityName(entityKey), skillName))
	end

	if not activeInstances[entityKey][skillName] then
		warn(string.format("[Client Manager] No instance — %s / %s / %s",
			entityName(entityKey), skillName, tostring(phase)))
		return
	end

	local instance = activeInstances[entityKey][skillName]
	instance:OnEvent(extraData)

	if instance.Finished then
		activeInstances[entityKey][skillName] = nil
		log(string.format("[Client Manager] Removed — %s / %s", entityName(entityKey), skillName))
	end
end

return Manager