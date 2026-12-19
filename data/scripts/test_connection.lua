-- RevScript: test polaczenia serwer -> klient
-- Wrzuc do: data/scripts/

-- !test -> standardowe okienko FYI z levelem (dziala w kazdym kkliencie)
local testPopup = TalkAction("!test")

function testPopup.onSay(player, words, param)
	player:popupFYI("Test polaczenia OK!\n\nTwoj level: " .. player:getLevel())
	return false
end

testPopup:register()

-- !testop -> wysyla extended opcode 100 do OTClienta (wymaga modulu game_test)
local testOpcode = TalkAction("!testop")

function testOpcode.onSay(player, words, param)
	player:sendExtendedOpcode(100, tostring(player:getLevel()))
	return false
end

testOpcode:register()
