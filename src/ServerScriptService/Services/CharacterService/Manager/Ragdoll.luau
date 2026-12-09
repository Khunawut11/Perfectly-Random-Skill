local Ragdoll = {}

local activeRagdolls = {}

local function disableMotors(character)
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") then
			local socket              = Instance.new("BallSocketConstraint")
			socket.Name               = "RagdollSocket"
			socket.LimitsEnabled      = true
			socket.TwistLimitsEnabled = true
			local a0  = Instance.new("Attachment")
			local a1  = Instance.new("Attachment")
			a0.Name   = "RagdollAttachment"
			a1.Name   = "RagdollAttachment"
			a0.CFrame = motor.C0
			a1.CFrame = motor.C1
			a0.Parent = motor.Part0
			a1.Parent = motor.Part1
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.Parent      = motor.Part0
			motor.Enabled      = false
		end
	end
end

local function enableMotors(character)
	for _, v in ipairs(character:GetDescendants()) do
		if v:IsA("Motor6D") then
			v.Enabled = true
		end
		if v.Name == "RagdollSocket" then
			v:Destroy()
		end
		if v.Name == "RagdollAttachment" then
			v:Destroy()
		end
	end
end

local function cancelRagdollThread(character)
	local thread = activeRagdolls[character]
	if thread then
		local status = coroutine.status(thread)
		if status == "suspended" then
			task.cancel(thread)
		end
		activeRagdolls[character] = nil
	end
end

function Ragdoll.Apply(character, duration)
	if not character then return end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum then return end

	cancelRagdollThread(character)

	_G.StateManagerService.SetRagdolled(character, true)
	disableMotors(character)
	hum.PlatformStand = true

	activeRagdolls[character] = task.delay(duration, function()
		activeRagdolls[character] = nil
		Ragdoll.Remove(character)
	end)
end

function Ragdoll.Remove(character)
	if not character then return end
	print(string.format("[Ragdoll] Remove — %s", character.Name))

	cancelRagdollThread(character)

	_G.StateManagerService.SetRagdolled(character, false)
	enableMotors(character)

	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = false
	end
end

function Ragdoll.IsRagdolled(character)
	if not character then return false end
	return character:GetAttribute("IsRagdolled") == true
end

return Ragdoll