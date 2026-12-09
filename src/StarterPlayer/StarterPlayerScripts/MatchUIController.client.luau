local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local timeUi = playerGui:WaitForChild("TIME")
local timerLabel = timeUi:WaitForChild("TIME GAME")
local playerRemainLabel = timeUi:WaitForChild("PLAYER REMAIN")

local gsFolder = workspace:WaitForChild("Gamestate")
local stateValue = gsFolder:WaitForChild("State")
local timerValue = gsFolder:WaitForChild("Timer")
local aliveCountValue = gsFolder:WaitForChild("AliveCount")

local function formatTime(seconds)
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	return string.format("%02d:%02d", m, s)
end

local function updateUI()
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

stateValue.Changed:Connect(updateUI)
timerValue.Changed:Connect(updateUI)
aliveCountValue.Changed:Connect(updateUI)

_G.MatchUIController = {
	UpdateForcefully = function() updateUI() end,
	SetVisibility = function(isVisible) timeUi.Enabled = isVisible end
}

updateUI()