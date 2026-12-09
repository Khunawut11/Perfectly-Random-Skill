local BaseClass = require(script.Parent.Parent.BaseClass)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gojo = setmetatable({}, { __index = BaseClass })
Gojo.__index = Gojo

function Gojo.New(character, skinName)
	local self = setmetatable(BaseClass.New(character, skinName), Gojo)
	return self
end

function Gojo:ApplyVisuals()
end

function Gojo.OnEvent(character, extraData)
	if not extraData then return end

	if extraData.event == "InfinityActivated" then
		local skinAssets = ReplicatedStorage:FindFirstChild("Assets")
			and ReplicatedStorage.Assets:FindFirstChild("Skin")
			and ReplicatedStorage.Assets.Skin:FindFirstChild("Gojo")

		if not skinAssets then 
			warn("[Gojo] โฟลเดอร์โมเดล Assets สกินหายไป")
			return 
		end

		local auraPrefab = skinAssets:FindFirstChild("InfinityAura")
		local auraUtil = ReplicatedStorage:FindFirstChild("Util") 
			and ReplicatedStorage.Util:FindFirstChild("AuraUtil")

		if auraPrefab and auraUtil then
			local AuraUtil = require(auraUtil)
			AuraUtil.Apply(auraPrefab, character)

			task.delay(5, function()
				if not character then return end
				for _, item in ipairs(auraPrefab:GetDescendants()) do
					if item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("PointLight") then
						for _, charPart in ipairs(character:GetDescendants()) do
							if charPart.Name == item.Name then
								charPart:Destroy()
							end
						end
					end
				end
			end)
		else
			warn("[Gojo] ไม่พบ InfinityAura หรือ AuraUtil")
		end
	end
end

function Gojo:RemoveVisuals()
end

return Gojo