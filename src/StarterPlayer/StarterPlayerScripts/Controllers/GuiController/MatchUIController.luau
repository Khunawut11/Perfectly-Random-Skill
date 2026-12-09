local Players = game:GetService("Players")

local MatchUIController = {}

-- ประกาศตัวแปรของ UI ไว้ด้านบนสุด เพื่อให้ฟังก์ชันมองเห็นได้
local timeUi, timerLabel, playerRemainLabel
local gsFolder, stateValue, timerValue, aliveCountValue

local function formatTime(seconds)
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	return string.format("%02d:%02d", m, s)
end

local function updateUI()
	if not stateValue then return end -- ป้องกัน Error ตอนที่กดยังไม่โหลด

	local currentState = stateValue.Value
	local currentTime = timerValue.Value
	local currentAlive = aliveCountValue.Value

	playerRemainLabel.Visible = (currentState == "InMatch")

	if currentState == "Idle" then
		timerLabel.Text = "WAITING FOR PLAYERS"
	elseif currentState == "Intermission" then
		timerLabel.Text = "STARTING IN: " .. formatTime(currentTime)
	elseif currentState == "LoadMap" then
		timerLabel.Text = "LOADING MAP..."
	elseif currentState == "InMatch" then
		timerLabel.Text = "TIME REMAINING: " .. formatTime(currentTime)
		playerRemainLabel.Text = "PLAYERS ALIVE: " .. tostring(currentAlive)
	elseif currentState == "EndMatch" then
		timerLabel.Text = "MATCH ENDED"
	end
end

-- ฟังก์ชันสาธารณะ
function MatchUIController.UpdateForcefully()
	updateUI()
end

function MatchUIController.SetVisibility(isVisible)
	if timeUi then
		timeUi.Enabled = isVisible
	end
end

-- ระบบ Loader ฝั่ง Client จะเรียกใช้ฟังก์ชันนี้
function MatchUIController.Init()
	_G.MatchUIController = MatchUIController

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	timeUi = playerGui:WaitForChild("TIME")
	timerLabel = timeUi:WaitForChild("TIME GAME")
	playerRemainLabel = timeUi:WaitForChild("PLAYER REMAIN")

	gsFolder = workspace:WaitForChild("Gamestate")
	stateValue = gsFolder:WaitForChild("State")
	timerValue = gsFolder:WaitForChild("Timer")
	aliveCountValue = gsFolder:WaitForChild("AliveCount")

	stateValue.Changed:Connect(updateUI)
	timerValue.Changed:Connect(updateUI)
	aliveCountValue.Changed:Connect(updateUI)

	updateUI()
end

return MatchUIController