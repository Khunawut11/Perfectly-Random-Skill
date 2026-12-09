return {
	onProfileLoaded = function(player: Player, profile)
		for passId, owned in pairs(profile.Data.purchases.ownedGamepasses) do
			if owned then
				player:SetAttribute(passId, true)
			end
		end
	end,
}