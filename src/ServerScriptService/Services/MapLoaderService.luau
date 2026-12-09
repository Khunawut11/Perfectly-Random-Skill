local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapsFolder = ReplicatedStorage:WaitForChild("Maps")

local MapLoaderService = {}
local currentMap = nil

function MapLoaderService.LoadRandom()
	-- เคลียร์แมพเก่าทิ้งก่อน (ถ้ามี)
	if currentMap and currentMap.Parent then
		currentMap:Destroy()
		currentMap = nil
	end

	local maps = MapsFolder:GetChildren()
	if #maps == 0 then
		warn("[MapLoaderService] No maps found in ReplicatedStorage.Maps")
		return nil
	end

	local chosen = maps[math.random(#maps)]
	local cloned = chosen:Clone()

	-- ตั้งชื่อให้ชัดเจนว่าเป็นแมพที่กำลังใช้งานอยู่ (ช่วยให้ดูใน Explorer ง่ายขึ้น)
	cloned.Name = "CurrentMap_" .. chosen.Name
	cloned.Parent = workspace
	currentMap = cloned

	return cloned
end

function MapLoaderService.GetSpawnPoints(map)
	local folder = map:FindFirstChild("Spawnpoints", true)
	if not folder then
		warn("[MapLoaderService] Spawnpoints folder not found in: " .. map.Name)
		return {}
	end

	local validPoints = {}
	-- [FIX]: กรองเอาเฉพาะชิ้นส่วนที่มี CFrame (BasePart) เท่านั้น ป้องกัน Error วาร์ปผู้เล่นไม่ได้
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("BasePart") or child:IsA("SpawnLocation") then
			table.insert(validPoints, child)
		end
	end

	if #validPoints == 0 then
		warn("[MapLoaderService] No valid spawn parts found inside Spawnpoints folder of: " .. map.Name)
	end

	return validPoints
end

function MapLoaderService.Unload()
	if currentMap and currentMap.Parent then
		currentMap:Destroy()
	end
	currentMap = nil
end

function MapLoaderService.GetCurrent()
	return currentMap
end

-- ระบบ Loader จะเรียกใช้ฟังก์ชันนี้
function MapLoaderService.Init()
	_G.MapLoaderService = MapLoaderService
end

return MapLoaderService