-- StarterPlayer/StarterPlayerScripts/Game/Controllers/TagController/Effects/HoverEffect.lua

-- Services
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HoverEffect = {}
HoverEffect.Tag = "UIHover"

local CONFIG = {
	scaleIncrease = 1.1,
	tweenTime = 0.2,
	easingStyle = Enum.EasingStyle.Quad,
	easingDirection = Enum.EasingDirection.Out,
	tooltipFadeTime = 0.15,
	soundEnabled = true
}

local objectData = {}
local hoverSound = nil

local function InitializeSound()
	if not hoverSound and CONFIG.soundEnabled then
		local soundPath = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Sounds"):WaitForChild("SFX"):WaitForChild("UI_Hover")
		hoverSound = soundPath:Clone()
		hoverSound.Parent = ReplicatedStorage
	end
end

local function PlayHoverSound()
	if CONFIG.soundEnabled then
		InitializeSound()
		if hoverSound then
			hoverSound:Play()
		end
	end
end

function HoverEffect.Apply(guiObject: GuiObject)
	if objectData[guiObject] then
		HoverEffect.Cleanup(guiObject)
	end

	objectData[guiObject] = {
		connections = {},
		tweens = {},
		isHovering = false
	}

	local data = objectData[guiObject]
	local originalSize = guiObject.Size
	local buttonName = guiObject:FindFirstChild("ButtonName")
	local hasTooltip = buttonName ~= nil

	if hasTooltip then
		buttonName.Visible = false
		if buttonName:IsA("TextLabel") or buttonName:IsA("TextButton") then
			buttonName.TextTransparency = 1
		end
		for _, child in ipairs(buttonName:GetDescendants()) do
			if child:IsA("TextLabel") or child:IsA("TextButton") then
				child.TextTransparency = 1
			end
		end
	end

	local function CancelAllTweens()
		for _, tween in ipairs(data.tweens) do
			if tween then
				tween:Cancel()
			end
		end
		data.tweens = {}
	end

	local mouseEnterConnection = guiObject.MouseEnter:Connect(function()
		if not objectData[guiObject] then return end
		if data.isHovering then return end
		data.isHovering = true

		PlayHoverSound()

		CancelAllTweens()

		local tweenInfo = TweenInfo.new(
			CONFIG.tweenTime,
			CONFIG.easingStyle,
			CONFIG.easingDirection
		)

		local targetSize = UDim2.new(
			originalSize.X.Scale * CONFIG.scaleIncrease,
			originalSize.X.Offset * CONFIG.scaleIncrease,
			originalSize.Y.Scale * CONFIG.scaleIncrease,
			originalSize.Y.Offset * CONFIG.scaleIncrease
		)

		local scaleTween = TweenService:Create(guiObject, tweenInfo, {Size = targetSize})
		table.insert(data.tweens, scaleTween)
		scaleTween:Play()

		if hasTooltip and buttonName then
			buttonName.Visible = true
			local fadeInfo = TweenInfo.new(
				CONFIG.tooltipFadeTime,
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out
			)

			if buttonName:IsA("TextLabel") or buttonName:IsA("TextButton") then
				local fadeTween = TweenService:Create(buttonName, fadeInfo, {
					TextTransparency = 0,
				})
				table.insert(data.tweens, fadeTween)
				fadeTween:Play()
			end

			for _, child in ipairs(buttonName:GetDescendants()) do
				if child:IsA("TextLabel") or child:IsA("TextButton") then
					local fadeTween = TweenService:Create(child, fadeInfo, {TextTransparency = 0})
					table.insert(data.tweens, fadeTween)
					fadeTween:Play()
				end
			end
		end
	end)
	table.insert(data.connections, mouseEnterConnection)

	local mouseLeaveConnection = guiObject.MouseLeave:Connect(function()
		if not objectData[guiObject] then return end
		data.isHovering = false

		CancelAllTweens()

		local tweenInfo = TweenInfo.new(
			CONFIG.tweenTime,
			CONFIG.easingStyle,
			CONFIG.easingDirection
		)

		local scaleTween = TweenService:Create(guiObject, tweenInfo, {Size = originalSize})
		table.insert(data.tweens, scaleTween)
		scaleTween:Play()

		if hasTooltip and buttonName then
			local fadeInfo = TweenInfo.new(
				CONFIG.tooltipFadeTime,
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)

			if buttonName:IsA("TextLabel") or buttonName:IsA("TextButton") then
				local fadeOut = TweenService:Create(buttonName, fadeInfo, {
					TextTransparency = 1,
				})
				table.insert(data.tweens, fadeOut)

				local completedConnection = fadeOut.Completed:Connect(function()
					if buttonName then
						buttonName.Visible = false
					end
				end)
				table.insert(data.connections, completedConnection)

				fadeOut:Play()
			else
				for _, child in ipairs(buttonName:GetDescendants()) do
					if child:IsA("TextLabel") or child:IsA("TextButton") then
						local fadeTween = TweenService:Create(child, fadeInfo, {TextTransparency = 1})
						table.insert(data.tweens, fadeTween)
						fadeTween:Play()
					end
				end

				task.delay(CONFIG.tooltipFadeTime, function()
					if buttonName and objectData[guiObject] then
						buttonName.Visible = false
					end
				end)
			end
		end
	end)
	table.insert(data.connections, mouseLeaveConnection)

	local ancestryConnection = guiObject.AncestryChanged:Connect(function()
		if not guiObject:IsDescendantOf(game) then
			HoverEffect.Cleanup(guiObject)
		end
	end)
	table.insert(data.connections, ancestryConnection)
end

function HoverEffect.Cleanup(guiObject: GuiObject)
	local data = objectData[guiObject]
	if not data then return end

	for _, tween in ipairs(data.tweens) do
		if tween then
			tween:Cancel()
		end
	end

	for _, connection in ipairs(data.connections) do
		connection:Disconnect()
	end

	objectData[guiObject] = nil
end

function HoverEffect.SetScale(scale: number)
	CONFIG.scaleIncrease = scale
end

function HoverEffect.SetTooltipFadeTime(time: number)
	CONFIG.tooltipFadeTime = time
end

function HoverEffect.SetHoverSound(soundId: string)
	CONFIG.hoverSoundId = soundId
	if hoverSound then
		hoverSound.SoundId = soundId
	end
end

function HoverEffect.SetSoundVolume(volume: number)
	CONFIG.hoverSoundVolume = math.clamp(volume, 0, 1)
	if hoverSound then
		hoverSound.Volume = CONFIG.hoverSoundVolume
	end
end

function HoverEffect.EnableSound()
	CONFIG.soundEnabled = true
	InitializeSound()
end

function HoverEffect.DisableSound()
	CONFIG.soundEnabled = false
	if hoverSound then
		hoverSound:Destroy()
		hoverSound = nil
	end
end

return HoverEffect