--- Tests for the row about embellished items.

local lu = require("luaunit")
local client = require("client")
local Items = require("items")

local Link = client.Link
local FEET, WRIST, FINGER = 8, 9, 11

TestEmbellishment = {}

function TestEmbellishment:setUp()
	self.client = client.New()
	Items.Add(self.client)
end

function TestEmbellishment:tearDown()
	CraftWarnDB = nil
end

function TestEmbellishment:Open()
	CraftWarnDB = { enableSpecStatWarning = false, enableArmorTypeWarning = false }
	self.client.LogIn()
	self.client.LoadOrders()
	self.client.Open()
end

--- Orders a breastplate, embellished or not.
function TestEmbellishment:Rows(isEmbellished)
	if not CraftWarn then
		self:Open()
	end
	self.client.counts[Items.EMBELLISHMENT] = 1
	self.client.PickRecipe(Items.BREASTPLATE)
	if isEmbellished then
		self.client.PickReagent(2, Items.EMBELLISHMENT)
	end
	return self.client.Rows()
end

local function Embellished(itemID)
	return Link(itemID or Items.BREASTPLATE, 1, Items.EMBELLISHED_BONUS, 2)
end

function TestEmbellishment:testShowsNothingWithoutAnyEmbellishedItem()
	lu.assertEquals(self:Rows(false), "")
end

function TestEmbellishment:testCountsTheItemThatIsOrdered()
	lu.assertEquals(self:Rows(true), "Embellished 1/2")

	self.client.PickReagent(2, nil)
	lu.assertEquals(self.client.Rows(), "")
end

function TestEmbellishment:testCountsEquippedItems()
	self.client.equipped[FEET] = Link(Items.EMBELLISHED_BOOTS)
	lu.assertEquals(self:Rows(true), "Embellished 2/2")
	lu.assertEquals(self:Rows(false), "")
end

function TestEmbellishment:testCountsUniqueRings()
	-- The game doesn't return a limit for them. This one isn't always embellished, so only its link says that it is.
	self.client.items[Items.RING].isUnique = true
	self.client.equipped[FINGER] = Embellished(Items.RING)

	lu.assertEquals(self:Rows(true), "Embellished 2/2")
end

function TestEmbellishment:testCountsItemsThatAreAlwaysEmbellished()
	self:Open()
	for _, recipe in ipairs({ Items.EMBELLISHED_BOOTS, Items.UNIQUE_RING, Items.EMBELLISHED_BRACERS }) do
		self.client.PickRecipe(recipe)
		lu.assertEquals(self.client.Rows(), "Embellished 1/2")
	end
end

function TestEmbellishment:testWarnsAboutAThirdItem()
	self.client.equipped = { [FEET] = Link(Items.EMBELLISHED_BOOTS), [WRIST] = Embellished() }
	self:Rows(true)

	local row
	for _, frame in ipairs(self.client.frames) do
		if frame.icon and frame.text and frame:IsVisible() then
			row = frame
		end
	end
	lu.assertEquals(row.text:GetText(), "Embellished 2/2")
	lu.assertStrContains(row.icon.texture, "NotReady")
	lu.assertEquals(row.tooltip, "You already have 2 equipped. Take one off to wear this.")
end

function TestEmbellishment:testCountsTheBags()
	self.client.equipped[FEET] = Link(Items.EMBELLISHED_BOOTS)
	self.client.bags = { Link(Items.ROBE), Embellished() }

	lu.assertEquals(self:Rows(true), "Embellished 2/2 (+1 in Bags)")
end

function TestEmbellishment:testPlainItemsShowNothingAndLeaveTheBagsAlone()
	self.client.equipped = { [FEET] = Link(Items.EMBELLISHED_BOOTS), [WRIST] = Embellished() }
	self.client.bags = { Embellished() }

	lu.assertEquals(self:Rows(false), "")
	lu.assertEquals(self.client.scans, 0)
end

function TestEmbellishment:testOutdoorItemsHaveALimitOfTheirOwn()
	self.client.equipped[FEET] = Link(Items.BREASTPLATE, Items.OUTDOOR_BONUS)
	self.client.bags = { Link(Items.BREASTPLATE, Items.OUTDOOR_BONUS) }

	lu.assertEquals(self:Rows(true), "Embellished 1/2")
end

function TestEmbellishment:testWorksInOtherLanguages()
	self.client.words.Embellished = "Verziert"
	self.client.equipped[FEET] = Link(Items.EMBELLISHED_BOOTS)

	lu.assertEquals(self:Rows(true), "Embellished 2/2")
end

function TestEmbellishment:testANumberElsewhereInTheLinkIsNotTheBonus()
	self.client.items[8960] = self.client.items[Items.BREASTPLATE]
	lu.assertEquals(self:Rows(false), "")

	lu.assertFalse(CraftWarn.IsEmbellished(Link(8960)))
	lu.assertFalse(CraftWarn.IsEmbellished("|Hitem:12:8960:::::::80:71::13:1:7:1:28:8960|h[Item]|h"))
	lu.assertTrue(CraftWarn.IsEmbellished("|Hitem:12:5:::::::80:71::13:2:7:8960:1:28:5|h[Item]|h"))
end

function TestEmbellishment:testPotionsShowNothing()
	self.client.bags = { Embellished() }
	self:Open()
	self.client.PickRecipe(Items.POTION)

	lu.assertEquals(self.client.Rows(), "")
end

function TestEmbellishment:testRecraftOfAnEquippedEmbellishedItem()
	self.client.counts[Items.EMBELLISHMENT] = 0
	self.client.equipped[5] = Embellished()
	self.client.owned.chest = {
		link = Embellished(),
		isEquipped = true,
		recipe = Items.BREASTPLATE,
		reagents = { [2] = Items.EMBELLISHMENT },
	}
	self:Open()

	self.client.PickRecraft("chest")
	lu.assertEquals(self.client.Rows(), "Embellished 1/2")
	self.client.PickReagent(2, nil)
	lu.assertEquals(self.client.Rows(), "Embellishment Removed")
end

function TestEmbellishment:testChangesWithThePlayersItems()
	self:Rows(true)
	lu.assertEquals(self.client.Rows(), "Embellished 1/2")

	self.client.equipped[FEET] = Link(Items.EMBELLISHED_BOOTS)
	self.client.Fire("PLAYER_EQUIPMENT_CHANGED", FEET, false)
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "Embellished 2/2")

	self.client.bags = { Embellished() }
	self.client.Fire("BAG_UPDATE_DELAYED")
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "Embellished 2/2 (+1 in Bags)")
end

function TestEmbellishment:testChangesWhileTheFormIsClosedCount()
	self:Rows(true)
	self.client.Close()
	self.client.equipped[FEET] = Link(Items.EMBELLISHED_BOOTS)
	self.client.Open()

	lu.assertEquals(self.client.Rows(), "Embellished 2/2")
end

function TestEmbellishment:testReadsTheBagsOnlyAfterAChange()
	self:Rows(true)
	local scans = self.client.scans
	for _ = 1, 5 do
		self.client.PickReagent(2, nil)
		self.client.PickReagent(2, Items.EMBELLISHMENT)
	end

	lu.assertEquals(self.client.scans, scans)
end

function TestEmbellishment:testCanBeTurnedOff()
	self:Rows(true)
	CraftWarn:SetOption("enableEmbellishmentInfo", false)
	self.client.scans = 0
	self.client.Fire("BAG_UPDATE_DELAYED")
	self.client.RunTimers()

	lu.assertEquals(self.client.Rows(), "")
	lu.assertEquals(self.client.scans, 0)
end
