local ServerStorage = game:GetService("ServerStorage")

local BaseClass = {}
BaseClass.__index = BaseClass

function BaseClass.New(player, character, skinName)
	local self = setmetatable({}, BaseClass)
	self.player = player
	self.character = character
	self.entityKey = player or character
	self.humanoid = character:WaitForChild("Humanoid", 5)
	self.skinName = skinName
	self.connections = {}

	local configModule = ServerStorage:FindFirstChild("Configs")
	if configModule then
		configModule = configModule:FindFirstChild("Skins")
		if configModule then
			configModule = configModule:FindFirstChild(skinName)
		end
	end

	self.config = configModule and require(configModule) or {}
	self.walkSpeed = self.config.Stats and self.config.Stats.WalkSpeed or 16
	self.jumpPower = self.config.Stats and self.config.Stats.JumpPower or 50
	self.maxHealth = self.config.Stats and self.config.Stats.MaxHealth or 100

	return self
end

function BaseClass:GetGuaranteedTags()
	return nil
end

function BaseClass:GetSkillWeightModifiers()
	return {}
end

function BaseClass:ApplyStats()
	if not self.humanoid then return end
	self.humanoid.MaxHealth = self.maxHealth
	self.humanoid.Health = self.maxHealth
	self.humanoid.WalkSpeed = self.walkSpeed
	self.humanoid.JumpPower = self.jumpPower
end

function BaseClass:BindStates()
	if not self.humanoid then return end
	self:DisconnectAll()

	local connection = self.humanoid.StateChanged:Connect(function(oldState, newState)
		if newState == Enum.HumanoidStateType.Jumping then
			self:OnJump()
		elseif newState == Enum.HumanoidStateType.Landed then
			self:OnLand()
		elseif newState == Enum.HumanoidStateType.Running then
			self:OnWalk()
		end
	end)

	table.insert(self.connections, connection)
end

function BaseClass:DisconnectAll()
	for _, connection in ipairs(self.connections) do
		if connection.Connected then connection:Disconnect() end
	end
	table.clear(self.connections)
end

function BaseClass:OnJump() end
function BaseClass:OnLand() end
function BaseClass:OnWalk() end

function BaseClass:Destroy()
	self:DisconnectAll()
end

return BaseClass