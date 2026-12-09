local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local ShopUIController = {}

local _shopPanel
local _shopButton
local _container
local _templateFolder
local _itemTemplate
local _infoFrame
local _infoOpenPos
local _infoClosedPos

local _shopVisiblePos
local _shopHiddenPos

local _isShopOpen = false
local _isInfoOpen = false

local _tweenInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local _btnTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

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

local function _toggleInfoFrame(isOpen, itemData)
	if isOpen and itemData then
		_infoFrame.NameText.Text = itemData.Name
		_infoFrame.Frame.TextLabel.Text = itemData.Description
		_infoFrame.Visible = true
		_isInfoOpen = true
		TweenService:Create(_infoFrame, TweenInfo.new(0.35, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
			Position = _infoOpenPos
		}):Play()
	else
		_isInfoOpen = false
		local tween = TweenService:Create(_infoFrame, TweenInfo.new(0.25, Enum.EasingStyle.Cubic, Enum.EasingDirection.In), {
			Position = _infoClosedPos
		})
		tween:Play()
		tween.Completed:Once(function()
			if not _isInfoOpen then
				_infoFrame.Visible = false
			end
		end)
	end
end

function ShopUIController.OpenShop()
	if _isShopOpen then return end
	_isShopOpen = true
	_shopPanel.Visible = true
	tweenPosition(_shopPanel, _shopVisiblePos)
end

function ShopUIController.CloseShop()
	if not _isShopOpen then return end
	_isShopOpen = false
	_toggleInfoFrame(false)

	tweenPosition(_shopPanel, _shopHiddenPos, function()
		if not _isShopOpen then
			_shopPanel.Visible = false
		end
	end)
end

function ShopUIController.Init(onReady)
	_G.ShopUIController = ShopUIController

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local uiMenu = playerGui:WaitForChild("UI Menu")

	_shopPanel = uiMenu:WaitForChild("UI SHOP")
	_shopButton = playerGui:WaitForChild("Menu"):WaitForChild("Frame"):WaitForChild("ShopButton"):WaitForChild("ImageButton")

	local imageLabel = _shopPanel:WaitForChild("ImageLabel")
	_container = imageLabel:WaitForChild("Container"):WaitForChild("ScrollingFrame")
	_templateFolder = _container:WaitForChild("TemplateFolder")
	_itemTemplate = _templateFolder:WaitForChild("TemplateFrame")

	local layout = _container:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.SortOrder = Enum.SortOrder.LayoutOrder
	end

	_infoFrame = imageLabel:WaitForChild("InfoFrame")
	_infoOpenPos = _infoFrame.Position
	_infoClosedPos = UDim2.new(
		_infoOpenPos.X.Scale - 0.3, _infoOpenPos.X.Offset,
		_infoOpenPos.Y.Scale, _infoOpenPos.Y.Offset
	)
	_infoFrame.Position = _infoClosedPos
	_infoFrame.Visible = false

	_shopVisiblePos = _shopPanel.Position
	_shopHiddenPos = UDim2.new(0.5, 0, 1.5, 0)
	_shopPanel.Position = _shopHiddenPos
	_shopPanel.Visible = false

	applyButtonEffects(_shopButton)

	if _G.UIManagerController then
		_G.UIManagerController.Register("Shop", ShopUIController.OpenShop, ShopUIController.CloseShop, _shopButton)
	end

	_shopButton.MouseButton1Click:Connect(function()
		if _G.UIManagerController then
			_G.UIManagerController.Toggle("Shop")
		else
			if _isShopOpen then ShopUIController.CloseShop() else ShopUIController.OpenShop() end
		end
	end)

	if onReady then
		onReady()
	end
end

function ShopUIController.LoadShopItems(itemsData)
	if not itemsData then return end

	_toggleInfoFrame(false)

	for _, child in ipairs(_container:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "TemplateFolder" then
			child:Destroy()
		end
	end

	for index, itemData in ipairs(itemsData) do
		local slot = _itemTemplate:Clone()
		slot.LayoutOrder = index
		slot.Name = itemData.Id
		slot.NameText.Text = itemData.Name

		slot.BuyButton.TextLabel.Text = itemData.PriceText
		slot.Picture.Image = itemData.IconId

		slot.Parent = _container
		slot.Visible = true

		applyButtonEffects(slot.BuyButton)

		task.spawn(function()
			local infoType = (itemData.Type == "GamePass") and Enum.InfoType.GamePass or Enum.InfoType.Product
			local success, productInfo = pcall(function()
				return MarketplaceService:GetProductInfo(itemData.ProductId, infoType)
			end)

			if success and productInfo and slot.Parent then
				if productInfo.PriceInRobux then
					slot.BuyButton.TextLabel.Text = "R$ " .. tostring(productInfo.PriceInRobux)
				end

				if productInfo.IconImageAssetId and productInfo.IconImageAssetId > 0 then
					slot.Picture.Image = "rbxassetid://" .. tostring(productInfo.IconImageAssetId)
				end
			end
		end)

		slot.BuyButton.Activated:Connect(function()
			if itemData.Type == "DevProduct" then
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, itemData.ProductId)
			elseif itemData.Type == "GamePass" then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, itemData.ProductId)
			end
		end)

		local infoBtn = slot:FindFirstChild("InfoButton") or slot:FindFirstChild("InfotButton")
		if infoBtn then
			applyButtonEffects(infoBtn)
			infoBtn.Activated:Connect(function()
				if _isInfoOpen and _infoFrame.NameText.Text == itemData.Name then
					_toggleInfoFrame(false)
				else
					_toggleInfoFrame(true, itemData)
				end
			end)
		end
	end
end

return ShopUIController