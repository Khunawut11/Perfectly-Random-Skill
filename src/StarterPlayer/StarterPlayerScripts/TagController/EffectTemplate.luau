-- EffectTemplate.lua
-- Copy ไฟล์นี้แล้วเปลี่ยนชื่อเป็น Effect ที่ต้องการ
-- เช่น: BounceEffect.lua, PulseEffect.lua, etc.

local TweenService = game:GetService("TweenService")

-- ========================================
-- 1. เปลี่ยนชื่อตรงนี้
-- ========================================
local EffectTemplate = {}
EffectTemplate.Tag = "UITemplate" -- ⚠️ เปลี่ยนชื่อ Tag ตรงนี้

-- ========================================
-- 2. Config ของ Effect
-- ========================================
local CONFIG = {
	-- ใส่ค่า config ตรงนี้
	-- เช่น: duration = 0.3, scale = 1.2, etc.
}

-- ========================================
-- 3. Helper Functions (ถ้ามี)
-- ========================================
local function HelperFunction()
	-- ใส่ function ช่วยเหลือตรงนี้
end

-- ========================================
-- 4. Main Apply Function (ต้องมี!)
-- ========================================
function EffectTemplate.Apply(guiObject: GuiObject)
	-- ✅ ตรวจสอบว่าเป็น GUI object ที่ถูกต้อง
	if not guiObject:IsA("GuiObject") then
		warn(`[{EffectTemplate.Tag}] Invalid object type: {guiObject.ClassName}`)
		return
	end

	-- ✅ อ่าน Attributes (ถ้ามี)
	local customValue = guiObject:GetAttribute("CustomValue")

	-- ✅ เขียน Logic ของ Effect ตรงนี้
	-- ตัวอย่าง: Hover effect
	guiObject.MouseEnter:Connect(function()
		-- Do something
		print(`{EffectTemplate.Tag} triggered on {guiObject.Name}`)
	end)

	guiObject.MouseLeave:Connect(function()
		-- Revert
	end)

	-- ✅ หรือ Click effect
	if guiObject:IsA("TextButton") or guiObject:IsA("ImageButton") then
		guiObject.MouseButton1Click:Connect(function()
			-- Do something
		end)
	end
end

-- ========================================
-- 5. Public Functions (Optional)
-- ========================================
function EffectTemplate.SetConfig(key: string, value: any)
	if CONFIG[key] ~= nil then
		CONFIG[key] = value
	else
		warn(`[{EffectTemplate.Tag}] Invalid config key: {key}`)
	end
end

function EffectTemplate.GetConfig()
	return CONFIG
end

-- ========================================
-- 6. Return Module
-- ========================================
return EffectTemplate