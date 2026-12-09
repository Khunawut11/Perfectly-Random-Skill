local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local SkinConfig = require(ServerStorage.Configs.Misc.SkinConfig)

local _G = getfenv(0)._G
local SkinService = { _manager = nil }

local _skinEvent
local _skinsFolder
local _rateLimits = {}
local _mockProfiles = {}
local _RATE_LIMIT_INTERVAL = 0.2

local function _getProfile(player)
	if _G.ProfileStore then
		local profile = _G.ProfileStore.getProfile(player)
		if profile then return profile end
	end
	if not _mockProfiles[player] then
		_mockProfiles[player] = {
			Data = {
				skin = { selectedskin = "RandomGuy", ownedskin = { "RandomGuy", "Yuji", "Gojo" } },
			},
		}
	end
	return _mockProfiles[player]
end

local function _pushSkinData(player, profile, withConfigs)
	local configs = nil
	if withConfigs and _skinsFolder then
		configs = {}
		for _, module in ipairs(_skinsFolder:GetChildren()) do
			if module:IsA("ModuleScript") then
				local data = require(module)
				configs[module.Name] = { Name = data.Name, Price = data.Price, Description = data.Description }
			end
		end
	end
	if _skinEvent then
		_skinEvent:FireClient(player, "UpdateData", profile.Data.skin, configs)
	end
end

-- [แก้ไข] ฟังก์ชันกรองสกิน แยกกรณี Player กับ Bot
local function _getValidSkin(entityKey, skinName)
	-- กรณีเป็นบอท (บอทไม่ต้องเช็ค Owned Skin)
	if typeof(entityKey) == "Instance" and not entityKey:IsA("Player") then
		if SkinConfig[skinName] == true then return skinName end

		local validSkins = {}
		for name, isEnabled in pairs(SkinConfig) do
			if isEnabled == true then table.insert(validSkins, name) end
		end
		return #validSkins > 0 and validSkins[math.random(1, #validSkins)] or "RandomGuy"
	end

	-- กรณีเป็นผู้เล่น (ต้องเช็คว่ามีสกินนั้นไหม)
	local player = entityKey
	local profile = _getProfile(player)
	local ownedSkins = profile and profile.Data.skin.ownedskin or {"RandomGuy"}

	local function ownsSkin(targetName)
		for _, owned in ipairs(ownedSkins) do
			if owned == targetName then return true end
		end
		return false
	end

	-- 1. ถ้าสกินเป้าหมายเปิดให้ใช้ และผู้เล่นมีสกินนี้จริงๆ ให้ผ่าน
	if SkinConfig[skinName] == true and ownsSkin(skinName) then
		return skinName
	end

	-- 2. ถ้าใช้ไม่ได้ ให้หา "สกินที่ผู้เล่นมี + เปิดใช้งานอยู่ใน Config" มาแทน
	local validOwnedSkins = {}
	for _, owned in ipairs(ownedSkins) do
		if SkinConfig[owned] == true then
			table.insert(validOwnedSkins, owned)
		end
	end

	-- 3. สุ่มสกินที่ถูกต้องมาให้ (หรือตัวแรก)
	if #validOwnedSkins > 0 then
		return validOwnedSkins[math.random(1, #validOwnedSkins)]
	end

	-- 4. ไม้ตายสุดท้าย ถ้าผู้เล่นไม่มีสกินไหนที่ถูกเปิดใช้เลย ให้ RandomGuy 
	return "RandomGuy"
end

local _actionHandlers = {
	SelectSkin = function(player, skinName)
		local profile = _getProfile(player)
		if not profile then return end

		-- ไม่เซฟลง Data ดื้อๆ ต้องกรองก่อน
		local finalSkin = _getValidSkin(player, skinName)
		profile.Data.skin.selectedskin = finalSkin

		SkinService.EquipSkin(player, player.Character, finalSkin)
		_pushSkinData(player, profile, false)
	end,
	RequestData = function(player, needConfigs)
		local profile = _getProfile(player)
		if profile then _pushSkinData(player, profile, needConfigs) end
	end,
}

function SkinService.EquipSkin(entityKey, character, skinName)
	if not character then return end

	-- [แก้ไข] ส่ง entityKey ไปด้วยเพื่อเช็คว่าเป็น Player หรือ Bot
	local finalSkin = _getValidSkin(entityKey, skinName)

	SkinService._manager.Equip(entityKey, character, finalSkin)
	if _skinEvent then
		_skinEvent:FireAllClients("EquipVisual", entityKey or character, finalSkin)
	end
end

function SkinService.BroadcastVisual(entityKey, skinName, extraData)
	if _skinEvent then
		_skinEvent:FireAllClients("Visual", entityKey, skinName, extraData)
	end
end

function SkinService.OnMatchStart(entityKey, character)
	local key = entityKey or character
	if not key then return end
	local activeSkin = SkinService._manager.GetActive(key)
	if activeSkin and type(activeSkin.OnMatchStart) == "function" then
		activeSkin:OnMatchStart()
	end
end

function SkinService.Init()
	SkinService._manager = require(script.SkinManager)
	SkinService._manager.Init()
	_G.SkinService = SkinService

	local configsFolder = ServerStorage:FindFirstChild("Configs")
	_skinsFolder = configsFolder and configsFolder:FindFirstChild("Skins")

	local eventsFolder = ReplicatedStorage:FindFirstChild("Events") or Instance.new("Folder", ReplicatedStorage)
	eventsFolder.Name = "Events"
	_skinEvent = eventsFolder:FindFirstChild("SkinEvent") or Instance.new("RemoteEvent", eventsFolder)
	_skinEvent.Name = "SkinEvent"

	_skinEvent.OnServerEvent:Connect(function(player, action, arg1)
		_rateLimits[player] = _rateLimits[player] or {}
		local lastCall = _rateLimits[player][action] or 0
		if os.clock() - lastCall < _RATE_LIMIT_INTERVAL then return end
		_rateLimits[player][action] = os.clock()
		local handler = _actionHandlers[action]
		if handler then handler(player, arg1) end
	end)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid", 5)
			if not humanoid then return end
			humanoid.Died:Connect(function()
				SkinService._manager.Unequip(player)
			end)
			local profile = _getProfile(player)
			if profile then
				SkinService.EquipSkin(player, character, profile.Data.skin.selectedskin)
			end
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		SkinService._manager.Unequip(player)
		_rateLimits[player] = nil
		_mockProfiles[player] = nil
	end)
end

return SkinService