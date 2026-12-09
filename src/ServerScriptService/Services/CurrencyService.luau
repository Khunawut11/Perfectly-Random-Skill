-- CurrencyService.lua
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CurrencyService = {}

local VALID_CURRENCIES = { coin = true, gem = true }

-- ── Helpers ───────────────────────────────────────────────────────────────────

local function getProfile(player)
	if _G.ProfileStore then
		return _G.ProfileStore.getProfile(player)
	end
end

local function isValidCurrency(currency)
	return VALID_CURRENCIES[currency] == true
end

-- ── Public API ────────────────────────────────────────────────────────────────

function CurrencyService.Get(player, currency)
	assert(isValidCurrency(currency), "Invalid currency: " .. tostring(currency))

	local profile = getProfile(player)
	if not profile then return nil end

	return profile.Data.currency[currency]
end

function CurrencyService.Set(player, currency, amount)
	assert(isValidCurrency(currency), "Invalid currency: " .. tostring(currency))
	assert(type(amount) == "number" and amount >= 0, "Amount must be a non-negative number.")

	local profile = getProfile(player)
	if not profile then return false end

	profile.Data.currency[currency] = math.floor(amount)
	return true
end

function CurrencyService.Add(player, currency, amount)
	assert(isValidCurrency(currency), "Invalid currency: " .. tostring(currency))
	assert(type(amount) == "number" and amount > 0, "Amount must be a positive number.")

	local profile = getProfile(player)
	if not profile then return false end

	profile.Data.currency[currency] = math.floor(profile.Data.currency[currency] + amount)
	return true
end

function CurrencyService.Subtract(player, currency, amount)
	assert(isValidCurrency(currency), "Invalid currency: " .. tostring(currency))
	assert(type(amount) == "number" and amount > 0, "Amount must be a positive number.")

	local profile = getProfile(player)
	if not profile then return false end

	if profile.Data.currency[currency] < amount then
		return false, "Insufficient funds."
	end

	profile.Data.currency[currency] = math.floor(profile.Data.currency[currency] - amount)
	return true
end

function CurrencyService.Init()
	_G.CurrencyService = CurrencyService
end

return CurrencyService