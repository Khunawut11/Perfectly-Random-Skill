local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local SkinUIController = {}

SkinUIController._currentOwnedSkins = {}

local _skinUi, _skinFrame, _scrollingFrame, _templateFolder, _infoFrame, _skinButton
local _cachedCards = {}
local _cachedConfigs = {}

local _tweenInfo    = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local _btnTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local _skinHiddenPos  = UDim2.new(0.5, 0, 1.5, 0)
local _skinVisiblePos, _infoHiddenPos, _infoVisiblePos

local _isSkinOpen = false
local _isInfoOpen = false
local _lastInfoButton = nil

local function tweenPosition(frame, targetPos, callback)
	local tween = TweenService:Create(frame, _tweenInfo, { Position = targetPos })
	if callback then
		local conn
		conn = tween.Completed:Connect(function(playbackState)
			conn:Disconnect()
			if playbackState == Enum.PlaybackState.Completed then
				callback()
			end
		end)
	end
	tween:Play()
end

local function applyButtonEffects(button)
	if not button then return end
	local scaleConfig = button:FindFirstChildOfClass("UIScale")
	if not scaleConfig then
		scaleConfig = Instance.new("UIScale")
		scaleConfig.Parent = button
	end

	button.MouseEnter:Connect(function()
		TweenService:Create(scaleConfig, _btnTweenInfo, { Scale = 1.05 }):Play()
	end)

	button.MouseLeave:Connect(function()
		TweenService:Create(scaleConfig, _btnTweenInfo, { Scale = 1.0 }):Play()
	end)

	button.MouseButton1Down:Connect(function()
		TweenService:Create(scaleConfig, _btnTweenInfo, { Scale = 0.9 }):Play()
	end)

	button.MouseButton1Up:Connect(function()
		TweenService:Create(scaleConfig, _btnTweenInfo, { Scale = 1.05 }):Play()
	end)
end

local function isSkinOwned(skinName, ownedSkins)
	for _, owned in ipairs(ownedSkins) do
		if owned == skinName then return true end
	end
	return false
end

local function updateInfoFrame(config)
	if not _infoFrame or not config then return end

	local title     = _infoFrame:FindFirstChild("TextLabel")
	local descFrame = _infoFrame:FindFirstChild("Frame")
	local desc      = descFrame and descFrame:FindFirstChild("TextLabel")

	if title then title.Text = config.Name        or "Unknown"        end
	if desc  then desc.Text  = config.Description or "No Description" end
end

local function findEquipButton(card)
	return card:FindFirstChild("Equipbutton") or card:FindFirstChild("EquipButton")
end

local function updateCardState(card, skinName, config, ownedSkins, equippedSkin)
	local nameLabel = card:FindFirstChild("Name")
	if nameLabel then
		nameLabel.Text = config.Name or skinName
	end

	local equipButton = findEquipButton(card)
	local equipLabel  = equipButton and equipButton:FindFirstChild("TextLabel")
	if not equipLabel then return end

	if isSkinOwned(skinName, ownedSkins) then
		equipLabel.Text       = (equippedSkin == skinName) and "Equipped" or "Equip"
		equipLabel.TextColor3 = Color3.fromRGB(0, 220, 100)
	else
		equipLabel.Text       = "¥" .. tostring(config.Price or 0)
		equipLabel.TextColor3 = Color3.fromRGB(255, 220, 0)
	end
end

local function wireCardButtons(card, skinName, config)
	local infoButton  = card:FindFirstChild("InfoButton")
	local equipButton = findEquipButton(card)

	if infoButton then
		applyButtonEffects(infoButton)
		infoButton.MouseButton1Click:Connect(function()
			updateInfoFrame(config)
			if _lastInfoButton == infoButton and _isInfoOpen then
				SkinUIController.CloseInfo()
				_lastInfoButton = nil
			else
				_lastInfoButton = infoButton
				SkinUIController.OpenInfo()
			end
		end)
	end

	if equipButton then
		applyButtonEffects(equipButton)
		equipButton.MouseButton1Click:Connect(function()
			local controller = _G.SkinController
			if not controller then return end

			if isSkinOwned(skinName, SkinUIController._currentOwnedSkins) then
				controller.RequestSelectSkin(skinName)
			else
				controller.RequestBuySkin(skinName)
			end
		end)
	end
end

function SkinUIController.OpenSkin()
	if _isSkinOpen then return end
	_isSkinOpen = true
	_skinFrame.Visible = true
	tweenPosition(_skinFrame, _skinVisiblePos)

	if _G.SkinController then
		_G.SkinController.RequestData()
	end
end

function SkinUIController.CloseSkin()
	if not _isSkinOpen then return end
	_isSkinOpen = false
	SkinUIController.CloseInfo()

	tweenPosition(_skinFrame, _skinHiddenPos, function()
		if not _isSkinOpen then
			_skinFrame.Visible = false
		end
	end)
end

function SkinUIController.OpenInfo()
	if _isInfoOpen then return end
	_isInfoOpen = true
	_infoFrame.Visible = true
	tweenPosition(_infoFrame, _infoVisiblePos)
end

function SkinUIController.CloseInfo()
	if not _isInfoOpen then return end
	_isInfoOpen = false
	tweenPosition(_infoFrame, _infoHiddenPos, function()
		if not _isInfoOpen then
			_infoFrame.Visible = false
		end
	end)
end

function SkinUIController.UpdateForcefully(ownedSkins, equippedSkin, skinConfigs)
	if skinConfigs then _cachedConfigs = skinConfigs end
	SkinUIController._currentOwnedSkins = ownedSkins or {}

	local baseTemplate = _templateFolder:FindFirstChildWhichIsA("Frame") or _templateFolder:FindFirstChildWhichIsA("ImageButton")
	if not baseTemplate then return end

	for skinName, config in pairs(_cachedConfigs) do
		if not _cachedCards[skinName] then
			local card = baseTemplate:Clone()
			card.Name    = skinName
			card.Visible = true
			card.Parent  = _scrollingFrame
			_cachedCards[skinName] = card
			wireCardButtons(card, skinName, config)
		end
		updateCardState(_cachedCards[skinName], skinName, config, SkinUIController._currentOwnedSkins, equippedSkin)
	end
end

function SkinUIController.Init()
	_G.SkinUIController = SkinUIController

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	_skinButton = playerGui:WaitForChild("Menu"):WaitForChild("Frame"):WaitForChild("SkinButton"):WaitForChild("ImageButton")
	_skinUi     = playerGui:WaitForChild("UI Menu")
	_skinFrame  = _skinUi:WaitForChild("UI SKIN")

	local imageLabel     = _skinFrame:WaitForChild("ImageLabel")
	local container      = imageLabel:WaitForChild("Conatainer")
	_scrollingFrame      = container:WaitForChild("ScrollingFrame")
	_templateFolder      = _scrollingFrame:WaitForChild("Template")
	_infoFrame           = imageLabel:WaitForChild("InfoFrame")

	_skinVisiblePos = _skinFrame.Position
	_infoVisiblePos = _infoFrame.Position
	_infoHiddenPos  = container.Position

	_skinFrame.Position = _skinHiddenPos
	_skinFrame.Visible = false
	_infoFrame.Visible = false

	applyButtonEffects(_skinButton)

	if _G.UIManagerController then
		_G.UIManagerController.Register("Skin", SkinUIController.OpenSkin, SkinUIController.CloseSkin, _skinButton)
	end

	_skinButton.MouseButton1Click:Connect(function()
		if _G.UIManagerController then
			_G.UIManagerController.Toggle("Skin")
		else
			if _isSkinOpen then SkinUIController.CloseSkin() else SkinUIController.OpenSkin() end
		end
	end)

	local closeInfoBtn = _infoFrame:FindFirstChild("CloseButton")
	if closeInfoBtn then
		applyButtonEffects(closeInfoBtn)
		closeInfoBtn.MouseButton1Click:Connect(SkinUIController.CloseInfo)
	end
end

return SkinUIController