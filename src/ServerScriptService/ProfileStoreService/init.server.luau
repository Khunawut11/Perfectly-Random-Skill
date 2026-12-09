local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local PlayersService = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ProfileStore = require(script.ProfileStore)
local PROFILE_TEMPLATE = require(script.ProfileTemplate)
local PlayerStore = ProfileStore.New("PlayerStore", PROFILE_TEMPLATE)
local Profiles: {[Player]: profile} = {}
type profile = typeof(PlayerStore:StartSessionAsync())

_G.ProfileStore = {}

local _extensions = {}

local function loadExtensions()
	local extensionFolder = script:FindFirstChild("Extensions")
	if not extensionFolder then return end
	for _, module in ipairs(extensionFolder:GetChildren()) do
		if not module:IsA("ModuleScript") then continue end
		if not module:GetAttribute("Enabled") then continue end
		local ok, ext = pcall(require, module)
		if ok and type(ext) == "table" then
			table.insert(_extensions, ext)
		else
			warn("[ProfileService] Failed to load extension:", module.Name)
		end
	end
end

local function fireExtensions(event: string, ...)
	for _, ext in ipairs(_extensions) do
		if ext[event] then
			local ok, err = pcall(ext[event], ...)
			if not ok then
				warn("[ProfileService] Extension error on", event, "-", err)
			end
		end
	end
end

local function createProfile(player: Player)
	assert(typeof(player) == "Instance", "The type of the player must be a instance.")
	local profile = PlayerStore:StartSessionAsync(`{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= PlayersService
		end,
	})
	if profile ~= nil then
		profile:AddUserId(player.UserId)
		profile:Reconcile()
	else
		player:Kick("Profile load fail - Please rejoin.")
	end
	return profile
end

local function onPlayerAdded(player: Player)
	local profile = createProfile(player)
	if not profile then return false end

	profile.OnSessionEnd:Connect(function()
		Profiles[player] = nil
		player:Kick(`Profile session end - Please rejoin.`)
	end)

	if player.Parent == PlayersService then
		Profiles[player] = profile
		fireExtensions("onProfileLoaded", player, profile)
	else
		profile:EndSession()
	end
end

local function onPlayerRemoving(player: Player)
	local profile: ProfileStore.Profile<{}>? = Profiles[player]
	if profile ~= nil then
		fireExtensions("onProfileRemoving", player, profile)
		profile:EndSession()
		Profiles[player] = nil
	end
end

function _G.ProfileStore.getOfflineProfile(userId: number)
	assert(type(userId) == "number", "UserId must be a number.")
	if PlayersService:GetPlayerByUserId(userId) then
		warn("Cannot create offline profile because player is online.")
		return false
	end
	local profile = PlayerStore:StartSessionAsync(tostring(userId))
	if not profile then
		warn(`Cannot get offlineProfile for UserId: {userId}`)
		return false
	end
	return profile
end

function _G.ProfileStore.getProfile(player: Player)
	assert(typeof(player) == "Instance", "The type of the player must be a instance.")
	if not Profiles[player] then
		local startTime = os.clock()
		local ATTEMPT_DURATION: number = 20
		repeat
			task.wait(0.1)
		until Profiles[player] or (os.clock() - startTime) >= ATTEMPT_DURATION
		if not Profiles[player] then
			warn(`The {player.Name}'s profile doesn't exist.`)
			return false
		end
	end
	return Profiles[player]
end

loadExtensions()

for index, player: Player in ipairs(PlayersService:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

PlayersService.PlayerAdded:Connect(onPlayerAdded)
PlayersService.PlayerRemoving:Connect(onPlayerRemoving)

game:BindToClose(function()
	for index, player: Player in ipairs(PlayersService:GetPlayers()) do
		task.spawn(onPlayerRemoving, player)
	end
	task.wait(1)
end)