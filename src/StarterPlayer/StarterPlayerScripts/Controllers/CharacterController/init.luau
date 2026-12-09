local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Manager = require(script.Manager)
local Events = ReplicatedStorage:WaitForChild("Events")
local SkillEvent = Events:WaitForChild("SkillEvent")

local CharacterController = {}

local function bindTool(tool)
	if tool:GetAttribute("IsBound") then return end
	local skillName = tool:GetAttribute("SkillName")
	if not skillName then return end
	tool.Activated:Connect(function()
		SkillEvent:FireServer("Request", skillName)
	end)
	tool:SetAttribute("IsBound", true)
end

local function onCharacterAdded(newCharacter)
	Manager.Initialize(player, newCharacter)

	local hum = newCharacter:WaitForChild("Humanoid")
	local animator = hum:WaitForChild("Animator")

	if _G.AssetController then
		_G.AssetController.SetAnimator(animator)
	end

	newCharacter.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			bindTool(child)
		end
	end)

	for _, child in ipairs(newCharacter:GetChildren()) do
		if child:IsA("Tool") then
			bindTool(child)
		end
	end
end

function CharacterController.Init()
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end

	SkillEvent.OnClientEvent:Connect(function(fromEntity, action, skillName, extraData)
		-- [แก้] resolve casterCharacter ให้รองรับทั้ง Player และ bot (Model)
		local isPlayer = typeof(fromEntity) == "Instance" and fromEntity:IsA("Player")
		local casterCharacter = isPlayer and fromEntity.Character or fromEntity

		if action == "Response" then
			Manager.PlaySkill(fromEntity, casterCharacter, skillName, extraData)

		elseif action == "Moveable" then
			-- Moveable ส่งมาจาก Server เฉพาะตอนเป็น Player (self.Player ~= nil)
			-- บอทไม่มี Player จึงไม่ส่ง Moveable มา ดังนั้น fromEntity จะเป็น Player เสมอที่นี่
			-- แต่เพื่อความปลอดภัยเช็คก่อนว่าเป็น LocalPlayer
			if fromEntity ~= player then return end

			local currentCharacter = player.Character
			local hum = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
			if hum then
				if extraData.Moveable == false then
					if not hum:GetAttribute("BaseWalkSpeed") then
						hum:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
					end
					hum.WalkSpeed = 0
				else
					local baseSpeed = hum:GetAttribute("BaseWalkSpeed") or 16
					hum.WalkSpeed = baseSpeed
					hum:SetAttribute("BaseWalkSpeed", nil)
				end
			end
		end
	end)

	_G.CharacterController = CharacterController
end

return CharacterController