local Knockback = {}

local DEFAULT_FORCE = 50
local DEFAULT_DURATION = 0.3

function Knockback.DirectionFrom(originCF, victimHRP)
	local origin = originCF.Position
	local target = victimHRP.Position
	return (target - origin).Unit
end

function Knockback.DirectionUp()
	return Vector3.new(0, 1, 0)
end

function Knockback.DirectionCustom(vec)
	return vec.Unit
end

function Knockback.DirectionFromWithLift(originCF, victimHRP, liftRatio)
	liftRatio = liftRatio or 0.5
	local flat = Knockback.DirectionFrom(originCF, victimHRP)
	local dir = Vector3.new(flat.X, liftRatio, flat.Z)
	return dir.Unit
end

function Knockback.Apply(victimCharacter, options)
	if not victimCharacter then return end

	local hrp = victimCharacter:FindFirstChild("HumanoidRootPart")
	local hum = victimCharacter:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end
	if hum.Health <= 0 then return end

	local direction = options.direction or Vector3.new(0, 0, -1)
	local force = options.force or DEFAULT_FORCE
	local duration = options.duration or DEFAULT_DURATION

	local existingLV = hrp:FindFirstChild("KnockbackLV")
	if existingLV then existingLV:Destroy() end
	local existingAtt = hrp:FindFirstChild("KnockbackAttachment")
	if existingAtt then existingAtt:Destroy() end

	local attachment = Instance.new("Attachment")
	attachment.Name = "KnockbackAttachment"
	attachment.Parent = hrp

	local lv = Instance.new("LinearVelocity")
	lv.Name = "KnockbackLV"
	lv.Attachment0 = attachment
	lv.MaxForce = 1e5
	lv.VectorVelocity = direction * force
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = hrp

	task.delay(duration, function()
		if lv and lv.Parent then
			lv:Destroy()
		end
		if attachment and attachment.Parent then
			attachment:Destroy()
		end
	end)
end

return Knockback