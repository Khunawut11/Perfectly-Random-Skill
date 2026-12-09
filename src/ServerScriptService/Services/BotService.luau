local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local BotConfig = require(ServerStorage.Configs.Misc.BotConfig)
local SkinConfig = require(ServerStorage.Configs.Misc.SkinConfig)
local SkillConfig = require(ServerStorage.Configs.Misc.SkillConfig)
local _characterManager

local BotService = {}
local _activeBots = {}

local AI_THINK_RATE       = 0.1
local GROUND_CHECK_DIST   = 6
local FALL_SAFE_DIST      = 4
local EDGE_CHECK_RADIUS   = 3.5
local DODGE_COOLDOWN      = 2.5
local COMBO_WINDOW        = 1.2
local RETREAT_HP_RATIO    = 0.30
local FLANK_ANGLE_DEG     = 70

local BotState = {
	IDLE    = "Idle",
	CHASE   = "Chase",
	ATTACK  = "Attack",
	RETREAT = "Retreat",
	STRAFE  = "Strafe",
	DODGE   = "Dodge",
	SEARCH  = "Search",
}

local function _isGroundSafe(pos, filterList)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = filterList or {}

	local result = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -GROUND_CHECK_DIST, 0), rayParams)
	if not result then return false end

	local slopeAngle = math.deg(math.acos(result.Normal:Dot(Vector3.new(0, 1, 0))))
	return slopeAngle < 45
end

local function _isMovePositionSafe(fromPos, toPos, filterList)
	if not _isGroundSafe(toPos, filterList) then return false end

	local midPos = (fromPos + toPos) / 2
	if not _isGroundSafe(midPos, filterList) then return false end

	local dir = (toPos - fromPos)
	if dir.Magnitude < 0.1 then return true end
	dir = dir.Unit
	local right = Vector3.new(-dir.Z, 0, dir.X)

	if not _isGroundSafe(toPos + right * EDGE_CHECK_RADIUS, filterList) then return false end
	if not _isGroundSafe(toPos - right * EDGE_CHECK_RADIUS, filterList) then return false end

	return true
end

local function _safeMoveBot(hum, hrp, targetPos, filterList)
	if _isMovePositionSafe(hrp.Position, targetPos, filterList) then
		hum:MoveTo(targetPos)
	else
		local saferPos = hrp.Position + (targetPos - hrp.Position) * 0.5
		if _isMovePositionSafe(hrp.Position, saferPos, filterList) then
			hum:MoveTo(saferPos)
		else
			hum:MoveTo(hrp.Position)
		end
	end
end

local function _getNearestTarget(botHrp)
	local nearestTarget = nil
	local shortestDistance = math.huge

	if not _G.MatchService then return nil, math.huge end
	local aliveEntities = _G.MatchService.GetAliveList()

	for entity, _ in pairs(aliveEntities) do
		local char = (typeof(entity) == "Instance" and entity:IsA("Player")) and entity.Character or entity
		if char and char ~= botHrp.Parent then
			local hrp = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 then
				local dist = (hrp.Position - botHrp.Position).Magnitude
				if dist < shortestDistance then
					shortestDistance = dist
					nearestTarget = hrp
				end
			end
		end
	end
	return nearestTarget, shortestDistance
end

local function _scoreSkill(bot, skillName)
	local score = 0
	local cd = _characterManager.GetCooldown and _characterManager.GetCooldown(bot, skillName) or 0
	if cd == 0 then score = score + 10 end
	score = score + math.random(0, 8)
	return score
end

local function _pickBestSkill(bot, availableSkills)
	if #availableSkills == 0 then return nil end
	if #availableSkills == 1 then return availableSkills[1] end

	local best = availableSkills[1]
	local bestScore = -math.huge

	for _, skillName in ipairs(availableSkills) do
		local s = _scoreSkill(bot, skillName)
		if s > bestScore then
			bestScore = s
			best = skillName
		end
	end
	return best
end

local function _decideState(data, distance, hpRatio, hasSkills)
	if data.dodgePending and tick() - data.lastHitTime < 0.4 then
		return BotState.DODGE
	end

	if hpRatio < RETREAT_HP_RATIO then
		return BotState.RETREAT
	end

	if not data.currentTarget and data.lastKnownTargetPos then
		return BotState.SEARCH
	end

	if not data.currentTarget then
		return BotState.IDLE
	end

	if not hasSkills then
		return BotState.RETREAT
	end

	local attackRange = data.config.AttackRange

	if distance > attackRange + 5 then
		return BotState.CHASE
	elseif distance <= attackRange then
		if math.random() > 0.35 then
			return BotState.ATTACK
		else
			return BotState.STRAFE
		end
	else
		return BotState.STRAFE
	end
end

local function _getFlankPosition(hrp, targetHrp, attackRange)
	local flatDir = Vector3.new(
		targetHrp.Position.X - hrp.Position.X,
		0,
		targetHrp.Position.Z - hrp.Position.Z
	)
	if flatDir.Magnitude < 0.1 then
		flatDir = Vector3.new(1, 0, 0)
	else
		flatDir = flatDir.Unit
	end

	local angleRad = math.rad(FLANK_ANGLE_DEG * (math.random() > 0.5 and 1 or -1))
	local cos, sin = math.cos(angleRad), math.sin(angleRad)
	local flankDir = Vector3.new(
		flatDir.X * cos - flatDir.Z * sin,
		0,
		flatDir.X * sin + flatDir.Z * cos
	)

	return targetHrp.Position - flankDir * (attackRange * 0.85)
end

local function _runAISystem()
	if not _G.MatchService or not _G.MatchService.IsInMatch() then return end
	local currentTime = tick()

	for bot, data in pairs(_activeBots) do
		local hum = bot:FindFirstChildOfClass("Humanoid")
		local hrp = bot:FindFirstChild("HumanoidRootPart")

		if not bot.Parent or not hum or hum.Health <= 0 then
			_activeBots[bot] = nil
			continue
		end

		if bot:GetAttribute("IsActing") or bot:GetAttribute("IsClashing") or bot:GetAttribute("IsRagdolled") then
			continue
		end

		if currentTime - data.lastThinkTime < AI_THINK_RATE then continue end
		data.lastThinkTime = currentTime

		local rayFilter = {bot}
		local hpRatio = hum.Health / hum.MaxHealth
		local targetHrp, distance = _getNearestTarget(hrp)
		data.currentTarget = targetHrp

		if targetHrp then
			data.lastKnownTargetPos = targetHrp.Position
			data.lastSeenTime = currentTime
		elseif data.lastSeenTime and currentTime - data.lastSeenTime > 8 then
			data.lastKnownTargetPos = nil
		end

		local availableSkills = {}
		for _, skillName in ipairs(data.loadout) do
			if _characterManager.CanUse(bot, skillName) then
				table.insert(availableSkills, skillName)
			end
		end

		local state = _decideState(data, distance, hpRatio, #availableSkills > 0)
		data.currentState = state

		if targetHrp and data.alignOri then
			hum.AutoRotate = false
			local lookAtPos = Vector3.new(targetHrp.Position.X, hrp.Position.Y, targetHrp.Position.Z)
			if (lookAtPos - hrp.Position).Magnitude > 0.1 then
				data.alignOri.CFrame = CFrame.lookAt(hrp.Position, lookAtPos)
			end
		else
			hum.AutoRotate = true
		end

		local flatDir = Vector3.new(0, 0, 1)
		local rightVector = Vector3.new(1, 0, 0)
		if targetHrp then
			local flat = Vector3.new(
				targetHrp.Position.X - hrp.Position.X,
				0,
				targetHrp.Position.Z - hrp.Position.Z
			)
			if flat.Magnitude > 0.1 then
				flatDir = flat.Unit
				rightVector = Vector3.new(-flatDir.Z, 0, flatDir.X)
			end
		end

		if currentTime - data.lastStrafeTime > math.random(12, 28) / 10 then
			data.strafeDir = (math.random() > 0.5) and 1 or -1
			data.lastStrafeTime = currentTime
			data.useFlank = math.random() > 0.6
		end

		if state == BotState.IDLE then
			hum:MoveTo(hrp.Position)

		elseif state == BotState.SEARCH then
			if data.lastKnownTargetPos then
				_safeMoveBot(hum, hrp, data.lastKnownTargetPos, rayFilter)
				if (hrp.Position - data.lastKnownTargetPos).Magnitude < 4 then
					data.lastKnownTargetPos = nil
				end
			end

		elseif state == BotState.CHASE then
			local dest
			if data.useFlank then
				dest = _getFlankPosition(hrp, targetHrp, data.config.AttackRange)
			else
				dest = targetHrp.Position - (flatDir * (data.config.AttackRange * 0.75))
			end
			local strafeOffset = rightVector * (data.strafeDir * 6)
			_safeMoveBot(hum, hrp, dest + strafeOffset, rayFilter)

		elseif state == BotState.ATTACK then
			hum:MoveTo(hrp.Position)
			local bestSkill = _pickBestSkill(bot, availableSkills)
			if bestSkill then
				local lastSkillTime = data.lastSkillTime or 0
				local delay = (currentTime - lastSkillTime < COMBO_WINDOW) and 0 or math.random(0, 3) / 10
				if delay == 0 then
					_characterManager.UseSkill(bot, bestSkill)
					data.lastSkillTime = currentTime
				else
					task.delay(delay, function()
						if bot.Parent and _characterManager.CanUse(bot, bestSkill) then
							_characterManager.UseSkill(bot, bestSkill)
							data.lastSkillTime = tick()
						end
					end)
				end
			end

		elseif state == BotState.STRAFE then
			local strafePos = hrp.Position + rightVector * (data.strafeDir * 7)
			local toTarget = (targetHrp.Position - strafePos)
			if toTarget.Magnitude < data.config.AttackRange * 0.6 then
				strafePos = strafePos - flatDir * 3
			end
			_safeMoveBot(hum, hrp, strafePos, rayFilter)

			if #availableSkills > 0 and math.random() > 0.55 then
				local bestSkill = _pickBestSkill(bot, availableSkills)
				if bestSkill then
					_characterManager.UseSkill(bot, bestSkill)
					data.lastSkillTime = currentTime
				end
			end

		elseif state == BotState.RETREAT then
			local safeDistance = data.config.AttackRange + 20
			local retreatDir = -flatDir
			local retreatTarget = hrp.Position + retreatDir * safeDistance
			local strafeOffset = rightVector * (data.strafeDir * 14)
			_safeMoveBot(hum, hrp, retreatTarget + strafeOffset, rayFilter)

			for _, skillName in ipairs(availableSkills) do
				local sl = string.lower(skillName)
				if string.find(sl, "heal") or string.find(sl, "shield") or string.find(sl, "guard") then
					_characterManager.UseSkill(bot, skillName)
					break
				end
			end

		elseif state == BotState.DODGE then
			data.dodgePending = false
			local dodgeDir = rightVector * ((math.random() > 0.5) and 1 or -1)
			local dodgeDest = hrp.Position + dodgeDir * 8
			_safeMoveBot(hum, hrp, dodgeDest, rayFilter)
		end
	end
end

local function _setupHitDetection(bot, data)
	local hum = bot:FindFirstChildOfClass("Humanoid")
	if not hum then return end

	hum.HealthChanged:Connect(function(newHealth)
		local prev = data.lastHealth or hum.MaxHealth
		if newHealth < prev then
			data.lastHitTime = tick()
			data.dodgePending = true
		end
		data.lastHealth = newHealth
	end)
	data.lastHealth = hum.Health
end

local function _buildSkillsFolder(bot, loadout)
	local existing = bot:FindFirstChild("Skills")
	if existing then existing:Destroy() end

	local skillsFolder = Instance.new("Folder")
	skillsFolder.Name = "Skills"
	skillsFolder.Parent = bot

	local actionConfigs = ServerStorage:FindFirstChild("Configs")
	if actionConfigs then actionConfigs = actionConfigs:FindFirstChild("Actions") end

	for i, skillName in ipairs(loadout) do
		local entry = Instance.new("Configuration")
		entry.Name = skillName
		entry.Parent = skillsFolder

		local slotVal = Instance.new("NumberValue")
		slotVal.Name = "Slot"
		slotVal.Value = i
		slotVal.Parent = entry

		local nameVal = Instance.new("StringValue")
		nameVal.Name = "SkillName"
		nameVal.Value = skillName
		nameVal.Parent = entry

		local enabledVal = Instance.new("BoolValue")
		enabledVal.Name = "Enabled"
		enabledVal.Value = SkillConfig[skillName] == true
		enabledVal.Parent = entry

		if actionConfigs then
			local configModule = actionConfigs:FindFirstChild(skillName)
			if configModule and configModule:IsA("ModuleScript") then
				local ok, data = pcall(require, configModule)
				if ok and data then
					if data.Tags then
						local tagsVal = Instance.new("StringValue")
						tagsVal.Name = "Tags"
						tagsVal.Value = table.concat(data.Tags, ",")
						tagsVal.Parent = entry
					end

					if data.Stats then
						local statsFolder = Instance.new("Folder")
						statsFolder.Name = "Stats"
						statsFolder.Parent = entry

						for statName, statValue in pairs(data.Stats) do
							local t = type(statValue)
							local v
							if t == "number" then
								v = Instance.new("NumberValue")
							elseif t == "boolean" then
								v = Instance.new("BoolValue")
							else
								v = Instance.new("StringValue")
							end
							v.Name = statName
							v.Value = statValue
							v.Parent = statsFolder
						end
					end
				end
			end
		end
	end

	return skillsFolder
end

function BotService.Init()
	_characterManager = require(script.Parent.CharacterService.Manager)
	RunService.Heartbeat:Connect(_runAISystem)
	_G.BotService = BotService
end

function BotService.SpawnBot(botType, spawnCFrame)
	local config = BotConfig[botType]
	if not config then return nil end

	local dummyTemplate = ServerStorage:FindFirstChild("Dummy")
	if not dummyTemplate then return nil end

	local bot = dummyTemplate:Clone()
	bot.Name = botType .. "Bot_" .. tostring(math.random(100, 999))
	bot:PivotTo(spawnCFrame)
	bot.Parent = workspace

	local hrp = bot:FindFirstChild("HumanoidRootPart")
	local alignOri = nil

	if hrp then
		hrp:SetNetworkOwner(nil)

		local att = Instance.new("Attachment", hrp)
		alignOri = Instance.new("AlignOrientation", hrp)
		alignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment
		alignOri.Attachment0 = att
		alignOri.MaxTorque = 1000000
		alignOri.Responsiveness = 120
	end

	local allowedSkins = {}
	if config.AllowedSkins and #config.AllowedSkins > 0 then
		for _, skinName in ipairs(config.AllowedSkins) do
			if SkinConfig[skinName] == true then
				table.insert(allowedSkins, skinName)
			end
		end
	end

	if #allowedSkins == 0 then
		for skinName, enabled in pairs(SkinConfig) do
			if enabled == true then table.insert(allowedSkins, skinName) end
		end
	end

	local hum = bot:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.MaxHealth = config.MaxHealth
		hum.Health = config.MaxHealth
		hum.WalkSpeed = config.WalkSpeed
	end

	if #allowedSkins > 0 and _G.SkinService then
		local skinName = allowedSkins[math.random(1, #allowedSkins)]
		_G.SkinService.EquipSkin(bot, bot, skinName)
	end

	-- เรียก GenerateLoadout จาก Manager พร้อมบังคับจำนวนสกิลให้บอท
	local targetSkillCount = config.SkillCount or 2
	local botLoadout = _characterManager.GenerateLoadout(bot, targetSkillCount)

	_buildSkillsFolder(bot, botLoadout)

	local botData = {
		config          = config,
		loadout         = botLoadout,
		alignOri        = alignOri,
		currentState    = BotState.IDLE,
		currentTarget   = nil,
		lastKnownTargetPos = nil,
		lastSeenTime    = 0,
		lastThinkTime   = 0,
		lastStrafeTime  = 0,
		lastSkillTime   = 0,
		lastHitTime     = 0,
		lastHealth      = config.MaxHealth,
		strafeDir       = 1,
		useFlank        = false,
		dodgePending    = false,
	}

	_activeBots[bot] = botData
	_setupHitDetection(bot, botData)

	return bot
end

function BotService.ClearAllBots()
	for bot, _ in pairs(_activeBots) do
		if bot and bot.Parent then
			bot:Destroy()
		end
	end
	table.clear(_activeBots)
end

return BotService