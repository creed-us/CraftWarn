--- Tests for starting the addon, its messages and its slash commands.

local lu = require("luaunit")
local client = require("client")
local Items = require("items")

TestAddon = {}

function TestAddon:setUp()
	CraftWarnDB = nil
	self.client = client.New()
	Items.Add(self.client)
end

function TestAddon:tearDown()
	CraftWarnDB = nil
end

function TestAddon:testNewPlayersGetNoMessage()
	self.client.LogIn()

	lu.assertEquals(self.client.chat, {})
end

function TestAddon:testTheMessageCanBeTurnedOn()
	CraftWarnDB = { showLoadedMessage = true }
	self.client.LogIn()

	lu.assertEquals(self.client.chat, { "|cfc7f03ffCraftWarn|r loaded. Type /cwarn for the options." })
end

function TestAddon:testWorksIfTheOrdersWereLoadedFirst()
	self.client.LoadOrders()
	self.client.LogIn()
	self.client.Open()
	self.client.PickRecipe(Items.ROBE)

	lu.assertEquals(self.client.Rows(), "Intellect | Cloth")
end

function TestAddon:testStopsListeningOnceEverythingIsLoaded()
	self.client.LogIn()
	self.client.LoadOrders()

	for _, frame in ipairs(self.client.frames) do
		lu.assertNil(frame.events.ADDON_LOADED)
		lu.assertNil(frame.events.PLAYER_LOGIN)
	end
end

function TestAddon:testBothCommandsOpenAndCloseTheWindow()
	self.client.LogIn()
	lu.assertEquals({ SLASH_CRAFTWARN1, SLASH_CRAFTWARN2 }, { "/craftwarn", "/cwarn" })

	SlashCmdList.CRAFTWARN("")
	lu.assertTrue(CraftWarnWindow:IsVisible())
	SlashCmdList.CRAFTWARN("")
	lu.assertFalse(CraftWarnWindow:IsVisible())
end

function TestAddon:testAddsOnlyItsOwnGlobals()
	local before = {}
	self.client.LogIn()
	self.client.LoadOrders()
	for name in pairs(_G) do
		before[name] = true
	end
	self.client.Open()
	self.client.PickRecipe(Items.ROBE)
	CraftWarn:OpenWindow()

	local added = {}
	for name in pairs(_G) do
		if not before[name] then
			added[#added + 1] = name
		end
	end
	lu.assertEquals(added, { "CraftWarnWindow" })
end
