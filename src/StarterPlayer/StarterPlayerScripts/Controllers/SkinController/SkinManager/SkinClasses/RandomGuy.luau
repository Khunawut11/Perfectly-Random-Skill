local BaseClass = require(script.Parent.Parent.BaseClass)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local RandomGuy = setmetatable({}, { __index = BaseClass })
RandomGuy.__index = RandomGuy

function RandomGuy.New(character, skinName)
	local self = setmetatable(BaseClass.New(character, skinName), RandomGuy)
	return self
end

function RandomGuy:ApplyVisuals() end

function RandomGuy.OnEvent(character, extraData)
	if not extraData then return end

	local head = character:WaitForChild("Head", 3)
	if not head then 
		warn("[RandomGuy] ไม่เจอ Head ของตัวละคร")
		return 
	end

	local skinAssets = ReplicatedStorage:FindFirstChild("Assets")
		and ReplicatedStorage.Assets:FindFirstChild("Skin")
		and ReplicatedStorage.Assets.Skin:FindFirstChild("RandomGuy")

	if not skinAssets then 
		warn("[RandomGuy] โฟลเดอร์โมเดล Assets สกินหายไป")
		return 
	end

	local billboardPrefab = skinAssets:FindFirstChild("RollBillboard")
	if billboardPrefab then
		local billboard = billboardPrefab:Clone()
		billboard.Parent = head
		billboard.Adornee = head

		local frame = billboard:WaitForChild("Frame", 3)
		local templateFolder = frame and frame:WaitForChild("Template", 3)
		local imageTemplate = templateFolder and templateFolder:WaitForChild("TextLabel", 3)

		if imageTemplate then
			for i, num in ipairs(extraData.rolls) do
				local slot = imageTemplate:Clone()
				slot.Name = "Slot" .. i
				slot.Text = tostring(num)
				slot.Parent = frame
				slot.Visible = true

				if num == 7 then
					slot.TextColor3 = Color3.fromRGB(0, 255, 100)
				else
					slot.TextColor3 = Color3.fromRGB(255, 50, 50)
				end
			end
		end

		Debris:AddItem(billboard, 5)
	end

	if extraData.isJackpot then
		local auraPrefab = skinAssets:FindFirstChild("Aura")
		local auraUtil = ReplicatedStorage:FindFirstChild("Util") 
			and ReplicatedStorage.Util:FindFirstChild("AuraUtil")

		if auraPrefab and auraUtil then
			local AuraUtil = require(auraUtil)
			AuraUtil.Apply(auraPrefab, character)

			task.delay(4.11, function()
				if not character then return end
				for _, item in ipairs(auraPrefab:GetDescendants()) do
					if item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
						for _, charPart in ipairs(character:GetDescendants()) do
							if charPart.Name == item.Name then
								charPart:Destroy()
							end
						end
					end
				end
			end)
		end
	end
end

function RandomGuy:RemoveVisuals() end

return RandomGuy