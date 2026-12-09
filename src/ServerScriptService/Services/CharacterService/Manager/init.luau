local ServerStorage = game:GetService("ServerStorage")
local SkillConfig = require(ServerStorage.Configs.Misc.SkillConfig)
local ClashService = require(script.ClashService)
local Manager = {}
local activeCooldowns = {}
local activeSkills = {}
local skillsFolder = script.Actions.Skills

ClashService.SetActiveSkills(activeSkills)

local callbacks = {
	setCooldown = function(entityKey, skillName, duration)
		Manager.SetCooldown(entityKey, skillName, duration)
	end,
	useSkill = function(entityKey, skillName)
		return Manager.UseSkill(entityKey, skillName)
	end,
}

local function getSkillModule(skillName)
	local m = skillsFolder:FindFirstChild(skillName) or skillsFolder:FindFirstChild(skillName .. "Skill")
	if not m then return nil end
	local ok, result = pcall(require, m)
	if not ok then return nil end
	return result
end

function Manager.GetAllActionData()
	local actionConfigs = ServerStorage:FindFirstChild("Configs")
	if actionConfigs then actionConfigs = actionConfigs:FindFirstChild("Actions") end

	local allData = {}
	if actionConfigs then
		for _, m in ipairs(actionConfigs:GetChildren()) do
			if m:IsA("ModuleScript") then
				local ok, data = pcall(require, m)
				if ok then allData[m.Name] = data end
			end
		end
	end
	return allData
end

function Manager.GetSkinModifiers(entityKey)
	if typeof(entityKey) == "Instance" and entityKey:IsA("Player") then
		if _G.SkinService and _G.SkinService._manager then
			local activeSkin = _G.SkinService._manager.GetActive(entityKey)
			if activeSkin and type(activeSkin.GetSkillWeightModifiers) == "function" then
				return activeSkin:GetSkillWeightModifiers()
			end
		end
	end
	return {}
end

function Manager.PickSkillsByTags(entityKey, tags, count, excludeList)
	if type(tags) == "string" then tags = {tags} end
	excludeList = excludeList or {}

	local weightModifiers = Manager.GetSkinModifiers(entityKey)
	local ActionData = Manager.GetAllActionData()
	local pool = {} 
	local totalWeight = 0
	local isAny = (not tags or #tags == 0)

	if ActionData then
		for skillName, data in pairs(ActionData) do
			-- [สำคัญ] กรองผ่าน SkillConfig ถ้าไม่อนุญาตให้ข้ามทันที
			if SkillConfig[skillName] ~= true then continue end

			if not table.find(excludeList, skillName) then
				local hasMatch = isAny 

				if not isAny and data.Tags then
					for _, reqTag in ipairs(tags) do
						if table.find(data.Tags, reqTag) then
							hasMatch = true
							break
						end
					end
				end

				if hasMatch then
					local skillExists = skillsFolder:FindFirstChild(skillName) or skillsFolder:FindFirstChild(skillName .. "Skill")
					if skillExists then
						local baseWeight = 10
						local multiplier = 1

						if data.Tags then
							for _, t in ipairs(data.Tags) do
								if weightModifiers[t] then
									multiplier = math.max(multiplier, weightModifiers[t])
								end
							end
						end

						local finalWeight = baseWeight * multiplier
						totalWeight += finalWeight
						table.insert(pool, { Name = skillName, Weight = finalWeight })
					end
				end
			end
		end
	end

	local results = {}
	for i = 1, math.min(count, #pool) do
		local randomValue = math.random() * totalWeight
		local currentSum = 0

		for idx, item in ipairs(pool) do
			currentSum += item.Weight
			if randomValue <= currentSum then
				table.insert(results, item.Name)
				totalWeight -= item.Weight
				table.remove(pool, idx)
				break
			end
		end
	end

	return results
end

function Manager.GenerateLoadout(entityKey, forcedCount)
	local guaranteedTags = nil
	if _G.SkinService and _G.SkinService._manager then
		local activeSkin = _G.SkinService._manager.GetActive(entityKey)
		if activeSkin and type(activeSkin.GetGuaranteedTags) == "function" then
			guaranteedTags = activeSkin:GetGuaranteedTags()
		end
	end

	guaranteedTags = guaranteedTags or { {}, {}, {}, {} }

	local finalSkillList = {}
	-- ถ้าระบุ forcedCount (เช่นบอท) ให้ใช้ค่านั้น ถ้าไม่ให้ยึดตามจำนวน Tag ของสกิน
	local targetCount = forcedCount or #guaranteedTags

	for i = 1, targetCount do
		local tags = guaranteedTags[i] or {}
		local picks = Manager.PickSkillsByTags(entityKey, tags, 1, finalSkillList)
		if picks and picks[1] then
			table.insert(finalSkillList, picks[1])
		else
			local fallback = Manager.PickSkillsByTags(entityKey, {}, 1, finalSkillList)
			if fallback and fallback[1] then
				table.insert(finalSkillList, fallback[1])
			end
		end
	end
	return finalSkillList
end

function Manager.CanUse(entityKey, skillName)
	if not activeCooldowns[entityKey] then return true end
	return not activeCooldowns[entityKey][skillName]
end

function Manager.SetCooldown(entityKey, skillName, duration)
	if not activeCooldowns[entityKey] then activeCooldowns[entityKey] = {} end
	activeCooldowns[entityKey][skillName] = true
	task.delay(duration, function()
		if activeCooldowns[entityKey] then activeCooldowns[entityKey][skillName] = nil end
	end)
end

function Manager.UseSkill(entityKey, skillName)
	local character = (typeof(entityKey) == "Instance" and entityKey:IsA("Player")) and entityKey.Character or entityKey

	if not character then return false end
	if character:GetAttribute("IsActing") or character:GetAttribute("IsClashing") or character:GetAttribute("IsRagdolled") then return false end
	if not Manager.CanUse(entityKey, skillName) then return false end

	local SkillClass = getSkillModule(skillName)
	if not SkillClass then return false end

	local player = (typeof(entityKey) == "Instance" and entityKey:IsA("Player")) and entityKey or nil
	local instance = SkillClass.new(player, character, skillName)

	if not activeSkills[entityKey] then activeSkills[entityKey] = {} end
	activeSkills[entityKey][skillName] = instance

	task.spawn(function()
		local ok, err = pcall(function() instance:Execute(callbacks) end)
		if not ok then
			warn("[Manager] Skill Execution Error (" .. skillName .. "):", err)
		end

		if activeSkills[entityKey] then activeSkills[entityKey][skillName] = nil end
		if not instance.Cancelled then
			local cooldown = instance.Cooldown or 0
			if cooldown > 0 then Manager.SetCooldown(entityKey, skillName, cooldown) end
		end
	end)
	return true
end

function Manager.Cleanup(entityKey)
	activeCooldowns[entityKey] = nil
	ClashService.ClearPlayer(entityKey)
	if activeSkills[entityKey] then
		for _, inst in pairs(activeSkills[entityKey]) do inst:Cancel() end
		activeSkills[entityKey] = nil
	end
end

return Manager