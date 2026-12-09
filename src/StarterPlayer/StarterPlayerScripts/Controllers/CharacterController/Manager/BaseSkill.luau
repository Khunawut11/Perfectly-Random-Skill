local BaseSkill = {}
BaseSkill.__index = BaseSkill

function BaseSkill.new(player, character)
	local self     = setmetatable({}, BaseSkill)
	self.Player    = player    -- nil ถ้าเป็นบอท
	self.Character = character
	self.Cancelled = false
	self.Finished  = false
	return self
end

function BaseSkill:StartCooldown(skillName, duration)
	-- [แก้] บอทไม่มี Player ไม่ต้องทำ cooldown UI
	if not self.Player then return end

	local function getTool()
		local backpack = self.Player:FindFirstChild("Backpack")
		if backpack then
			for _, t in ipairs(backpack:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("SkillName") == skillName then
					return t
				end
			end
		end
		if self.Character then
			for _, t in ipairs(self.Character:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("SkillName") == skillName then
					return t
				end
			end
		end
		return nil
	end

	task.spawn(function()
		local endTime = tick() + duration
		local tool = getTool()
		if tool then
			tool:SetAttribute("IsOnCooldown", true)
		end
		while tick() < endTime do
			tool = getTool()
			if tool then
				local remaining = math.ceil(endTime - tick())
				tool.Name = tostring(remaining)
				tool:SetAttribute("CooldownRemaining", remaining)
			else
				break
			end
			task.wait(0.5)
		end
		tool = getTool()
		if tool then
			tool.Name = skillName
			tool:SetAttribute("CooldownRemaining", 0)
			tool:SetAttribute("IsOnCooldown", false)
		end
	end)
end

function BaseSkill:OnEvent(extraData)
	warn("[Client BaseSkill] OnEvent not implemented")
end

function BaseSkill:Cancel()
	self.Cancelled = true
end

return BaseSkill