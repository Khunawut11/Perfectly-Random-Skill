local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GameEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("GameEvent")

local MatchService = {}

local INTERMISSION_TIME = 15
local MATCH_DURATION = 120
local ACTUAL_MIN_PLAYERS = 1
local TARGET_TOTAL_ENTITIES = 4

local aliveList = {}
local matchRunning = false
local loopRunning = false

local gsFolder = workspace:FindFirstChild("Gamestate") or Instance.new("Folder")
gsFolder.Name = "Gamestate"
gsFolder.Parent = workspace

local function getOrCreate(class, name, parent)
	local v = parent:FindFirstChild(name)
	if not v then v = Instance.new(class); v.Name = name; v.Parent = parent end
	return v
end

local stateValue = getOrCreate("StringValue", "State", gsFolder)
local timerValue = getOrCreate("NumberValue", "Timer", gsFolder)
local aliveCountValue = getOrCreate("NumberValue", "AliveCount", gsFolder)

local playerChangedEvent = Instance.new("BindableEvent")

local State = {
	IDLE = "Idle",
	INTERMISSION = "Intermission",
	LOAD_MAP = "LoadMap",
	IN_MATCH = "InMatch",
	END_MATCH = "EndMatch",
}
local currentState = State.IDLE

local startLoop 

local function setState(s)
	currentState = s
	stateValue.Value = s
end

local function updateAliveCount()
	local count = 0
	for _ in pairs(aliveList) do count += 1 end
	aliveCountValue.Value = count
	return count
end

local function cleanupMatch()
	if _G.MapLoaderService then _G.MapLoaderService.Unload() end
	if _G.BotService then _G.BotService.ClearAllBots() end

	for _, p in ipairs(Players:GetPlayers()) do
		p:SetAttribute("IsPlaying", false)
		p:LoadCharacter()
	end
end

local function endMatch(winnerName)
	if currentState == State.END_MATCH then return end
	setState(State.END_MATCH)
	matchRunning = false
	GameEvent:FireAllClients("MatchEnd", { Winner = winnerName or "Nobody" })

	task.delay(5, function() 
		cleanupMatch()
		task.spawn(startLoop) 
	end)
end

local function checkWinner()
	local count = updateAliveCount()
	if count <= 1 then
		local winnerName = "Nobody"
		if count == 1 then
			for entity, _ in pairs(aliveList) do
				winnerName = (typeof(entity) == "Instance" and entity:IsA("Player")) and entity.Name or entity.Name
			end
		end
		endMatch(winnerName)
	end
end

local function onDied(entityKey)
	if not matchRunning then return end
	if not aliveList[entityKey] then return end 
	aliveList[entityKey] = nil

	if typeof(entityKey) == "Instance" and entityKey:IsA("Player") then
		entityKey:SetAttribute("IsPlaying", false)
	end

	checkWinner()
end

local function connectDeath(player)
	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 3)
		if hum then hum.Died:Connect(function() onDied(player) end) end
	end)
end

local function spawnEntities(entityList, map)
	local points = _G.MapLoaderService.GetSpawnPoints(map)
	if not points or #points == 0 then return end

	for i = #points, 2, -1 do
		local j = math.random(i)
		points[i], points[j] = points[j], points[i]
	end

	for i, entity in ipairs(entityList) do
		local char = (typeof(entity) == "Instance" and entity:IsA("Player")) and entity.Character or entity
		if not char then continue end

		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChild("Humanoid")
		if not hrp or not hum then continue end

		hum.Health = hum.MaxHealth
		if _G.StateManagerService then
			_G.StateManagerService.SetActing(char, false)
			_G.StateManagerService.SetRagdolled(char, false)
		end
		hrp.CFrame = points[((i - 1) % #points) + 1].CFrame + Vector3.new(0, 4, 0)
	end
end

local function waitForPlayers()
	if #Players:GetPlayers() >= ACTUAL_MIN_PLAYERS then return end
	local conn
	local thread = coroutine.running()
	conn = playerChangedEvent.Event:Connect(function()
		if #Players:GetPlayers() >= ACTUAL_MIN_PLAYERS then
			conn:Disconnect()
			task.spawn(thread)
		end
	end)
	coroutine.yield()
end

local function runIntermission()
	setState(State.INTERMISSION)
	local timeLeft = INTERMISSION_TIME
	while timeLeft > 0 do
		if #Players:GetPlayers() < ACTUAL_MIN_PLAYERS then
			timerValue.Value = 0
			return false
		end
		timerValue.Value = timeLeft
		task.wait(1)
		timeLeft -= 1
	end
	timerValue.Value = 0
	return true
end

startLoop = function()
	if loopRunning then return end
	loopRunning = true

	setState(State.IDLE)
	matchRunning = false
	table.clear(aliveList)
	timerValue.Value = 0
	aliveCountValue.Value = 0

	repeat task.wait(0.1) until _G.MapLoaderService and _G.CharacterService and _G.SkinService and _G.BotService

	waitForPlayers()

	if not runIntermission() then
		loopRunning = false
		task.spawn(startLoop)
		return
	end

	setState(State.LOAD_MAP)
	local map = _G.MapLoaderService.LoadRandom()
	if not map then
		loopRunning = false
		task.spawn(startLoop)
		return
	end

	local currentPlayers = Players:GetPlayers()
	local matchEntities = {}

	for _, p in ipairs(currentPlayers) do
		if p.Character then
			table.insert(matchEntities, p)
			aliveList[p] = true
			p:SetAttribute("IsPlaying", true)
			_G.CharacterService.GenerateLoadout(p)
		end
	end

	-- แก้บั๊กคำนวณจำนวนบอท โดยอิงจากคนที่พร้อมเล่นจริงๆ (#matchEntities)
	local botsNeeded = math.max(0, TARGET_TOTAL_ENTITIES - #matchEntities)

	-- ใช้เฉพาะบอทที่มีการตั้งค่าไว้ใน BotConfig
	local botTypes = {"Grunt"}

	for i = 1, botsNeeded do
		local randomType = botTypes[math.random(1, #botTypes)]
		local botModel = _G.BotService.SpawnBot(randomType, CFrame.new(0, 500, 0))

		if botModel then
			table.insert(matchEntities, botModel)
			aliveList[botModel] = true

			local hum = botModel:FindFirstChild("Humanoid")
			if hum then
				hum.Died:Connect(function() onDied(botModel) end)
			end
		else
			warn("[MatchService] Failed to spawn bot type: " .. tostring(randomType))
		end
	end

	updateAliveCount()
	spawnEntities(matchEntities, map)

	setState(State.IN_MATCH)
	matchRunning = true
	loopRunning = false
	GameEvent:FireAllClients("MatchStart", {})

	task.delay(0.5, function()
		for entity, _ in pairs(aliveList) do
			local isPlayer = (typeof(entity) == "Instance" and entity:IsA("Player"))
			if _G.SkinService and _G.SkinService.OnMatchStart then
				_G.SkinService.OnMatchStart(isPlayer and entity or nil, isPlayer and entity.Character or entity)
			end
		end
	end)

	local matchTime = MATCH_DURATION
	while matchTime > 0 and matchRunning do
		timerValue.Value = matchTime
		task.wait(1)
		matchTime -= 1
	end

	if matchRunning then
		checkWinner()
		if matchRunning then endMatch("Time Up") end
	end
end

function MatchService.StartLoop()
	task.spawn(startLoop)
end

function MatchService.GetState() return currentState end
function MatchService.IsInMatch() return matchRunning end
function MatchService.GetAliveList() return aliveList end

function MatchService.Init()
	_G.MatchService = MatchService
	for _, p in ipairs(Players:GetPlayers()) do connectDeath(p) end

	Players.PlayerAdded:Connect(function(p)
		connectDeath(p)
		playerChangedEvent:Fire()
	end)

	Players.PlayerRemoving:Connect(function(p)
		if matchRunning then onDied(p) end
		aliveList[p] = nil
		p:SetAttribute("IsPlaying", nil)
		playerChangedEvent:Fire()
	end)

	task.spawn(startLoop)
end

return MatchService