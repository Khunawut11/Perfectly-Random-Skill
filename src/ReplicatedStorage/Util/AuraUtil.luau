local AuraUtil = {}

-- ฟังก์ชันช่วยหาว่า Part ไหนในตัวละครที่เป็นเจ้าของ Particle นี้
local function getTargetBodyPart(item, character)
	local current = item.Parent
	while current and current ~= game do
		-- ถ้าเจอ Attachment ให้หยุดแล้วบอกว่า "ฉันจะเอา Attachment นี้ไปนะ"
		if current:IsA("Attachment") then
			return current, "Attachment"
		end
		-- ถ้าเจอ Part ที่ชื่อตรงกับในตัวละคร
		if current:IsA("BasePart") and character:FindFirstChild(current.Name) then
			return character:FindFirstChild(current.Name), "Part"
		end
		current = current.Parent
	end
	return nil
end

function AuraUtil.Apply(sourceModel, character)
	local clonedObjects = {} -- กันการโคลน Attachment ซ้ำ

	for _, item in ipairs(sourceModel:GetDescendants()) do
		if item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
			local target, targetType = getTargetBodyPart(item, character)

			if target then
				if targetType == "Attachment" then
					-- แบบที่ 1: อยู่ใต้ Attachment (ยกไปทั้งยวง)
					if not clonedObjects[target] then
						local atcClone = target:Clone()
						-- หาว่า Attachment เดิมมันเคยอยู่ Part ชื่ออะไร แล้วไปแปะที่ Part ชื่อเดียวกันในตัวละคร
						local bodyPartName = target.Parent.Name
						local realBodyPart = character:FindFirstChild(bodyPartName)

						if realBodyPart then
							atcClone.Parent = realBodyPart
							clonedObjects[target] = atcClone
						end
					end
				elseif targetType == "Part" then
					-- แบบที่ 2: อยู่ใต้ Part ตรงๆ (โคลนแค่ตัว Particle)
					local particleClone = item:Clone()
					particleClone.Parent = target
				end
			end
		end
	end
end

return AuraUtil