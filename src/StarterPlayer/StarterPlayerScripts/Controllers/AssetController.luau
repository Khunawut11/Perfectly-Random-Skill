local ContentProvider = game:GetService("ContentProvider")

local AssetController = {}
-- เปลี่ยน Cache ให้เก็บเป็นตาราง 2 ชั้น: [animator] = { [assetId] = track }
local animationCache = {} 

function AssetController.PreloadAssets(assetsArray, onComplete)
	task.spawn(function()
		ContentProvider:PreloadAsync(assetsArray)
		if onComplete then
			onComplete()
		end
	end)
end

-- ลบ SetAnimator ทิ้งไปได้เลย ไม่จำเป็นต้องใช้แล้ว
-- ให้ส่ง animator เข้ามาตอนจะโหลดแอนิเมชันแทน
function AssetController.GetAnimationTrack(animator, animAsset)
	if not animator or not animAsset or not animAsset:IsA("Animation") then return nil end

	local assetId = animAsset.AnimationId

	-- 1. ถ้ายังไม่เคยมี Cache ของ Animator ตัวนี้ ให้สร้างใหม่
	if not animationCache[animator] then
		animationCache[animator] = {}

		-- [ระบบกัน Memory Leak] เมื่อตัวละครตาย/Animator หายไป ให้ล้าง Cache ทิ้งอัตโนมัติ
		animator.Destroying:Connect(function()
			animationCache[animator] = nil
		end)
	end

	-- 2. ถ้าโหลด Track นี้ไว้แล้ว ให้ดึงของเก่ามาใช้ (ลดการแลค)
	if animationCache[animator][assetId] then
		return animationCache[animator][assetId]
	end

	-- 3. ถ้ายังไม่เคยโหลด ให้โหลดใหม่แล้วเก็บลง Cache
	local track = animator:LoadAnimation(animAsset)
	animationCache[animator][assetId] = track

	return track
end

function AssetController.Init()
	_G.AssetController = AssetController
end

return AssetController