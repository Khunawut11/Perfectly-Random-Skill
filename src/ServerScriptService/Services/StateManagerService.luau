local StateManagerService = {}

function StateManagerService.Init()
	_G.StateManagerService = StateManagerService
end

function StateManagerService.SetActing(character, value)
	character:SetAttribute("IsActing", value)
	if not value then
		character:SetAttribute("CurrentPhase", "")
		character:SetAttribute("CanInterrupt", false)
		character:SetAttribute("IsClashing", false)
		character:SetAttribute("IsInvincible", false) 
	end
end

function StateManagerService.SetPhase(character, phase)
	character:SetAttribute("CurrentPhase", phase)
end

function StateManagerService.SetCanInterrupt(character, value)
	character:SetAttribute("CanInterrupt", value)
end

function StateManagerService.SetClashing(character, value)
	character:SetAttribute("IsClashing", value)
end

function StateManagerService.SetRagdolled(character, value)
	character:SetAttribute("IsRagdolled", value)
end

function StateManagerService.SetInvincible(character, value)
	character:SetAttribute("IsInvincible", value)
end

function StateManagerService.SetSkinInvincible(character, value)
	character:SetAttribute("SkinInvincible", value)
end

return StateManagerService