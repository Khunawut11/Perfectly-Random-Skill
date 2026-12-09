-- StarterPlayer/StarterPlayerScripts/Game/Controllers/TagController.client.lua

-- Services
local CollectionService = game:GetService("CollectionService")

-- Folders
local effectsFolder = script.Effects

local TagController = {}
local registeredEffects = {}
local tagConnections = {} -- เก็บ connections สำหรับ cleanup

local function LoadEffects()
	for _, module in ipairs(effectsFolder:GetChildren()) do
		if module:IsA("ModuleScript") then
			local success, effect = pcall(require, module)
			if success and effect.Tag and effect.Apply then
				registeredEffects[effect.Tag] = effect
				-- print(`[TagController] Loaded effect: {effect.Tag} ({module.Name})`)
			else
				warn(`[TagController] Failed to load effect: {module.Name}`)
			end
		end
	end
end

local function InitializeTag(tag: string, effect)
	-- เก็บ connections ไว้สำหรับ cleanup
	if not tagConnections[tag] then
		tagConnections[tag] = {}
	end

	-- Apply effect ให้กับ objects ที่มีอยู่แล้ว
	for _, object in ipairs(CollectionService:GetTagged(tag)) do
		if object:IsA("GuiObject") then
			task.spawn(effect.Apply, object)
		end
	end

	-- Listen สำหรับ objects ใหม่
	local connection = CollectionService:GetInstanceAddedSignal(tag):Connect(function(object)
		if object:IsA("GuiObject") then
			task.spawn(effect.Apply, object)
		end
	end)

	table.insert(tagConnections[tag], connection)
end

function TagController:GetEffect(tag: string)
	return registeredEffects[tag]
end

function TagController:GetAllEffects()
	return registeredEffects
end

-- ฟังก์ชันสำหรับ cleanup
function TagController:Cleanup()
	for tag, connections in pairs(tagConnections) do
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end
	tagConnections = {}
	-- print("[TagController] Cleaned up all connections")
end

local function Initialize()
	LoadEffects()

	for tag, effect in pairs(registeredEffects) do
		InitializeTag(tag, effect)
	end

	local effectCount = 0
	for _ in pairs(registeredEffects) do
		effectCount = effectCount + 1
	end

	-- print(`[TagController] Initialized with {effectCount} effects`)
end

Initialize()
_G.TagController = TagController
return TagController