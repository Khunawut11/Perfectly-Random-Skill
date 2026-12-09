local ServicesFolder = script.Parent:WaitForChild("Services")
print("--- [System] Starting Service Loader ---")
local services = {}
for _, moduleScript in ipairs(ServicesFolder:GetChildren()) do
	if moduleScript:IsA("ModuleScript") then
		local success, service = pcall(function()
			return require(moduleScript)
		end)
		if success then
			table.insert(services, {Name = moduleScript.Name, Module = service})
		else
			warn("[Loader] Failed to require service: " .. moduleScript.Name .. " | Error: " .. tostring(service))
		end
	end
end
table.sort(services, function(a, b)
	return a.Name < b.Name
end)
for _, serviceData in ipairs(services) do
	if serviceData.Module.Init then
		local success, err = pcall(function()
			serviceData.Module.Init()
		end)
		if not success then
			warn("[Loader] Error initializing: " .. serviceData.Name .. " | " .. tostring(err))
		end
	end
end
print("--- [System] All Services Loaded ---")