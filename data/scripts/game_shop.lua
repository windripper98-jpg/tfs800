-- GAME SHOP - serwer pod modul OTClient "game_shop" (OTCv8, extended JSON opcode 201)
-- TFS 1.5 downgrade 8.0 | wrzuc do: data/scripts/
--
-- Punkty ("Points") sa przypisane do KONTA (tabela shop_points), historia zakupow
-- w tabeli shop_history. Tabele tworza sie same przy starcie serwera.
-- Komendy GM/GOD: /addpoints nick, ilosc

------------------------------------------------------------------------------
-- KONFIGURACJA
------------------------------------------------------------------------------
local CONFIG = {
	opcode = 201,        -- musi byc takie samo jak SHOP_EXTENTED_OPCODE w shop.lua klienta
	startPoints = 100,   -- punkty na start dla nowego konta (do testow, ustaw 0 na produkcji)
	historyLimit = 20,
	buyUrl = "",         -- np. "https://twojastrona.pl/buy" - pokaze przycisk "Buy points" (puste = ukryty)
}

-- Kategorie i oferty. Kazda oferta musi miec UNIKALNE id (liczba).
-- type = "item" -> item (id itemu), count (ilosc)
local CATEGORIES = {
	{
		name = "Armorsssssssssss",
		type = "item", item = 2470, count = 1, -- ikona kategorii
		offers = {
			{id = 1, type = "item", item = 2470, count = 1, title = "Golden Legs",  cost = 30, description = "Golden Legs (arm 9)."},
			{id = 2, type = "item", item = 2520, count = 1, title = "Demon Shield", cost = 50, description = "Demon Shield (def 35)."},
		}
	},
	{
		name = "Other",
		type = "item", item = 2160, count = 1,
		offers = {
			{id = 3, type = "item", item = 2160, count = 5, title = "5x Crystal Coin", cost = 20, description = "Piec Crystal Coinow (50 000 gp)."},
		}
	},
}

------------------------------------------------------------------------------
-- JSON (rxi/json.lua, licencja MIT) - wbudowany, zeby nie zalezec od libki serwera
------------------------------------------------------------------------------
local json = (function()
--
-- json.lua
--
-- Copyright (c) 2020 rxi
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy of
-- this software and associated documentation files (the "Software"), to deal in
-- the Software without restriction, including without limitation the rights to
-- use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies
-- of the Software, and to permit persons to whom the Software is furnished to do
-- so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.
--

local json = { _version = "0.1.2" }

-------------------------------------------------------------------------------
-- Encode
-------------------------------------------------------------------------------

local encode

local escape_char_map = {
  [ "\\" ] = "\\",
  [ "\"" ] = "\"",
  [ "\b" ] = "b",
  [ "\f" ] = "f",
  [ "\n" ] = "n",
  [ "\r" ] = "r",
  [ "\t" ] = "t",
}

local escape_char_map_inv = { [ "/" ] = "/" }
for k, v in pairs(escape_char_map) do
  escape_char_map_inv[v] = k
end


local function escape_char(c)
  return "\\" .. (escape_char_map[c] or string.format("u%04x", c:byte()))
end


local function encode_nil(val)
  return "null"
end


local function encode_table(val, stack)
  local res = {}
  stack = stack or {}

  -- Circular reference?
  if stack[val] then error("circular reference") end

  stack[val] = true

  if rawget(val, 1) ~= nil or next(val) == nil then
    -- Treat as array -- check keys are valid and it is not sparse
    local n = 0
    for k in pairs(val) do
      if type(k) ~= "number" then
        error("invalid table: mixed or invalid key types")
      end
      n = n + 1
    end
    if n ~= #val then
      error("invalid table: sparse array")
    end
    -- Encode
    for i, v in ipairs(val) do
      table.insert(res, encode(v, stack))
    end
    stack[val] = nil
    return "[" .. table.concat(res, ",") .. "]"

  else
    -- Treat as an object
    for k, v in pairs(val) do
      if type(k) ~= "string" then
        error("invalid table: mixed or invalid key types")
      end
      table.insert(res, encode(k, stack) .. ":" .. encode(v, stack))
    end
    stack[val] = nil
    return "{" .. table.concat(res, ",") .. "}"
  end
end


local function encode_string(val)
  return '"' .. val:gsub('[%z\1-\31\\"]', escape_char) .. '"'
end


local function encode_number(val)
  -- Check for NaN, -inf and inf
  if val ~= val or val <= -math.huge or val >= math.huge then
    error("unexpected number value '" .. tostring(val) .. "'")
  end
  return string.format("%.14g", val)
end


local type_func_map = {
  [ "nil"     ] = encode_nil,
  [ "table"   ] = encode_table,
  [ "string"  ] = encode_string,
  [ "number"  ] = encode_number,
  [ "boolean" ] = tostring,
}


encode = function(val, stack)
  local t = type(val)
  local f = type_func_map[t]
  if f then
    return f(val, stack)
  end
  error("unexpected type '" .. t .. "'")
end


function json.encode(val)
  return ( encode(val) )
end


-------------------------------------------------------------------------------
-- Decode
-------------------------------------------------------------------------------

local parse

local function create_set(...)
  local res = {}
  for i = 1, select("#", ...) do
    res[ select(i, ...) ] = true
  end
  return res
end

local space_chars   = create_set(" ", "\t", "\r", "\n")
local delim_chars   = create_set(" ", "\t", "\r", "\n", "]", "}", ",")
local escape_chars  = create_set("\\", "/", '"', "b", "f", "n", "r", "t", "u")
local literals      = create_set("true", "false", "null")

local literal_map = {
  [ "true"  ] = true,
  [ "false" ] = false,
  [ "null"  ] = nil,
}


local function next_char(str, idx, set, negate)
  for i = idx, #str do
    if set[str:sub(i, i)] ~= negate then
      return i
    end
  end
  return #str + 1
end


local function decode_error(str, idx, msg)
  local line_count = 1
  local col_count = 1
  for i = 1, idx - 1 do
    col_count = col_count + 1
    if str:sub(i, i) == "\n" then
      line_count = line_count + 1
      col_count = 1
    end
  end
  error( string.format("%s at line %d col %d", msg, line_count, col_count) )
end


local function codepoint_to_utf8(n)
  -- http://scripts.sil.org/cms/scripts/page.php?site_id=nrsi&id=iws-appendixa
  local f = math.floor
  if n <= 0x7f then
    return string.char(n)
  elseif n <= 0x7ff then
    return string.char(f(n / 64) + 192, n % 64 + 128)
  elseif n <= 0xffff then
    return string.char(f(n / 4096) + 224, f(n % 4096 / 64) + 128, n % 64 + 128)
  elseif n <= 0x10ffff then
    return string.char(f(n / 262144) + 240, f(n % 262144 / 4096) + 128,
                       f(n % 4096 / 64) + 128, n % 64 + 128)
  end
  error( string.format("invalid unicode codepoint '%x'", n) )
end


local function parse_unicode_escape(s)
  local n1 = tonumber( s:sub(1, 4),  16 )
  local n2 = tonumber( s:sub(7, 10), 16 )
   -- Surrogate pair?
  if n2 then
    return codepoint_to_utf8((n1 - 0xd800) * 0x400 + (n2 - 0xdc00) + 0x10000)
  else
    return codepoint_to_utf8(n1)
  end
end


local function parse_string(str, i)
  local res = ""
  local j = i + 1
  local k = j

  while j <= #str do
    local x = str:byte(j)

    if x < 32 then
      decode_error(str, j, "control character in string")

    elseif x == 92 then -- `\`: Escape
      res = res .. str:sub(k, j - 1)
      j = j + 1
      local c = str:sub(j, j)
      if c == "u" then
        local hex = str:match("^[dD][89aAbB]%x%x\\u%x%x%x%x", j + 1)
                 or str:match("^%x%x%x%x", j + 1)
                 or decode_error(str, j - 1, "invalid unicode escape in string")
        res = res .. parse_unicode_escape(hex)
        j = j + #hex
      else
        if not escape_chars[c] then
          decode_error(str, j - 1, "invalid escape char '" .. c .. "' in string")
        end
        res = res .. escape_char_map_inv[c]
      end
      k = j + 1

    elseif x == 34 then -- `"`: End of string
      res = res .. str:sub(k, j - 1)
      return res, j + 1
    end

    j = j + 1
  end

  decode_error(str, i, "expected closing quote for string")
end


local function parse_number(str, i)
  local x = next_char(str, i, delim_chars)
  local s = str:sub(i, x - 1)
  local n = tonumber(s)
  if not n then
    decode_error(str, i, "invalid number '" .. s .. "'")
  end
  return n, x
end


local function parse_literal(str, i)
  local x = next_char(str, i, delim_chars)
  local word = str:sub(i, x - 1)
  if not literals[word] then
    decode_error(str, i, "invalid literal '" .. word .. "'")
  end
  return literal_map[word], x
end


local function parse_array(str, i)
  local res = {}
  local n = 1
  i = i + 1
  while 1 do
    local x
    i = next_char(str, i, space_chars, true)
    -- Empty / end of array?
    if str:sub(i, i) == "]" then
      i = i + 1
      break
    end
    -- Read token
    x, i = parse(str, i)
    res[n] = x
    n = n + 1
    -- Next token
    i = next_char(str, i, space_chars, true)
    local chr = str:sub(i, i)
    i = i + 1
    if chr == "]" then break end
    if chr ~= "," then decode_error(str, i, "expected ']' or ','") end
  end
  return res, i
end


local function parse_object(str, i)
  local res = {}
  i = i + 1
  while 1 do
    local key, val
    i = next_char(str, i, space_chars, true)
    -- Empty / end of object?
    if str:sub(i, i) == "}" then
      i = i + 1
      break
    end
    -- Read key
    if str:sub(i, i) ~= '"' then
      decode_error(str, i, "expected string for key")
    end
    key, i = parse(str, i)
    -- Read ':' delimiter
    i = next_char(str, i, space_chars, true)
    if str:sub(i, i) ~= ":" then
      decode_error(str, i, "expected ':' after key")
    end
    i = next_char(str, i + 1, space_chars, true)
    -- Read value
    val, i = parse(str, i)
    -- Set
    res[key] = val
    -- Next token
    i = next_char(str, i, space_chars, true)
    local chr = str:sub(i, i)
    i = i + 1
    if chr == "}" then break end
    if chr ~= "," then decode_error(str, i, "expected '}' or ','") end
  end
  return res, i
end


local char_func_map = {
  [ '"' ] = parse_string,
  [ "0" ] = parse_number,
  [ "1" ] = parse_number,
  [ "2" ] = parse_number,
  [ "3" ] = parse_number,
  [ "4" ] = parse_number,
  [ "5" ] = parse_number,
  [ "6" ] = parse_number,
  [ "7" ] = parse_number,
  [ "8" ] = parse_number,
  [ "9" ] = parse_number,
  [ "-" ] = parse_number,
  [ "t" ] = parse_literal,
  [ "f" ] = parse_literal,
  [ "n" ] = parse_literal,
  [ "[" ] = parse_array,
  [ "{" ] = parse_object,
}


parse = function(str, idx)
  local chr = str:sub(idx, idx)
  local f = char_func_map[chr]
  if f then
    return f(str, idx)
  end
  decode_error(str, idx, "unexpected character '" .. chr .. "'")
end


function json.decode(str)
  if type(str) ~= "string" then
    error("expected argument of type string, got " .. type(str))
  end
  local res, idx = parse(str, next_char(str, 1, space_chars, true))
  idx = next_char(str, idx, space_chars, true)
  if idx <= #str then
    decode_error(str, idx, "trailing garbage")
  end
  return res
end


return json
end)()

------------------------------------------------------------------------------
-- BAZA DANYCH
------------------------------------------------------------------------------
db.query([[CREATE TABLE IF NOT EXISTS `shop_points` (
	`account_id` INT UNSIGNED NOT NULL,
	`points` INT NOT NULL DEFAULT 0,
	PRIMARY KEY (`account_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8]])

db.query([[CREATE TABLE IF NOT EXISTS `shop_history` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`account_id` INT UNSIGNED NOT NULL,
	`player_id` INT UNSIGNED NOT NULL,
	`offer_id` INT NOT NULL,
	`title` VARCHAR(255) NOT NULL,
	`cost` INT NOT NULL,
	`item` INT NOT NULL,
	`count` INT NOT NULL,
	`date` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`id`),
	KEY `account_id` (`account_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8]])

local function getPoints(accountId)
	local resultId = db.storeQuery("SELECT `points` FROM `shop_points` WHERE `account_id` = " .. accountId)
	if resultId then
		local points = result.getNumber(resultId, "points")
		result.free(resultId)
		return points
	end

	db.query("INSERT INTO `shop_points` (`account_id`, `points`) VALUES (" .. accountId .. ", " .. CONFIG.startPoints .. ")")
	return CONFIG.startPoints
end

local function addPoints(accountId, amount)
	getPoints(accountId) -- upewnia sie ze wiersz istnieje
	db.query("UPDATE `shop_points` SET `points` = `points` + (" .. amount .. ") WHERE `account_id` = " .. accountId)
end

------------------------------------------------------------------------------
-- WYSYLANIE DO KLIENTA
------------------------------------------------------------------------------
local function status(player)
	local s = {points = getPoints(player:getAccountId())}
	if CONFIG.buyUrl ~= "" then
		s.buyUrl = CONFIG.buyUrl
	end
	return s
end

local function send(player, action, data, st)
	local payload = {action = action, data = data}
	if st then
		payload.status = st
	end
	player:sendExtendedOpcode(CONFIG.opcode, json.encode(payload))
end

local function sendMessage(player, title, msg)
	send(player, "message", {title = title, msg = msg}, status(player))
end

-- server ID -> client ID (klient rysuje itemy po client ID, serwer uzywa server ID)
local function clientId(serverId)
	local cid = ItemType(serverId):getClientId()
	if cid and cid > 0 then
		return cid
	end
	return serverId -- fallback, gdyby nie bylo mapowania
end

-- kopia CATEGORIES z client ID, budowana przy pierwszym uzyciu (CATEGORIES zostaje z server ID dla buy())
local clientCategories = nil
local function getClientCategories()
	if clientCategories then
		return clientCategories
	end
	clientCategories = {}
	for i, category in ipairs(CATEGORIES) do
		local c = {}
		for k, v in pairs(category) do c[k] = v end
		if c.type == "item" then c.item = clientId(c.item) end
		c.offers = {}
		for j, offer in ipairs(category.offers) do
			local o = {}
			for k, v in pairs(offer) do o[k] = v end
			if o.type == "item" then o.item = clientId(o.item) end
			c.offers[j] = o
		end
		clientCategories[i] = c
	end
	return clientCategories
end

local function sendCategories(player)
	send(player, "categories", getClientCategories(), status(player))
end

local function sendHistory(player)
	local list = {}
	local resultId = db.storeQuery(string.format(
		"SELECT `offer_id`, `title`, `cost`, `item`, `count`, `date` FROM `shop_history` WHERE `account_id` = %d ORDER BY `id` DESC LIMIT %d",
		player:getAccountId(), CONFIG.historyLimit))

	if resultId then
		repeat
			list[#list + 1] = {
				id = result.getNumber(resultId, "offer_id"),
				type = "item",
				item = clientId(result.getNumber(resultId, "item")),
				count = result.getNumber(resultId, "count"),
				title = result.getString(resultId, "title"),
				cost = result.getNumber(resultId, "cost"),
				description = "Kupiono: " .. os.date("%Y-%m-%d %H:%M", result.getNumber(resultId, "date"))
			}
		until not result.next(resultId)
		result.free(resultId)
	end

	send(player, "history", list, status(player))
end

------------------------------------------------------------------------------
-- ZAKUP
------------------------------------------------------------------------------
local function findOffer(id)
	for _, category in ipairs(CATEGORIES) do
		for _, offer in ipairs(category.offers) do
			if offer.id == id then
				return offer
			end
		end
	end
	return nil
end

local function buy(player, offerId)
	local offer = findOffer(offerId)
	if not offer then
		return sendMessage(player, "Shop Error", "Nie ma takiej oferty.")
	end

	local accountId = player:getAccountId()
	local points = getPoints(accountId)
	if points < offer.cost then
		return sendMessage(player, "Shop Error", "Masz za malo punktow (masz " .. points .. ", potrzeba " .. offer.cost .. ").")
	end

	if player:getFreeCapacity() < ItemType(offer.item):getWeight(offer.count) then
		return sendMessage(player, "Shop Error", "Masz za malo capa na ten przedmiot.")
	end

	local item = player:addItem(offer.item, offer.count, false)
	if not item then
		return sendMessage(player, "Shop Error", "Brak miejsca w plecaku / ekwipunku.")
	end

	addPoints(accountId, -offer.cost)
	db.query(string.format(
		"INSERT INTO `shop_history` (`account_id`, `player_id`, `offer_id`, `title`, `cost`, `item`, `count`, `date`) VALUES (%d, %d, %d, %s, %d, %d, %d, %d)",
		accountId, player:getGuid(), offer.id, db.escapeString(offer.title), offer.cost, offer.item, offer.count, os.time()))

	sendMessage(player, "Successful shop purchase", "Kupiles: " .. offer.title .. " za " .. offer.cost .. " punktow.")
end

------------------------------------------------------------------------------
-- ODBIOR OPCODE OD KLIENTA
------------------------------------------------------------------------------
local opcodeEvent = CreatureEvent("ShopOpcode")
opcodeEvent:type("extendedopcode")

function opcodeEvent.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= CONFIG.opcode then
		return
	end

	local ok, request = pcall(json.decode, buffer)
	if not ok or type(request) ~= "table" then
		return
	end

	local action = request.action
	if action == "init" then
		sendCategories(player)
	elseif action == "history" then
		sendHistory(player)
	elseif action == "buy" then
		local data = request.data
		local offerId = type(data) == "table" and tonumber(data.id) or nil
		if offerId then
			buy(player, offerId)
		end
	end
end

opcodeEvent:register()

local loginEvent = CreatureEvent("ShopLogin")
loginEvent:type("login")

function loginEvent.onLogin(player)
	player:registerEvent("ShopOpcode")
	return true
end

loginEvent:register()

------------------------------------------------------------------------------
-- /addpoints nick, ilosc  (GM/GOD)
------------------------------------------------------------------------------
local addPointsCmd = TalkAction("/addpoints")

function addPointsCmd.onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end

	local split = param:split(",")
	local target = Player(split[1] and split[1]:trim() or "")
	local amount = tonumber(split[2])
	if not target or not amount then
		player:sendCancelMessage("Uzycie: /addpoints nick, ilosc")
		return false
	end

	addPoints(target:getAccountId(), amount)
	player:sendCancelMessage("Dodano " .. amount .. " punktow graczowi " .. target:getName() .. ".")
	sendMessage(target, "Shop", "Dostales " .. amount .. " punktow.")
	return false
end

addPointsCmd:separator(" ")
addPointsCmd:register()