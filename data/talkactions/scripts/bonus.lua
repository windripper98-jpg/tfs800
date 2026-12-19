-- /bonus playerName, bonusName, value   -> adds value to a permanent bonus
-- /bonus playerName, bonusName, =value  -> sets the bonus to value
-- /bonus playerName, list               -> shows current permanent bonuses
-- /bonus playerName, clear              -> removes all permanent bonuses
-- bonusName = constant name without PLAYERBONUS_ prefix, e.g. maxmana, damage_all, absorb_fire, speed

local bonusNames
local function getBonusNames()
	if not bonusNames then
		bonusNames = {}
		for name, id in pairs(_G) do
			if type(name) == "string" and name:sub(1, 12) == "PLAYERBONUS_" then
				bonusNames[name:sub(13):lower()] = id
			end
		end
	end
	return bonusNames
end

function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end

	if player:getAccountType() < ACCOUNT_TYPE_GOD then
		return false
	end

	local split = param:splitTrimmed(",")
	if not split[2] then
		player:sendCancelMessage("Usage: /bonus player, bonus, value | list | clear")
		return false
	end

	local target = Player(split[1])
	if not target then
		player:sendCancelMessage("A player with that name is not online.")
		return false
	end

	local action = split[2]:lower()
	if action == "list" then
		local names = getBonusNames()
		local lines = {}
		for name, id in pairs(names) do
			local value = target:getPermanentBonus(id)
			if value ~= 0 then
				lines[#lines + 1] = name .. " = " .. value
			end
		end
		table.sort(lines)
		player:sendTextMessage(MESSAGE_INFO_DESCR, #lines > 0 and table.concat(lines, "\n") or "No permanent bonuses.")
		return false
	end

	if action == "clear" then
		target:clearPermanentBonuses()
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Permanent bonuses cleared.")
		return false
	end

	local id = getBonusNames()[action]
	if not id then
		player:sendCancelMessage("Unknown bonus name.")
		return false
	end

	local valueText = split[3] or "1"
	local isSet = valueText:sub(1, 1) == "="
	local value = tonumber(isSet and valueText:sub(2) or valueText)
	if not value then
		player:sendCancelMessage("Invalid value.")
		return false
	end

	if isSet then
		target:setPermanentBonus(id, value)
	else
		target:addPermanentBonus(id, value)
	end

	player:sendTextMessage(MESSAGE_INFO_DESCR, action .. " is now " .. target:getPermanentBonus(id) .. ".")
	return false
end
