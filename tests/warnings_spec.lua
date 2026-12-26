--- Tests for the rows about the stat and the armor type.

local lu = require("luaunit")
local client = require("client")
local Items = require("items")

TestWarnings = {}

function TestWarnings:setUp()
	self.client = client.New()
	Items.Add(self.client)
end

function TestWarnings:tearDown()
	CraftWarnDB = nil
end

--- Opens a recipe with some options. All others about stats and armor are off.
function TestWarnings:Rows(recipe, options)
	if not CraftWarn then
		local none = { enableSpecStatWarning = false, enableArmorTypeWarning = false, enableWeaponTypeWarning = false }
		CraftWarnDB = {}
		for key, value in pairs(none) do
			CraftWarnDB[key] = value
		end
		for _, key in ipairs(options or {}) do
			CraftWarnDB[key] = true
		end
		self.client.LogIn()
		self.client.LoadOrders()
		self.client.Open()
	end
	self.client.PickRecipe(recipe)
	return self.client.Rows()
end

local WRONG = { "enableSpecStatWarning", "enableArmorTypeWarning" }
local RIGHT = { "enableSpecStatMatch", "enableArmorTypeMatch" }
local NONE = { "enableNoPrimaryStatInfo" }
local ALL = { WRONG[1], WRONG[2], RIGHT[1], RIGHT[2], NONE[1] }

function TestWarnings:testWrongItems()
	lu.assertEquals(self:Rows(Items.ROBE, WRONG), "Intellect | Cloth")
	lu.assertEquals(self:Rows(Items.BREASTPLATE), "")
	lu.assertEquals(self:Rows(Items.RING), "")
	lu.assertEquals(self:Rows(Items.STAFF), "Agility/Intellect")
end

function TestWarnings:testRightItemsWithoutTheWarnings()
	lu.assertEquals(self:Rows(Items.BREASTPLATE, RIGHT), "Strength | Plate")
	lu.assertEquals(self:Rows(Items.ROBE), "")
end

function TestWarnings:testItemsWithoutAStatOrArmorType()
	lu.assertEquals(self:Rows(Items.RING, NONE), "Universal")
	lu.assertEquals(self:Rows(Items.BELT), "No Stat")
	lu.assertEquals(self:Rows(Items.CLOAK), "Back")
	lu.assertEquals(self:Rows(Items.TRINKET), "Stat Proc | Trinket")
	lu.assertEquals(self:Rows(Items.BREASTPLATE), "")
end

function TestWarnings:testShieldsHaveNoArmorType()
	lu.assertEquals(self:Rows(Items.SHIELD, ALL), "Strength")
end

function TestWarnings:testPotionsShowNothing()
	lu.assertEquals(self:Rows(Items.POTION, ALL), "")
end

--- Changes what the game says about the type of an item. `isUsable` is nil while it doesn't know yet.
function TestWarnings:SetType(itemID, name, isUsable)
	self.client.items[itemID].tooltip =
		{ "Name", { type = 21, leftText = "Two-Hand", rightText = name, isValidItemType = isUsable } }
end

local WEAPON = { "enableWeaponTypeWarning" }

function TestWarnings:testWeaponsThatTheClassCannotUse()
	self:SetType(Items.STAFF, "Staff", false)
	lu.assertEquals(self:Rows(Items.STAFF, WEAPON), "Staff")

	CraftWarn:SetOption("enableSpecStatWarning", true)
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "Agility/Intellect | Staff")
end

function TestWarnings:testWeaponsThatTheClassCanUse()
	self:SetType(Items.STAFF, "Staff", true)

	lu.assertEquals(self:Rows(Items.STAFF, WEAPON), "")
end

function TestWarnings:testWeaponsThatTheClassCannotHold()
	-- A Priest can use maces, but not with two hands.
	local line =
		{ type = 21, leftText = "Two-Hand", rightText = "Mace", isValidItemType = true, isValidInvSlot = false }
	self.client.items[Items.STAFF].tooltip = { line }
	lu.assertEquals(self:Rows(Items.STAFF, WEAPON), "Two-Hand Mace")

	line.isValidItemType = false
	lu.assertEquals(self:Rows(Items.STAFF), "Mace")

	line.isValidItemType, line.isValidInvSlot = true, true
	lu.assertEquals(self:Rows(Items.STAFF), "")

	line.isValidInvSlot = nil
	lu.assertEquals(self:Rows(Items.STAFF), "")

	line.isValidInvSlot, line.rightText = false, nil
	lu.assertEquals(self:Rows(Items.STAFF), "Two-Hand")
end

function TestWarnings:testOtherLinesDoNotSayTheWeaponType()
	self.client.items[Items.STAFF].tooltip =
		{ { type = 0, leftText = "", rightText = "Other", isValidItemType = false, isValidInvSlot = false } }

	lu.assertEquals(self:Rows(Items.STAFF, WEAPON), "")
end

function TestWarnings:testItemsWithAStatNeedNoTooltip()
	lu.assertEquals(self:Rows(Items.CLOAK, NONE), "Back")
	lu.assertEquals(self.client.tooltips, 0)
end

function TestWarnings:testOnlyWeaponsHaveAWeaponType()
	self:SetType(Items.SHIELD, "Shield", false)

	lu.assertEquals(self:Rows(Items.SHIELD, WEAPON), "")
	lu.assertEquals(self.client.tooltips, 0)
end

function TestWarnings:testWeaponsWhoseTypeIsStillLoading()
	self:SetType(Items.STAFF, "Staff", nil)
	lu.assertEquals(self:Rows(Items.STAFF, WEAPON), "")

	self:SetType(Items.STAFF, "Staff", false)
	self.client.Fire("TOOLTIP_DATA_UPDATE", self.client.tooltips)
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "Staff")

	self:SetType(Items.STAFF, nil, false)
	self.client.Fire("TOOLTIP_DATA_UPDATE", self.client.tooltips)
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "")
end

function TestWarnings:testTheWeaponTypeIsOnByDefault()
	self:SetType(Items.STAFF, "Staff", false)
	CraftWarnDB = { enableSpecStatWarning = false } -- from an older version
	self.client.LogIn()
	self.client.LoadOrders()
	self.client.Open()

	lu.assertEquals(self:Rows(Items.STAFF), "Staff")
end

function TestWarnings:testProfessionToolsShowNothing()
	lu.assertEquals(self:Rows(Items.TOOL, ALL), "")
end

function TestWarnings:testEveryTurnedOffOptionShowsNothing()
	for _, recipe in ipairs({
		Items.ROBE,
		Items.BREASTPLATE,
		Items.RING,
		Items.BELT,
		Items.CLOAK,
		Items.TRINKET,
		Items.STAFF,
	}) do
		lu.assertEquals(self:Rows(recipe), "")
	end
	lu.assertEquals(self.client.tooltips, 0)
end

function TestWarnings:testFlavorTextIsNotAnEffect()
	self.client.items[Items.TRINKET].tooltip = { { leftText = "Strength is not everything.", type = 37 } }

	lu.assertEquals(self:Rows(Items.TRINKET, NONE), "Universal")
end

function TestWarnings:testCharactersWithoutASpecializationOnlySeeTheArmorType()
	self.client.stat = nil

	lu.assertEquals(self:Rows(Items.ROBE, ALL), "Cloth")
end

function TestWarnings:testWorksInOtherLanguages()
	local words = self.client.words
	words.Strength, words.Intellect, words[1], words[4] = "Stärke", "Intelligenz", "Stoff", "Platte"
	Items.Add(self.client)

	lu.assertEquals(self:Rows(Items.ROBE, ALL), "Intelligenz | Stoff")
	lu.assertEquals(self:Rows(Items.BREASTPLATE), "Stärke | Platte")
	lu.assertEquals(self:Rows(Items.TRINKET), "Stat Proc | Trinket")
end

function TestWarnings:testItemsThatAreStillLoading()
	local robe = self.client.items[Items.ROBE]
	robe.isLoading = true
	lu.assertEquals(self:Rows(Items.ROBE, ALL), "Cloth")
	lu.assertEquals(self.client.requests, { Items.ROBE })

	robe.isLoading = nil
	self.client.Fire("ITEM_DATA_LOAD_RESULT", Items.RING, true)
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "Cloth")
	self.client.Fire("ITEM_DATA_LOAD_RESULT", Items.ROBE, true)
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "Intellect | Cloth")
end

function TestWarnings:testAsksOnceForAnItemThatCannotBeLoaded()
	self.client.items[Items.ROBE].isLoading = true
	self:Rows(Items.ROBE, ALL)
	for _ = 1, 5 do
		self.client.Fire("ITEM_DATA_LOAD_RESULT", Items.ROBE, false)
		self.client.RunTimers()
	end

	lu.assertEquals(#self.client.requests, 1)
end

function TestWarnings:testTooltipsThatAreStillLoading()
	local trinket = self.client.items[Items.TRINKET]
	local tooltip = trinket.tooltip
	trinket.tooltip = { "Trinket", "" }
	lu.assertEquals(self:Rows(Items.TRINKET, NONE), "Universal")

	trinket.tooltip = tooltip
	self.client.Fire("TOOLTIP_DATA_UPDATE", 999)
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "Universal")
	self.client.Fire("TOOLTIP_DATA_UPDATE", self.client.tooltips)
	self.client.RunTimers()
	lu.assertEquals(self.client.Rows(), "Stat Proc | Trinket")
end

function TestWarnings:testOtherTooltipsDoNotMatter()
	self:Rows(Items.ROBE, ALL)
	local outputs = self.client.outputs

	self.client.Fire("TOOLTIP_DATA_UPDATE", 5)
	self.client.Fire("TOOLTIP_DATA_UPDATE", nil)
	self.client.RunTimers()

	lu.assertEquals(self.client.outputs, outputs)
end

function TestWarnings:testANewSpecializationChangesTheRows()
	lu.assertEquals(self:Rows(Items.ROBE, ALL), "Intellect | Cloth")

	self.client.stat = 4
	self.client.Fire("PLAYER_SPECIALIZATION_CHANGED", "player")
	self.client.RunTimers()
	CraftWarn:SetOption("enableArmorTypeWarning", false)
	self.client.RunTimers()

	lu.assertEquals(self.client.Rows(), "Intellect")
end

function TestWarnings:testOrdersThatWerePlacedShowNothing()
	self:Rows(Items.ROBE, ALL)

	self.client.ViewOrder(77, Items.ROBE)

	lu.assertEquals(self.client.Rows(), "")
end

function TestWarnings:testARecraftShowsNothingUntilAnItemIsChosen()
	self:Rows(Items.ROBE, ALL)
	self.client.PickRecraft(nil)
	lu.assertEquals(self.client.Rows(), "")

	self.client.owned.robe = { link = client.Link(Items.ROBE), recipe = Items.ROBE }
	self.client.PickRecraft("robe")
	lu.assertEquals(self.client.Rows(), "Intellect | Cloth")
end

function TestWarnings:testTheRowsGoAwayWithTheItem()
	lu.assertEquals(self:Rows(Items.ROBE, ALL), "Intellect | Cloth")

	local form = ProfessionsCustomerOrdersFrame.Form
	form.order.spellID = nil
	form:UpdateListOrderButton()
	self.client.RunTimers()

	lu.assertEquals(self.client.Rows(), "")
end

function TestWarnings:testTheTooltipExplainsTheRow()
	self:Rows(Items.ROBE, ALL)
	local texts = {}
	for _, frame in ipairs(self.client.frames) do
		if frame.icon and frame.text and frame:IsVisible() then
			frame.scripts.OnEnter(frame)
			texts[#texts + 1] = GameTooltip.lines[1]
		end
	end

	lu.assertEquals(texts, { "Your spec uses Strength.", "Your class wears Plate." })
end

function TestWarnings:testRowsCatchTheMouseOnlyOnTheirText()
	self:Rows(Items.ROBE, ALL)
	for _, frame in ipairs(self.client.frames) do
		if frame.icon and frame.text and frame:IsVisible() then
			lu.assertAlmostEquals(frame:GetLeft(), frame.text:GetLeft(), 0.01)
		end
	end
end

function TestWarnings:testDoesNothingWhileNothingChanges()
	self:Rows(Items.ROBE, ALL)
	local outputs = self.client.outputs
	for _ = 1, 10 do
		self.client.RunTimers()
	end
	lu.assertEquals(self.client.timers, {})
	lu.assertEquals(self.client.outputs, outputs)
end

function TestWarnings:testManyChangesAtOnceAreOneUpdate()
	self:Rows(Items.ROBE, ALL)
	local outputs = self.client.outputs

	for _ = 1, 10 do
		ProfessionsCustomerOrdersFrame.Form:UpdateListOrderButton()
	end
	self.client.RunTimers()

	lu.assertEquals(self.client.outputs, outputs + 1)
end

function TestWarnings:testListensToNothingWhileTheFormIsClosed()
	self:Rows(Items.ROBE, ALL)
	self.client.Close()

	for _, event in ipairs({
		"BAG_UPDATE_DELAYED",
		"PLAYER_EQUIPMENT_CHANGED",
		"TOOLTIP_DATA_UPDATE",
		"ITEM_DATA_LOAD_RESULT",
	}) do
		for _, frame in ipairs(self.client.frames) do
			lu.assertNil(frame.events[event])
		end
	end
end

function TestWarnings:testLeavesNothingInTheFormOfTheGame()
	self:Rows(Items.ROBE, ALL)
	self.client.Close()
	self.client.Open()

	for key in pairs(ProfessionsCustomerOrdersFrame.Form) do
		lu.assertNil(tostring(key):lower():match("craftwarn") or tostring(key):match("^cw"))
	end
end
