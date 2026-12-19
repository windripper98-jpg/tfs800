local towns = {
	[7910] = 1, -- Inferno
	[7911] = 2, -- Karmia	
	[7912] = 5, -- Enigma 
	[7913] = 4, -- Premmy 
	[7914] = 6, -- Desert 
	[7915] = 12, -- Jungle 
	[7925] = 7, -- Venore 
	[7917] = 17,  -- Tibora
	[7916] = 16, -- Zahara
	[7918] = 9  -- Frosthaven  
}

function onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local townId = towns[item.actionid]
	if not townId then
		return true
	end

	local town = Town(townId)
	if not town then
		return true
	end

	player:setTown(town)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You are now a citizen of " .. town:getName() .. ".")
	return true
end
