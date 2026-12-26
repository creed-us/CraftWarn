---@diagnostic disable: lowercase-global
--- A simulated Retail client with the functions the addon uses.
--
-- client.New() resets the globals and returns the client's state. Specs change that state and fire events themselves.

local Orders = require("orders")
local Widgets = require("widgets")

local M = {}

local ADDON_NAME = "CraftWarn"
local TOC = ADDON_NAME .. ".toc"

--- Returns the files listed in a TOC, in order.
function M.TocFiles(path)
	local files = {}
	for line in io.lines(path) do
		line = line:gsub("[\r\n]+$", "")
		if line ~= "" and not line:match("^#") then
			files[#files + 1] = (line:gsub("\\", "/"))
		end
	end
	return files
end

--- Returns a link of an item with bonuses.
function M.Link(itemID, ...)
	local bonuses = { ... }
	local numbers = #bonuses > 0 and ":" .. table.concat(bonuses, ":") or ""
	return ("|cffa335ee|Hitem:%d::::::::80:71::13:%d%s|h[Item %d]|h|r"):format(itemID, #bonuses, numbers, itemID)
end

local EMBELLISHED, OUTDOOR = 8960, 13555 -- item bonuses

local function HasBonus(link, bonus)
	local number, rest = link:match("|Hitem:" .. ("[^:|]*:"):rep(12) .. "(%d*):?([%d:]*)|")
	for value in rest:gmatch("%d+") do
		number = number - 1
		if number >= 0 and tonumber(value) == bonus then
			return true
		end
	end
	return false
end

local function AddItems(client)
	local function Get(link)
		local itemID = tonumber(link:match("item:(%d+)"))
		return assert(client.items[itemID], "there is no item " .. itemID), itemID
	end

	C_Item = {
		IsEquippableItem = function(link)
			return Get(link).slot ~= nil
		end,
		GetItemInfoInstant = function(link)
			local item, itemID = Get(link)
			return itemID, "", "", item.slot or "", 1, item.class or 0, item.subclass or 0
		end,
		-- Returns nothing until the item is loaded.
		GetItemStats = function(link)
			local item = Get(link)
			if not item.isLoading then
				return item.stats or {}
			end
		end,
		IsItemDataCachedByID = function(link)
			return not Get(link).isLoading
		end,
		RequestLoadItemDataByID = function(link)
			local _, itemID = Get(link)
			table.insert(client.requests, itemID)
		end,
		GetItemUniquenessByID = function(link)
			local item = Get(link)
			if item.isUnique then
				return true
			elseif item.limit == 512 or HasBonus(link, EMBELLISHED) then
				return false, client.words.Embellished, 2, 512
			elseif HasBonus(link, OUTDOOR) then
				return false, client.words.OutdoorEmbellished, 1, 697
			end
			return false
		end,
		GetItemSubClassInfo = function(class, subclass)
			assert(class == Enum.ItemClass.Armor)
			return client.words[subclass], true
		end,
		GetItemLinkByGUID = function(guid)
			return client.owned[guid] and client.owned[guid].link
		end,
		IsItemGUIDInInventory = function(guid)
			return client.owned[guid] ~= nil
		end,
		GetItemLocation = function(guid)
			local owned = client.owned[guid]
			return owned and {
				IsEquipmentSlot = function()
					return owned.isEquipped == true
				end,
			}
		end,
	}

	C_Container = {
		GetContainerNumSlots = function(bag)
			return bag == 0 and 20 or 0
		end,
		GetContainerItemLink = function(_, slot)
			client.scans = client.scans + 1
			return client.bags[slot]
		end,
	}
	GetInventoryItemLink = function(_, slot)
		return client.equipped[slot]
	end

	C_TooltipInfo = {
		GetHyperlink = function(link)
			client.tooltips = client.tooltips + 1
			local lines = {}
			for _, line in ipairs(Get(link).tooltip or {}) do
				lines[#lines + 1] = type(line) == "table" and line or { leftText = line, type = 0 }
			end
			return { lines = lines, dataInstanceID = client.tooltips }
		end,
	}
end

local function AddUserInterface(client)
	UIParent = Widgets.Create("Frame", nil, nil)
	UISpecialFrames = {}
	MinimalSliderWithSteppersMixin = {
		Label = { Left = 1, Right = 2, Top = 3, Min = 4, Max = 5 },
		Event = { OnValueChanged = "OnValueChanged" },
	}
	AnchorUtil = {
		CreateAnchor = function(point, relativeTo, relativePoint, x, y)
			return { point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x, y = y }
		end,
	}
	RAID_CLASS_COLORS = {
		WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
		MAGE = { r = 0.25, g = 0.78, b = 0.92 },
	}
	ACCEPT, CANCEL = "Accept", "Cancel"

	CreateFrame = function(...)
		local frame = Widgets.Create(...)
		table.insert(client.frames, frame)
		return frame
	end
	C_Texture = {
		GetAtlasInfo = function(atlas)
			return atlas == "common-dropdown-icon-back" and {} or nil
		end,
	}

	DEFAULT_CHAT_FRAME = {
		AddMessage = function(_, text)
			table.insert(client.chat, text)
		end,
	}

	GameTooltip = {
		SetOwner = function(self, owner)
			self.owner, self.lines = owner, {}
		end,
		SetText = function(self, text)
			self.lines = { text }
		end,
		AddLine = function(self, text)
			table.insert(self.lines, text)
		end,
		Show = function(self)
			self.isShown = true
		end,
	}
	GameTooltip_Hide = function()
		GameTooltip.isShown = false
	end
	GameTooltip_AddHighlightLine = function(tooltip, text)
		tooltip:AddLine(assert(text))
	end
	GameTooltip_AddNormalLine = GameTooltip_AddHighlightLine

	SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 1, IG_CHARACTER_INFO_OPEN = 2, IG_CHARACTER_INFO_CLOSE = 3 }
	PlaySound = function(sound)
		assert(sound, "unknown sound")
	end

	-- client.question is the name of the open question.
	StaticPopupDialogs = {}
	StaticPopup_Show = function(which)
		assert(StaticPopupDialogs[which], "unknown question")
		client.question = which
	end

	Settings = {
		RegisterCanvasLayoutCategory = function(frame, name)
			return { frame = frame, name = name }
		end,
		RegisterAddOnCategory = function(category)
			client.optionsPage = category
		end,
	}
end

local function AddPlayer(client)
	-- The names of the slots are globals, and so are the names of the stats.
	for index, name in ipairs({
		"HEAD",
		"NECK",
		"SHOULDER",
		"BODY",
		"CHEST",
		"WAIST",
		"LEGS",
		"FEET",
		"WRIST",
		"HAND",
		"FINGER1",
		"FINGER2",
		"TRINKET1",
		"TRINKET2",
		"BACK",
		"MAINHAND",
		"OFFHAND",
	}) do
		_G["INVSLOT_" .. name] = index
	end
	NUM_BAG_SLOTS = 4
	LE_UNIT_STAT_STRENGTH, LE_UNIT_STAT_AGILITY, LE_UNIT_STAT_INTELLECT = 1, 2, 4
	SPELL_STAT1_NAME, SPELL_STAT2_NAME = client.words.Strength, client.words.Agility
	SPELL_STAT4_NAME = client.words.Intellect
	INVTYPE_FINGER, INVTYPE_TRINKET, INVTYPE_CLOAK = "Finger", "Trinket", "Back"
	Enum = {
		ItemClass = { Weapon = 2, Armor = 4, Profession = 19 },
		ItemArmorSubclass = { Generic = 0, Cloth = 1, Leather = 2, Mail = 3, Plate = 4, Cosmetic = 5, Shield = 6 },
		TooltipDataLineType = { EquipSlot = 21, FlavorText = 37 },
		CraftingOrderResult = { Ok = 0, Aborted = 1 },
	}

	UnitClass = function()
		return client.className, client.class
	end
	C_SpecializationInfo = {
		GetSpecialization = function()
			return client.stat and 1 or nil
		end,
		GetSpecializationInfo = function()
			return 71, "Arms", "", 1, "DAMAGER", client.stat
		end,
	}
	C_Spell = {
		GetSpellName = function(spellID)
			return "Recipe " .. spellID
		end,
	}
end

function M.New()
	Widgets.actor = nil
	local client = {
		frames = {},
		chat = {},
		timers = {},
		class = "WARRIOR",
		className = "Warrior",
		stat = 1, -- the primary stat, or nil without a specialization
		items = {}, -- [itemID] = { slot, class, subclass, stats, limit, isUnique, isLoading, tooltip }
		recipes = {}, -- [spellID] = { item, reagents }, see orders.lua
		counts = {}, -- [itemID] = number of reagents that the player has
		bags = {}, -- links
		equipped = {}, -- [slot] = link
		owned = {}, -- [guid] = { link, isEquipped }
		requests = {}, -- items that the addon asked the game to load
		tooltips = 0, -- how often a tooltip was read
		scans = 0, -- how many slots of the bags were read
		words = {
			Strength = "Strength",
			Agility = "Agility",
			Intellect = "Intellect",
			Embellished = "Embellished",
			OutdoorEmbellished = "Outdoor Embellished",
			"Cloth",
			"Leather",
			"Mail",
			"Plate",
		},
	}

	for name in pairs(_G) do -- from the test before
		if name:find("^SLASH_") or name == "CraftWarn" or name == "CraftWarnWindow" then
			_G[name] = nil
		end
	end
	ProfessionsCustomerOrdersFrame = nil
	SlashCmdList = {}
	wipe = function(t)
		for key in pairs(t) do
			t[key] = nil
		end
		return t
	end
	tContains = function(t, value)
		for _, other in pairs(t) do
			if other == value then
				return true
			end
		end
		return false
	end
	strsplit = function(separator, text)
		local parts = {}
		for part in (text .. separator):gmatch("(.-)" .. separator) do
			parts[#parts + 1] = part
		end
		return unpack(parts)
	end
	hooksecurefunc = function(object, name, hook)
		local original = assert(object[name], "there is no function " .. name)
		hook = Widgets.Own(hook)
		object[name] = function(...)
			original(...)
			hook(...)
		end
	end
	C_Timer = {
		After = function(_, callback)
			table.insert(client.timers, Widgets.Own(callback))
		end,
	}
	C_AddOns = {
		IsAddOnLoaded = function(name)
			assert(name == "Blizzard_ProfessionsCustomerOrders")
			local isLoaded = ProfessionsCustomerOrdersFrame ~= nil
			return isLoaded, isLoaded
		end,
	}

	AddUserInterface(client)

	function client.RunTimers()
		local timers = client.timers
		client.timers = {}
		for _, callback in ipairs(timers) do
			callback()
		end
	end

	function client.Fire(event, ...)
		for _, frame in ipairs(client.frames) do
			if frame.events[event] then
				Widgets.Fire(frame, "OnEvent", event, ...)
			end
		end
	end

	--- Loads the addon and logs in. The saved settings and the player have to be set before this.
	function client.LogIn()
		AddPlayer(client)
		AddItems(client)
		Widgets.actor = "addon"
		for _, path in ipairs(M.TocFiles(TOC)) do
			assert(loadfile(path))(ADDON_NAME, {})
		end
		Widgets.actor = nil
		client.Fire("ADDON_LOADED", ADDON_NAME)
		client.Fire("PLAYER_LOGIN")
	end

	--- Loads Blizzard's window for crafting orders. The game does this when it is first opened.
	function client.LoadOrders()
		Orders.Add(client, M.Link)
		client.Fire("ADDON_LOADED", "Blizzard_ProfessionsCustomerOrders")
	end

	function client.Accept()
		local question = client.question
		client.question = nil
		StaticPopupDialogs[question].OnAccept()
	end

	return client
end

return M
