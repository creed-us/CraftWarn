--- Tests for the options window.

local lu = require("luaunit")
local client = require("client")
local Items = require("items")
local Widgets = require("widgets")

TestWindow = {}

function TestWindow:setUp()
	CraftWarnDB = nil
	self.client = client.New()
	Items.Add(self.client)
end

function TestWindow:tearDown()
	CraftWarnDB = nil
end

function TestWindow:Open()
	self.client.LogIn()
	CraftWarn:OpenWindow()
	self.window = CraftWarnWindow
end

--- Returns the visible regions in a frame that `matches`, in the order they were created.
local function FindAll(frame, matches, found)
	found = found or {}
	for _, child in ipairs(frame.children or {}) do
		if child.shown then
			if matches(child) then
				found[#found + 1] = child
			end
			FindAll(child, matches, found)
		end
	end
	return found
end

function TestWindow:Gear()
	return FindAll(self.window, function(region)
		return region.isGear
	end)[1]
end

function TestWindow:Button(text)
	return FindAll(self.window, function(region)
		return region.kind == "Button" and region.label and region.label:GetText() == text
	end)[1]
end

--- Returns the texts in the three boxes of the preview.
function TestWindow:Preview()
	local boxes = {}
	for index, box in
		ipairs(FindAll(self.window, function(region)
			return region.isInset
		end))
	do
		local texts = {}
		for textIndex, text in
			ipairs(FindAll(box, function(region)
				return region.kind == "FontString"
			end))
		do
			texts[textIndex] = text:GetText()
		end
		boxes[index] = table.concat(texts, " | ")
	end
	return boxes
end

function TestWindow:testIsCreatedWhenItIsOpened()
	self.client.LogIn()
	lu.assertNil(CraftWarnWindow)

	CraftWarn:OpenWindow()

	lu.assertTrue(CraftWarnWindow:IsVisible())
end

function TestWindow:testEscapeClosesIt()
	self:Open()

	lu.assertEquals(UISpecialFrames, { "CraftWarnWindow" })
end

function TestWindow:testEveryOptionCanBeChanged()
	self:Open()
	local seen = {}
	for key in pairs(CraftWarn.DEFAULTS) do
		if key ~= "showLoadedMessage" then
			local checkbox, before = self.window.checkboxes[key], CraftWarnDB[key]
			lu.assertEquals(checkbox:GetChecked(), before)
			checkbox:PlayerClicks()
			lu.assertEquals(CraftWarnDB[key], not before)
			lu.assertEquals(checkbox:GetChecked(), not before)
			seen[#seen + 1] = key
			CraftWarn:SetOption(key, before)
			lu.assertEquals(checkbox:GetChecked(), before)
		end
	end
	lu.assertEquals(#seen, 10)
end

function TestWindow:testEveryCheckboxHasATextOrATooltip()
	self:Open()
	for key, checkbox in pairs(self.window.checkboxes) do
		GameTooltip.lines = nil
		Widgets.Fire(checkbox, "OnEnter")
		local label = checkbox.Text:GetText()
		lu.assertNotNil(label or GameTooltip.lines, key)
		if label then
			-- The text can be clicked too.
			lu.assertTrue(checkbox.hitRectInsets[2] <= -checkbox.Text:GetStringWidth(), key)
		end
	end
	Widgets.Fire(self.window.checkboxes.autoOpenLastRecipe, "OnEnter")
	lu.assertEquals(GameTooltip.lines, { "Reopen Last Recipe", "With your reagents, commission and note." })
end

function TestWindow:testTheExceptionsShowWhileRecipesAreReopened()
	self:Open()
	local boxes = self.window.checkboxes
	lu.assertTrue(boxes.forgetOnBack:IsVisible() and boxes.forgetOnPlace:IsVisible())

	boxes.autoOpenLastRecipe:PlayerClicks()

	lu.assertFalse(boxes.forgetOnBack:IsVisible() or boxes.forgetOnPlace:IsVisible())
end

function TestWindow:testThePreviewShowsWhatTheOrderFormWouldShow()
	self:Open()
	lu.assertEquals(self:Preview(), {
		"Cloth Chest | Intellect | Cloth | Embellished 1/2",
		"Plate Chest | Shows Nothing",
		"Ring | Shows Nothing",
	})

	for _, key in ipairs({ "enableSpecStatMatch", "enableArmorTypeMatch", "enableNoPrimaryStatInfo" }) do
		self.window.checkboxes[key]:PlayerClicks()
	end
	self.window.checkboxes.enableEmbellishmentInfo:PlayerClicks()
	self.window.checkboxes.enableSpecStatWarning:PlayerClicks()
	lu.assertEquals(self:Preview(), {
		"Cloth Chest | Cloth",
		"Plate Chest | Strength | Plate",
		"Ring | Universal",
	})
end

function TestWindow:testThePreviewSuitsTheCharacter()
	self.client.class, self.client.className, self.client.stat = "MAGE", "Mage", 4
	self:Open()

	lu.assertEquals(self:Preview()[1], "Plate Chest | Strength | Plate | Embellished 1/2")
	local texts = {}
	for _, text in
		ipairs(FindAll(self.window, function(region)
			return region.kind == "FontString"
		end))
	do
		texts[text:GetText() or ""] = true
	end
	lu.assertTrue(texts["Mage"] and texts["Intellect, Cloth"])
end

function TestWindow:testThePreviewWithoutASpecialization()
	self.client.stat = nil
	self:Open()
	lu.assertEquals(self:Preview()[1], "Cloth Chest | Cloth | Embellished 1/2")

	self.client.stat = 1
	self.client.Fire("PLAYER_SPECIALIZATION_CHANGED", "player")
	lu.assertEquals(self:Preview()[1], "Cloth Chest | Intellect | Cloth | Embellished 1/2")
end

function TestWindow:testAnOptionChangesTheOrderForm()
	self:Open()
	self.client.LoadOrders()
	self.client.Open()
	self.client.PickRecipe(Items.ROBE)
	lu.assertEquals(self.client.Rows(), "Intellect | Cloth")

	self.window.checkboxes.enableSpecStatWarning:PlayerClicks()
	self.client.RunTimers()

	lu.assertEquals(self.client.Rows(), "Cloth")
end

function TestWindow:testResetAsksFirst()
	self:Open()
	self.window.checkboxes.enableSpecStatMatch:PlayerClicks()
	self:Button("Reset Options"):PlayerClicks()
	lu.assertTrue(CraftWarnDB.enableSpecStatMatch)

	self.client.Accept()

	lu.assertFalse(CraftWarnDB.enableSpecStatMatch)
	lu.assertFalse(self.window.checkboxes.enableSpecStatMatch:GetChecked())
end

-- Gear menu ------------------------------------------------------------------

function TestWindow:testTheGearMenuHasTheStartupMessage()
	self:Open()
	self:Gear():PlayerPicks("Startup Message")

	lu.assertTrue(CraftWarnDB.showLoadedMessage)
	lu.assertTrue(self:Gear().menu:Find("Startup Message").IsSelected())
end

function TestWindow:testTheSliderChangesTheSizeAroundTheCenter()
	self:Open()
	local x, y = self.window:GetCenter()
	local slider = self:Gear():PlayerOpens()
	lu.assertEquals(slider.topText, "Size: 100%")

	slider:PlayerSlides(120)

	lu.assertEquals(slider.topText, "Size: 120%")
	lu.assertEquals(CraftWarnDB.window.size, 120)
	local newX, newY = self.window:GetCenter()
	lu.assertAlmostEquals(newX * 1.2, x, 0.01)
	lu.assertAlmostEquals(newY * 1.2, y, 0.01)
	self:Gear():PlayerCloses()
end

function TestWindow:testTheMenuStaysWhereItIsWhileTheSizeChanges()
	self:Open()
	local gear = self:Gear()
	local slider = gear:PlayerOpens()
	local spot = gear.menuAnchor.relativeTo
	local left, top = spot:GetLeft(), spot:GetTop()

	slider:PlayerSlides(140)

	lu.assertEquals({ spot:GetLeft(), spot:GetTop() }, { left, top })
end

local function Drag(window, x, y)
	Widgets.Fire(window, "OnDragStart")
	if window.isMoving then
		window:ClearAllPoints()
		window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	end
	Widgets.Fire(window, "OnDragStop")
end

function TestWindow:testOpensInTheCenterAgain()
	self:Open()
	local left = self.window:GetLeft()
	Drag(self.window, 100, 900)
	CraftWarn:ToggleWindow()
	CraftWarn:ToggleWindow()

	lu.assertEquals(self.window:GetLeft(), left)
end

function TestWindow:testRemembersThePosition()
	self:Open()
	self:Gear():PlayerPicks("Remember Position")
	Drag(self.window, 100, 900)
	CraftWarn:ToggleWindow()
	CraftWarn:ToggleWindow()
	lu.assertEquals({ self.window:GetLeft(), self.window:GetTop() }, { 100, 900 })

	self:Gear():PlayerPicks("Remember Position")
	lu.assertNil(CraftWarnDB.window.position)
end

function TestWindow:testALockedWindowCannotBeMoved()
	self:Open()
	local left = self.window:GetLeft()
	self:Gear():PlayerPicks("Lock Position")

	Drag(self.window, 100, 900)

	lu.assertEquals(self.window:GetLeft(), left)
end

-- Layout ---------------------------------------------------------------------

function TestWindow:testNothingOverlapsOrLeavesTheWindow()
	for _, class in ipairs({ { "WARRIOR", "Warrior", 1 }, { "MAGE", "Demon Hunter", 4 } }) do
		self:setUp()
		self.client.class, self.client.className, self.client.stat = unpack(class)
		self:Open()
		for key in pairs(CraftWarn.DEFAULTS) do
			CraftWarn:SetOption(key, key ~= "forgetOnBack")
		end

		local function IsLeaf(region)
			return region.kind == "FontString" and (region:GetText() or "") ~= ""
				or region.kind == "Texture" and region.parent ~= self.window.PortraitContainer
				or region.kind == "CheckButton"
				or region.isGear
		end
		local leaves = FindAll(self.window, IsLeaf)
		lu.assertTrue(#leaves > 30)
		local left, bottom, width, height = Widgets.Rect(self.window)
		local rects = {}
		for index, region in ipairs(leaves) do
			local x, y, w, h = Widgets.Rect(region)
			local name = region.kind .. " " .. tostring(region.GetText and region:GetText())
			lu.assertTrue(x >= left + 8 and x + w <= left + width - 8, name .. " leaves the window")
			lu.assertTrue(y >= bottom + 8 and y + h <= bottom + height - 24, name .. " leaves the window")
			rects[index] = { x = x, y = y, w = w, h = h, name = name, region = region }
		end
		for index, a in ipairs(rects) do
			for other = index + 1, #rects do
				local b = rects[other]
				local overlaps = a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
				local isOwnText = b.region.parent == a.region -- the text of a checkbox begins inside it
				lu.assertFalse(overlaps and not isOwnText, a.name .. " overlaps " .. b.name)
			end
		end
	end
end

function TestWindow:testTheTextsLeaveRoomForTheIcon()
	self:Open()
	for _, text in
		ipairs(FindAll(self.window, function(region)
			return region.kind == "FontString"
		end))
	do
		-- The portrait covers 56 x 54 at the top left.
		local isBeside = text:GetLeft() > self.window:GetLeft() + 56
		lu.assertTrue(isBeside or text:GetTop() < self.window:GetTop() - 54)
	end
end

function TestWindow:testTheSignFitsInTheRing()
	self:Open()
	local icon = FindAll(self.window, function(region)
		return region.texture == "Interface\\AddOns\\CraftWarn\\Media\\Icon.tga"
	end)[1]
	local x, y, size = Widgets.Rect(icon)
	local portraitX, portraitY, portraitSize = Widgets.Rect(self.window:GetPortrait())
	-- The opening of the ring, measured in a screenshot of the game.
	local ringX, ringY, ringRadius = portraitX + portraitSize / 2 - 0.8, portraitY + portraitSize / 2 + 1.6, 26.5

	-- The corners of the sign are round, with a radius of 44 in a picture of 512 x 512.
	local scale = size / 512
	for _, corner in ipairs({ { 256, 104 }, { 98, 398 }, { 414, 398 } }) do
		local cornerX, cornerY = x + corner[1] * scale, y + (512 - corner[2]) * scale
		local distance = math.sqrt((cornerX - ringX) ^ 2 + (cornerY - ringY) ^ 2) + 44 * scale
		lu.assertTrue(distance < ringRadius - 1, "the sign touches the ring")
		lu.assertTrue(distance > ringRadius - 4, "the sign is too small or not in the center")
	end
end

function TestWindow:testTheOptionsOfTheGameOpenIt()
	self.client.LogIn()
	local page = self.client.optionsPage
	lu.assertEquals(page.name, "CraftWarn")
	page.frame:Show()

	FindAll(page.frame, function(region)
		return region.isPanelButton
	end)[1]:PlayerClicks()

	lu.assertTrue(CraftWarnWindow:IsVisible())
end
