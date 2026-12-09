local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Manager = require(script.Manager)
local SkillEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkillEvent")

local CharacterService = {}

function CharacterService.GenerateLoadout(player)
	local finalSkillList = Manager.GenerateLoadout(player)
	CharacterService.ApplySkillList(player, finalSkillList)
	return finalSkillList
end

function CharacterService.ApplySkillList(player, skillList)
	local backpack = player:WaitForChild("Backpack")
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then item:Destroy() end
	end

	for _, skillName in ipairs(skillList) do
		local tool = Instance.new("Tool")
		tool.Name = skillName
		tool.RequiresHandle = false
		tool:SetAttribute("SkillName", skillName)
		tool:SetAttribute("IsOnCooldown", false)
		tool:SetAttribute("CooldownRemaining", 0)
		tool.Parent = backpack
	end
end

function CharacterService.Init()
	SkillEvent.OnServerEvent:Connect(function(player, action, skillName)
		print("[Debug] 🟢 ตัวเซิร์ฟเวอร์ได้รับคลิกจาก:", player.Name, "| สกิล:", skillName)

		if action == "Request" then
			local hasSkill = false
			local backpack = player:FindFirstChild("Backpack")
			local character = player.Character

			if backpack then
				for _, tool in ipairs(backpack:GetChildren()) do
					if tool:GetAttribute("SkillName") == skillName then hasSkill = true; break end
				end
			end
			if not hasSkill and character then
				for _, tool in ipairs(character:GetChildren()) do
					if tool:GetAttribute("SkillName") == skillName then hasSkill = true; break end
				end
			end

			if hasSkill then
				print("[Debug] ✅ ตรวจพบสกิลในมือผู้เล่น กำลังสั่ง UseSkill...")
				local success = Manager.UseSkill(player, skillName)
				if not success then
					warn("[Debug] ❌ สกิลถูก Manager ยกเลิก (อาจจะติด Cooldown หรือสถานะ Stun)")
				end
			else
				warn("[Debug] ❌ ไม่พบ Tool ในมือผู้เล่น!")
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		Manager.Cleanup(player)
	end)

	_G.CharacterService = CharacterService
	_G.CharacterService.UseSkill = function(player, skillName)
		Manager.UseSkill(player, skillName)
	end
end

return CharacterService