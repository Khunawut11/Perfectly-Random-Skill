-- StarterPlayer/StarterPlayerScripts/Game/Controllers/TagController/Effects/SoundEffect.lua

local SoundEffect = {}
SoundEffect.Tag = "UISound"

local CONFIG = {
	hoverSound = "UI_Hover",
	clickSound = "UI_Click",
	enabled = true
}

-- เก็บข้อมูลสำหรับแต่ละ object
local objectData = {}

local function GetSoundController()
	local attempts = 0
	while not _G.SoundController and attempts < 50 do
		task.wait(0.1)
		attempts += 1
	end
	if not _G.SoundController then
		warn("[UISound] SoundController not found!")
		return nil
	end
	return _G.SoundController
end

local soundController = nil

function SoundEffect.Apply(guiObject: GuiObject)
	-- Cleanup ข้อมูลเก่าถ้ามี
	if objectData[guiObject] then
		SoundEffect.Cleanup(guiObject)
	end

	if not soundController then
		soundController = GetSoundController()
		if not soundController then return end
	end

	-- สร้าง data structure
	objectData[guiObject] = {
		connections = {}
	}

	local data = objectData[guiObject]

	local customHoverSound = guiObject:GetAttribute("HoverSound") or CONFIG.hoverSound
	local customClickSound = guiObject:GetAttribute("ClickSound") or CONFIG.clickSound
	local soundEnabled = guiObject:GetAttribute("SoundEnabled")

	if soundEnabled == false then 
		-- ถึงแม้ sound จะ disabled ก็ยังต้องเก็บ object ไว้เพื่อ cleanup
		return 
	end

	local isButton = guiObject:IsA("TextButton") or guiObject:IsA("ImageButton")

	-- MouseEnter connection
	local mouseEnterConnection = guiObject.MouseEnter:Connect(function()
		if not objectData[guiObject] then return end -- Check if cleaned up
		if CONFIG.enabled and customHoverSound ~= "" and soundController then
			soundController:playSFX(customHoverSound)
		end
	end)
	table.insert(data.connections, mouseEnterConnection)

	-- Click sound function
	local function PlayClickSound()
		if not objectData[guiObject] then return end -- Check if cleaned up
		if CONFIG.enabled and customClickSound ~= "" and soundController then
			soundController:playSFX(customClickSound)
		end
	end

	-- Click connection based on type
	if isButton then
		local clickConnection = guiObject.MouseButton1Click:Connect(PlayClickSound)
		table.insert(data.connections, clickConnection)
	else
		local inputConnection = guiObject.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				PlayClickSound()
			end
		end)
		table.insert(data.connections, inputConnection)
	end

	-- Auto cleanup เมื่อ object ถูกลบ
	local ancestryConnection = guiObject.AncestryChanged:Connect(function()
		if not guiObject:IsDescendantOf(game) then
			SoundEffect.Cleanup(guiObject)
		end
	end)
	table.insert(data.connections, ancestryConnection)
end

-- ฟังก์ชัน Cleanup
function SoundEffect.Cleanup(guiObject: GuiObject)
	local data = objectData[guiObject]
	if not data then return end

	-- Disconnect connections ทั้งหมด
	for _, connection in ipairs(data.connections) do
		connection:Disconnect()
	end

	-- ลบ reference
	objectData[guiObject] = nil
end

function SoundEffect.SetHoverSound(soundName: string)
	CONFIG.hoverSound = soundName
end

function SoundEffect.SetClickSound(soundName: string)
	CONFIG.clickSound = soundName
end

function SoundEffect.Enable()
	CONFIG.enabled = true
end

function SoundEffect.Disable()
	CONFIG.enabled = false
end

function SoundEffect.Toggle()
	CONFIG.enabled = not CONFIG.enabled
	return CONFIG.enabled
end

return SoundEffect