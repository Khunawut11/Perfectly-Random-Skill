local Players = game:GetService("Players")
local UIManagerController = {}

local _activeUiName = nil
local _registeredUis = {}
local _isPlayerInMatch = false

-- เพิ่มพารามิเตอร์ buttonRef เข้ามา
function UIManagerController.Register(uiName, openFunc, closeFunc, buttonRef)
	_registeredUis[uiName] = {
		Open = openFunc,
		Close = closeFunc,
		Button = buttonRef
	}

	-- อัปเดตสถานะปุ่มทันทีที่ถูกลงทะเบียน เผื่อว่าโหลด UI ตอนเกมเริ่มไปแล้ว
	if buttonRef and buttonRef.Parent then
		buttonRef.Parent.Visible = not _isPlayerInMatch
	end
end

function UIManagerController.Open(uiName)
	if _activeUiName and _activeUiName ~= uiName then
		if _registeredUis[_activeUiName] and _registeredUis[_activeUiName].Close then
			_registeredUis[_activeUiName].Close()
		end
	end

	_activeUiName = uiName
	if _registeredUis[uiName] and _registeredUis[uiName].Open then
		_registeredUis[uiName].Open()
	end
end

function UIManagerController.Toggle(uiName)
	if _activeUiName == uiName then
		UIManagerController.CloseCurrent()
	else
		UIManagerController.Open(uiName)
	end
end

function UIManagerController.CloseCurrent()
	if _activeUiName and _registeredUis[_activeUiName] then
		if _registeredUis[_activeUiName].Close then
			_registeredUis[_activeUiName].Close()
		end
		_activeUiName = nil
	end
end

-- ฟังก์ชันจัดการตอนผู้เล่นเข้า/ออกแมตช์
local function onPlayingStateChanged()
	_isPlayerInMatch = Players.LocalPlayer:GetAttribute("IsPlaying") or false

	-- ถ้าผู้เล่นเข้าแมตช์ ให้บังคับปิด UI ที่เปิดค้างไว้อยู่ทันที
	if _isPlayerInMatch then
		UIManagerController.CloseCurrent()
	end

	-- วนลูปซ่อน/โชว์ ปุ่มของทุก UI ที่ลงทะเบียนไว้
	for _, uiData in pairs(_registeredUis) do
		if uiData.Button and uiData.Button.Parent then
			uiData.Button.Parent.Visible = not _isPlayerInMatch
		end
	end
end

function UIManagerController.Init()
	_G.UIManagerController = UIManagerController

	-- ดักฟัง Attribute จากที่เดียว
	Players.LocalPlayer:GetAttributeChangedSignal("IsPlaying"):Connect(onPlayingStateChanged)
	onPlayingStateChanged() -- เช็คสถานะตอนเริ่ม
end

-- ทริค: ยังคงต้องประกาศตรงนี้ไว้อยู่ครับ เพราะไฟล์ Shop/Skin อาจจะถูก Require 
-- และพยายามเรียกใช้ Register ก่อนที่ Loader จะเรียก Init ของ UIManager
--_G.UIManagerController = UIManagerController

return UIManagerController