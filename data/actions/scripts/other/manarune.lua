-- Mana Rune - by Killavus. --
-- Edited by Brozdoo --
-- Port na TFS 1.x (data/actions/scripts, rejestracja w actions.xml), zachowanie 1:1 ze starym evo 078 --

-- Exhausted Settings --
local exhausted_seconds = 2 -- How many seconds manarune will be unavailible to use. --
local exhausted_storagevalue = 8000 -- Storage Value to store exhaust. It MUST be unused! --
-- Exhausted Settings END --

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local level = player:getLevel()
	local mlevel = player:getMagicLevel()

	-- Mana Formula Settings --
	-- You can use "level" and "mlevel" --
	local mana_minimum = (level * 2.3) + (mlevel * 4.7) - 50
	local mana_maximum = (level * 2.5) + (mlevel * 5.1)
	-- Mana Formula Settings END --
	local mana_add = math.random(math.floor(mana_minimum), math.floor(mana_maximum))

	-- pozycja efektu: pozycja runy, a gdy lezy w plecaku/ekwipunku (x == 65535) - pozycja gracza
	local effectPos = fromPosition
	if not effectPos or effectPos.x == 65535 then
		effectPos = player:getPosition()
	end

	local charges = item:getSubType()

	-- We check the charges. --
	if charges > 1 then
		-- Exhausted check. --
		if os.time() >= player:getStorageValue(exhausted_storagevalue) then
			-- Entity is player? --
			if target and target.isPlayer and target:isPlayer() then
				item:transform(item:getId(), charges - 1)
				effectPos:sendMagicEffect(CONST_ME_LOSEENERGY)
				target:addMana(mana_add)
				player:setStorageValue(exhausted_storagevalue, os.time() + exhausted_seconds)
				-- Check if it's the first time the rune is used (StorageValue is -1) --
				local runeUses = player:getStorageValue(2270)
				if runeUses == -1 then
					player:setStorageValue(2270, 1) -- First use sets it to 1
				else
					player:setStorageValue(2270, runeUses + 1) -- Subsequent uses increment by 1
				end
			else
				effectPos:sendMagicEffect(CONST_ME_POFF)
				player:sendCancelMessage("You cannot use that object.")
			end
		else
			effectPos:sendMagicEffect(CONST_ME_POFF)
			player:sendCancelMessage("You are exhausted.")
		end
	else
		if charges == 1 then
			-- Exhausted check. --
			if os.time() >= player:getStorageValue(exhausted_storagevalue) then
				-- Entity is player? --
				if target and target.isPlayer and target:isPlayer() then
					effectPos:sendMagicEffect(CONST_ME_LOSEENERGY)
					target:addMana(mana_add)
					player:setStorageValue(exhausted_storagevalue, os.time() + exhausted_seconds)
					item:remove(1)
				else
					effectPos:sendMagicEffect(CONST_ME_POFF)
					player:sendCancelMessage("You cannot use that object.")
				end
			else
				effectPos:sendMagicEffect(CONST_ME_POFF)
				player:sendCancelMessage("You are exhausted.")
			end
		end
	end

	return true
end