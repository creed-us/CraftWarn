--- Tests for reopening the last recipe.

local lu = require("luaunit")
local client = require("client")
local Items = require("items")
local Widgets = require("widgets")

local OK, FAILED = 0, 1

local LastRecipe = {}

function LastRecipe:setUp()
	Widgets.tellsChildrenFirst = self.tellsChildrenFirst
	self.client = client.New()
	Items.Add(self.client)
	self.client.LogIn()
	self.client.LoadOrders()
	self.form = ProfessionsCustomerOrdersFrame.Form
	self.client.Open()
end

function LastRecipe:tearDown()
	Widgets.tellsChildrenFirst = false
	CraftWarnDB = nil
end

function LastRecipe:Reopen()
	self.client.Close()
	self.client.Open()
	return self:Shown()
end

--- Returns the recipe that the player sees, or "list". Only one of both may be visible.
function LastRecipe:Shown()
	lu.assertNotEquals(self.form:IsVisible(), ProfessionsCustomerOrdersFrame.BrowseOrders:IsVisible())
	return self.form:IsVisible() and self.form.order.spellID or "list"
end

function LastRecipe:Button()
	for _, frame in ipairs(self.client.frames) do
		if frame.template == "SquareIconButtonTemplate" then
			return frame
		end
	end
end

--- Checks that everything in the form was made by the game, and not by the addon.
function LastRecipe:AssertIsClean()
	lu.assertNil(self.form.order.madeBy)
	lu.assertNil(self.form.transaction.madeBy)
end

function LastRecipe:testStartsWithTheList()
	lu.assertEquals(self:Shown(), "list")
	lu.assertFalse(self:Button():IsEnabled())
	lu.assertEquals(self:Reopen(), "list")
end

function LastRecipe:testReopensTheRecipeWithEverythingInIt()
	self.client.counts[Items.EMBELLISHMENT] = 1
	self.client.PickRecipe(Items.BREASTPLATE, true)
	self.client.PickReagent(2, Items.EMBELLISHMENT)
	self.form.commission = 5000
	local order, transaction = self.form.order, self.form.transaction

	lu.assertEquals(self:Reopen(), Items.BREASTPLATE)

	lu.assertIs(self.form.order, order)
	lu.assertIs(self.form.transaction, transaction)
	lu.assertEquals(self.form.commission, 5000)
	lu.assertTrue(order.unusableBOP)
	lu.assertEquals(self.client.Rows(), "Embellished 1/2")
	self:AssertIsClean()
end

function LastRecipe:testDoesNotReopenWhileTurnedOff()
	CraftWarn:SetOption("autoOpenLastRecipe", false)
	self.client.PickRecipe(Items.ROBE)

	lu.assertEquals(self:Reopen(), "list")
	lu.assertTrue(self:Button():IsEnabled())
end

function LastRecipe:testDoesNotReopenWithoutTheReagents()
	self.client.PickRecipe(Items.BREASTPLATE)
	self.client.Close()
	self.client.counts[Items.ORE] = 4
	self.client.Open()

	lu.assertEquals(self:Shown(), "list")
	lu.assertFalse(self:Button():IsEnabled())
end

function LastRecipe:testReagentsOfTheCrafterDoNotMatter()
	self.client.counts[Items.ORE] = 0
	self.client.PickRecipe(Items.BREASTPLATE)

	lu.assertEquals(self:Reopen(), Items.BREASTPLATE)
end

function LastRecipe:testDoesNotReopenAPlacedOrder()
	self.client.PickRecipe(Items.ROBE)
	self.client.ViewOrder(77, Items.ROBE)

	lu.assertEquals(self:Reopen(), "list")
	lu.assertFalse(self:Button():IsEnabled())
end

function LastRecipe:testDoesNotReopenAnEmptyRecraft()
	self.client.PickRecraft(nil)

	lu.assertEquals(self:Reopen(), "list")
end

-- Going back -----------------------------------------------------------------

function LastRecipe:testReopensAfterGoingBack()
	self.client.PickRecipe(Items.ROBE)
	self.client.GoBack()

	lu.assertEquals(self:Reopen(), Items.ROBE)
end

function LastRecipe:testNotAfterGoingBack()
	CraftWarn:SetOption("forgetOnBack", true)
	self.client.PickRecipe(Items.ROBE)
	lu.assertEquals(self:Reopen(), Items.ROBE)
	self.client.GoBack()

	lu.assertEquals(self:Reopen(), "list")
	lu.assertEquals(self:Reopen(), "list")
	CraftWarn:SetOption("forgetOnBack", false)
	lu.assertEquals(self:Reopen(), Items.ROBE)
end

function LastRecipe:testARecraftAfterGoingBackIsReopened()
	CraftWarn:SetOption("forgetOnBack", true)
	self.client.PickRecipe(Items.ROBE)
	self.client.GoBack()
	self.client.owned.chest = { link = client.Link(Items.BREASTPLATE), recipe = Items.BREASTPLATE }
	self.client.PickRecraft("chest")

	lu.assertEquals(self:Reopen(), Items.BREASTPLATE)
	self:AssertIsClean()
end

-- Placing an order -----------------------------------------------------------

function LastRecipe:testReopensAfterPlacingAnOrder()
	self.client.PickRecipe(Items.BREASTPLATE)
	self.client.PlaceOrder(OK)

	lu.assertEquals(self:Reopen(), Items.BREASTPLATE)
end

function LastRecipe:testNotAfterPlacingAnOrder()
	CraftWarn:SetOption("forgetOnPlace", true)
	self.client.PickRecipe(Items.ROBE)
	self.client.PlaceOrder(OK)

	lu.assertEquals(self:Reopen(), "list")
	self.client.PickRecipe(Items.BREASTPLATE)
	lu.assertEquals(self:Reopen(), Items.BREASTPLATE)
end

function LastRecipe:testAnOrderThatFailedWasNotPlaced()
	CraftWarn:SetOption("forgetOnPlace", true)
	self.client.PickRecipe(Items.ROBE)
	self.client.PlaceOrder(FAILED)

	lu.assertEquals(self:Reopen(), Items.ROBE)
end

function LastRecipe:testDoesNotReopenWhileTheServerHasNotAnswered()
	-- The form missed the answer, so its button would stay off.
	self.client.PickRecipe(Items.ROBE)
	self.client.PlaceOrder(nil)
	self.client.Close()
	self.client.Fire("CRAFTINGORDERS_ORDER_PLACEMENT_RESPONSE", OK)
	self.client.Open()

	lu.assertEquals(self:Shown(), "list")
	lu.assertFalse(self:Button():IsEnabled())
end

-- Recrafts -------------------------------------------------------------------

function LastRecipe:PickOwnChest()
	self.client.counts[Items.EMBELLISHMENT] = 0
	self.client.owned.chest = {
		link = client.Link(Items.BREASTPLATE, Items.EMBELLISHED_BONUS),
		recipe = Items.BREASTPLATE,
		reagents = { [2] = Items.EMBELLISHMENT },
	}
	self.client.PickRecraft("chest")
end

function LastRecipe:testReopensARecraftWithTheItem()
	self:PickOwnChest()

	lu.assertEquals(self:Reopen(), Items.BREASTPLATE)
	lu.assertEquals(self.form.recraftGUID, "chest")
	self:AssertIsClean()
end

function LastRecipe:testDoesNotReopenARecraftWithoutTheItem()
	self:PickOwnChest()
	self.client.owned.chest = nil

	lu.assertEquals(self:Reopen(), "list")
end

function LastRecipe:testDoesNotReopenARecraftOfAnItemThatChanged()
	self:PickOwnChest()
	self.client.Close()
	self.client.owned.chest.link = client.Link(Items.BREASTPLATE)
	self.client.Open()

	lu.assertEquals(self:Shown(), "list")
end

function LastRecipe:testReopensARecraftAfterChangingTheSpecialization()
	-- Links also have the level and specialization of the player.
	self:PickOwnChest()
	local link, count = self.client.owned.chest.link:gsub(":80:71:", ":80:72:")
	lu.assertEquals(count, 1)
	self.client.owned.chest.link = link

	lu.assertEquals(self:Reopen(), Items.BREASTPLATE)
end

function LastRecipe:testDoesNotReopenARecraftThatWasPlaced()
	self:PickOwnChest()
	self.client.PlaceOrder(OK)

	lu.assertEquals(self:Reopen(), "list")
end

-- The button -----------------------------------------------------------------

function LastRecipe:testTheButtonReopensTheRecipe()
	CraftWarn:SetOption("forgetOnBack", true)
	self.client.PickRecipe(Items.ROBE)
	self.client.GoBack()
	lu.assertFalse(self:Button().Icon.isDesaturated)

	self:Button():PlayerClicks()
	self.client.RunTimers()

	lu.assertEquals(self:Shown(), Items.ROBE)
	lu.assertEquals(self.client.Rows(), "Intellect | Cloth")
	self:AssertIsClean()
	lu.assertEquals(self:Reopen(), Items.ROBE)
end

--- Returns what the button's tooltip says below its title.
function LastRecipe:Tooltip()
	GameTooltip.lines = nil
	self:Button():PlayerPoints()
	lu.assertEquals(GameTooltip.lines and GameTooltip.lines[1], "Last Recipe")
	lu.assertEquals(#GameTooltip.lines, 2)
	return GameTooltip.lines[2]
end

function LastRecipe:testTheButtonNamesTheRecipe()
	self.client.PickRecipe(Items.ROBE)
	self.client.GoBack()
	lu.assertEquals(self:Tooltip(), "Recipe " .. Items.ROBE)

	self:PickOwnChest()
	self.client.GoBack()
	lu.assertEquals(self:Tooltip(), self.client.owned.chest.link)
end

function LastRecipe:testTheButtonSaysWhyItIsOff()
	lu.assertEquals(self:Tooltip(), "No recipe opened yet.")

	self.client.PickRecraft(nil)
	self.client.GoBack()
	lu.assertEquals(self:Tooltip(), "No recipe opened yet.")

	self.client.ViewOrder(77, Items.ROBE)
	self.client.GoBack()
	lu.assertEquals(self:Tooltip(), "The last order was already sent.")

	self.client.PickRecipe(Items.BREASTPLATE)
	self.client.GoBack()
	self.client.counts[Items.ORE] = 0
	self.client.Fire("BAG_UPDATE_DELAYED")
	lu.assertEquals(self:Tooltip(), "You no longer have the chosen reagents.")
end

function LastRecipe:testTheButtonSaysWhyARecraftIsOff()
	self:PickOwnChest()
	self.client.GoBack()
	self.client.owned.chest.link = client.Link(Items.BREASTPLATE)
	self.client.Fire("BAG_UPDATE_DELAYED")
	lu.assertEquals(self:Tooltip(), "The item to recraft is gone or has changed.")

	self:PickOwnChest()
	self.client.PlaceOrder(OK)
	self.client.Close()
	self.client.Open()
	lu.assertEquals(self:Tooltip(), "The last order was already sent.")

	self:PickOwnChest()
	self.client.GoBack()
	self.client.owned.chest = nil
	self.client.Fire("BAG_UPDATE_DELAYED")
	lu.assertEquals(self:Tooltip(), "The item to recraft is gone or has changed.")
end

function LastRecipe:testTheButtonFollowsTheBags()
	self.client.PickRecipe(Items.BREASTPLATE)
	self.client.GoBack()
	lu.assertTrue(self:Button():IsEnabled())

	self.client.counts[Items.ORE] = 0
	self:Button():PlayerClicks() -- before the game has announced the change
	lu.assertEquals(self:Shown(), "list")
	lu.assertFalse(self:Button():IsEnabled())
	lu.assertTrue(self:Button().Icon.isDesaturated)

	self.client.counts[Items.ORE] = 5
	self.client.Fire("BAG_UPDATE_DELAYED")
	lu.assertTrue(self:Button():IsEnabled())
end

-- The game may tell a window or the frames inside first that they are shown. Both have to work.
TestLastRecipe, TestLastRecipeOtherOrder = {}, {}
for name, test in pairs(LastRecipe) do
	TestLastRecipe[name], TestLastRecipeOtherOrder[name] = test, test
end
TestLastRecipe.tellsChildrenFirst, TestLastRecipeOtherOrder.tellsChildrenFirst = false, true
