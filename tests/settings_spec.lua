--- Tests for the saved settings.

local lu = require("luaunit")
local client = require("client")

TestSettings = {}

function TestSettings:LogIn(saved)
	CraftWarnDB = saved
	client.New().LogIn()
	return CraftWarnDB
end

function TestSettings:tearDown()
	CraftWarnDB = nil
end

function TestSettings:testStartWithTheDefaults()
	lu.assertEquals(self:LogIn(nil), {
		enableSpecStatWarning = true,
		enableSpecStatMatch = false,
		enableNoPrimaryStatInfo = false,
		enableArmorTypeWarning = true,
		enableArmorTypeMatch = false,
		enableWeaponTypeWarning = true,
		enableEmbellishmentInfo = true,
		autoOpenLastRecipe = true,
		forgetOnBack = false,
		forgetOnPlace = false,
		showLoadedMessage = false,
		window = { size = 100, rememberPosition = false, lockPosition = false },
	})
end

function TestSettings:testKeepsWhatThePlayerChose()
	local saved = self:LogIn({ enableSpecStatWarning = false, enableSpecStatMatch = true, showLoadedMessage = false })

	lu.assertFalse(saved.enableSpecStatWarning)
	lu.assertTrue(saved.enableSpecStatMatch)
	lu.assertTrue(saved.enableArmorTypeWarning)
	lu.assertFalse(saved.showLoadedMessage)
end

function TestSettings:testPlayersOfVersion4KeepTheMessageThatHadNoOption()
	lu.assertTrue(self:LogIn({ enableSpecStatWarning = true }).showLoadedMessage)
end

function TestSettings:testForgetsTheRecipeThatOlderVersionsSaved()
	local saved = self:LogIn({ lastOrderContext = { spellID = 1 }, restoreTTLSeconds = 86400 })

	lu.assertNil(saved.lastOrderContext)
	lu.assertNil(saved.restoreTTLSeconds)
end

function TestSettings:testReplacesBrokenValues()
	local saved = self:LogIn({ enableSpecStatWarning = "yes", window = 5 })

	lu.assertIs(saved.enableSpecStatWarning, true)
	lu.assertEquals(saved.window.size, 100)
end

function TestSettings:testResetKeepsTheWindow()
	local saved = self:LogIn({ enableSpecStatMatch = true, window = { size = 120 } })

	CraftWarn:ResetOptions()

	lu.assertFalse(saved.enableSpecStatMatch)
	lu.assertEquals(saved.window.size, 120)
end
