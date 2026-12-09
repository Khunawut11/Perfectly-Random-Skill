-- StarterPlayer/StarterPlayerScripts/Game/Controllers/TagController/Effects/ClickEffect.lua

-- Services
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClickEffect = {}
ClickEffect.Tag = "UIClick"

local CONFIG = {
	scaleDecrease = 0.95,
	tweenTime = 0.1,
	easingStyle = Enum.EasingStyle.Quad,
	easingDirection = Enum.EasingDirection.In,
	soundEnabled = trueUIHoverUIHover
}

local objectData = {}
local clickSound = nil

local function InitializeSound()
	if not clickSound and CONFIG.soundEnabled then
		local soundPath = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Sounds"):WaitForChild("SFX"):WaitForChild("UI_Click")
		clickSound = soundPath:Clone()
		clickSound.Parent = ReplicatedStorage
	end
end

local function PlayClickSound()
	if CONFIG.soundEnabled then
		InitializeSound()
		if clickSound then
			clickSound:Play()
		end
	end
end

function ClickEffect.Apply(guiObject: GuiObject)
	if objectData[guiObject] then
		ClickEffect.Cleanup(guiObject)
	end

	objectData[guiObject] = {
		connections = {},
		currentTween = nil
	}

	local data = objectData[guiObject]
	local originalSize = guiObject.Size
	local isButton = guiObject:IsA("TextButton") or guiObject:IsA("ImageButton")

	local function OnClick()
		PlayClickSound()

		if data.currentTween then
			data.currentTween:Cancel()
		end

		local tweenInfoDown = TweenInfo.new(
			CONFIG.tweenTime,
			CONFIG.easingStyle,
			CONFIG.easingDirection
		)

		local targetSize = UDim2.new(
			originalSize.X.Scale * CONFIG.scaleDecrease,
			originalSize.X.Offset * CONFIG.scaleDecrease,
			originalSize.Y.Scale * CONFIG.scaleDecrease,
			originalSize.Y.Offset * CONFIG.scaleDecrease
		)

		local tweenDown = TweenService:Create(guiObject, tweenInfoDown, {Size = targetSize})
		data.currentTween = tweenDown
		tweenDown:Play()

		local connection = tweenDown.Completed:Connect(function()
			local tweenInfoUp = TweenInfo.new(
				CONFIG.tweenTime,
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out
			)
			local tweenUp = TweenService:Create(guiObject, tweenInfoUp, {Size = originalSize})
			data.currentTween = tweenUp
			tweenUp:Play()
		end)
		table.insert(data.connections, connection)
	end

	if isButton then
		local connection = guiObject.MouseButton1Click:Connect(OnClick)
		table.insert(data.connections, connection)
	else
		local connection = guiObject.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				OnClick()
			end
		end)
		table.insert(data.connections, connection)
	end

	local ancestryConnection = guiObject.AncestryChanged:Connect(function()
		if not guiObject:IsDescendantOf(game) then
			ClickEffect.Cleanup(guiObject)
		end
	end)
	table.insert(data.connections, ancestryConnection)
end

function ClickEffect.Cleanup(guiObject: GuiObject)
	local data = objectData[guiObject]
	if not data then return end

	for _, connection in ipairs(data.connections) do
		connection:Disconnect()
	end

	if data.currentTween then
		data.currentTween:Cancel()
	end

	objectData[guiObject] = nil
end

return ClickEffect