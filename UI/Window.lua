local CW = CraftWarn

--- The options window. It is created when it is first opened.

local TEXT = CW.OPTIONS_TEXT
local NAME = "CraftWarnWindow"
local WIDTH, HEIGHT = 512, 400
local MARGIN = 20
local BOX_WIDTH, BOX_HEIGHT, BOX_GAP = 118, 78, 7
local BOX_TOP = 62
local COLUMNS = {} -- the left edges of the three boxes and of the columns below them
for index = 1, 3 do
	COLUMNS[index] = WIDTH - MARGIN - (4 - index) * BOX_WIDTH - (3 - index) * BOX_GAP
end
local CHECKBOX_SIZE = 26
local CHECKBOX_LEFT = MARGIN - 4 -- because its picture has an empty border
local EXCEPTIONS_LEFT = 212 -- the options that belong to "Reopen Last Recipe"
-- How far the middle of each row is below the top of the window.
local ROWS = {
	preview = 72,
	className = 89,
	uses = 104,
	headings = 154,
	primaryStat = 178,
	armorType = 206,
	weaponType = 234,
	firstLine = 256,
	embellished = 276,
	secondLine = 296,
	reopen = 316,
	reopenSecond = 342,
}
local SMALLEST, LARGEST, SIZE_STEP = 80, 140, 5 -- size of the window in percent

local window

-------------------------------------------------------------------------------
-- Position and size
-------------------------------------------------------------------------------

local function KeepsPosition()
	return CW.db.window.rememberPosition or CW.db.window.lockPosition
end

local function SavePosition()
	local left, top, scale = window:GetLeft(), window:GetTop(), window:GetScale()
	if left and top then
		CW.db.window.position = { left = left * scale, top = top * scale }
	end
end

--- Puts the window where the player left it, or in the center.
local function Place()
	local position, scale = CW.db.window.position, window:GetScale()
	window:ClearAllPoints()
	if position and KeepsPosition() then
		window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", position.left / scale, position.top / scale)
	else
		window:SetPoint("CENTER")
	end
end

--- Changes the size around the center of the window.
local function Resize()
	local old, new = window:GetScale(), CW.db.window.size / 100
	local x, y = window:GetCenter()
	window:SetScale(new)
	if x and y then
		window:ClearAllPoints()
		window:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * old / new, y * old / new)
	end
end

local function MakeMovable()
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", function(self)
		if not CW.db.window.lockPosition then
			self:StartMoving()
		end
	end)
	window:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self:SetUserPlaced(false) -- otherwise the game may restore the position by itself
		if KeepsPosition() then
			SavePosition()
		end
	end)
end

--- Called after a change in the gear menu.
local function OnWindowOption()
	if KeepsPosition() then
		SavePosition()
	else
		CW.db.window.position = nil
	end
end

-------------------------------------------------------------------------------
-- Gear menu
-------------------------------------------------------------------------------

local function AddSizeSlider(root)
	local Slider = MinimalSliderWithSteppersMixin
	local function Round(value)
		return math.floor(value + 0.5)
	end

	local slider = root:CreateTemplate("MinimalSliderWithSteppersTemplate")
	slider:AddInitializer(function(frame)
		frame:SetEnabled(true)
		frame:Init(CW.db.window.size, SMALLEST, LARGEST, (LARGEST - SMALLEST) / SIZE_STEP, {
			[Slider.Label.Top] = function(value)
				return TEXT.size:format(Round(value))
			end,
		})
		frame:RegisterCallback(Slider.Event.OnValueChanged, function(_, value)
			CW.db.window.size = Round(value)
			Resize()
			OnWindowOption()
		end, NAME)
		return 200, 40
	end)
	-- The game uses the slider again for other menus.
	slider:AddResetter(function(frame)
		frame:UnregisterCallback(Slider.Event.OnValueChanged, NAME)
		frame:Release()
	end)
end

local function BuildMenu(root)
	local function AddWindowToggle(key, text)
		root:CreateCheckbox(text, function()
			return CW.db.window[key]
		end, function()
			CW.db.window[key] = not CW.db.window[key]
			OnWindowOption()
		end)
	end

	root:CreateTitle(TEXT.window)
	AddSizeSlider(root)
	AddWindowToggle("rememberPosition", TEXT.rememberPosition)
	AddWindowToggle("lockPosition", TEXT.lockPosition)

	root:CreateDivider()
	root:CreateTitle(TEXT.chat)
	root:CreateCheckbox(TEXT.startupMessage, function()
		return CW.db.showLoadedMessage
	end, function()
		CW:SetOption("showLoadedMessage", not CW.db.showLoadedMessage)
	end)
end

local function AddGear()
	local gear = CreateFrame("DropdownButton", nil, window, "UIPanelIconDropdownButtonTemplate")
	gear:SetPoint("TOPRIGHT", -MARGIN, -36)
	-- The menu belongs to a spot on the screen instead of the gear, so that it doesn't move along while its slider
	-- changes the size of the window.
	local spot = CreateFrame("Frame", nil, UIParent)
	gear:SetMenuAnchor(
		AnchorUtil.CreateAnchor(gear.menuPoint, spot, gear.menuRelativePoint, gear.menuPointX, gear.menuPointY)
	)
	gear:SetupMenu(function(_, root) -- also called whenever the menu is opened
		local left, top = gear:GetLeft(), gear:GetTop()
		if left and top then
			local scale = gear:GetEffectiveScale() / UIParent:GetEffectiveScale()
			spot:SetSize(gear:GetWidth() * scale, gear:GetHeight() * scale)
			spot:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * scale, top * scale)
		end
		BuildMenu(root)
	end)
	gear:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(TEXT.menu)
		GameTooltip:Show()
	end)
	gear:SetScript("OnLeave", GameTooltip_Hide)
end

-------------------------------------------------------------------------------
-- Contents
-------------------------------------------------------------------------------

StaticPopupDialogs["CRAFTWARN_RESET"] = {
	text = TEXT.confirmReset,
	button1 = ACCEPT,
	button2 = CANCEL,
	OnAccept = function()
		CW:ResetOptions()
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
}

--- Adds a text that starts at `x`. As below, `y` is one of ROWS.
local function AddText(font, x, y, text)
	local fontString = window:CreateFontString(nil, "ARTWORK", font)
	fontString:SetPoint("LEFT", window, "TOPLEFT", x, -y)
	fontString:SetText(text)
	return fontString
end

--- Adds a text in the middle of one of the three columns.
local function AddCenteredText(font, column, y, text)
	local fontString = window:CreateFontString(nil, "ARTWORK", font)
	fontString:SetPoint("CENTER", window, "TOPLEFT", COLUMNS[column] + BOX_WIDTH / 2, -y)
	fontString:SetText(text)
end

--- Adds a line across the window.
local function AddLine(y)
	local line = window:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 0.15)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", MARGIN, -y)
	line:SetPoint("TOPRIGHT", -MARGIN, -y)
end

--- Shows a tooltip while the player points at a checkbox. It can have a second line.
local function AddTooltip(checkbox, title, text)
	checkbox:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(title)
		if text then
			GameTooltip:AddLine(text, 1, 1, 1, true)
		end
		GameTooltip:Show()
	end)
	checkbox:HookScript("OnLeave", GameTooltip_Hide)
end

--- Adds the checkbox of an option.
local function AddCheckbox(key, x, y)
	local checkbox = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
	checkbox:SetSize(CHECKBOX_SIZE, CHECKBOX_SIZE)
	checkbox:SetPoint("LEFT", window, "TOPLEFT", x, -y)
	checkbox:SetScript("OnClick", function(self)
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		CW:SetOption(key, self:GetChecked())
	end)
	window.checkboxes[key] = checkbox
	return checkbox
end

--- Adds a checkbox with a text next to it, which can be clicked too.
local function AddLabeledCheckbox(key, x, y, label)
	local checkbox = AddCheckbox(key, x, y)
	checkbox.Text:SetFontObject("GameFontHighlight")
	checkbox.Text:SetText(label)
	checkbox:SetHitRectInsets(0, -checkbox.Text:GetStringWidth() - 4, 0, 0)
	return checkbox
end

--- Adds a checkbox in one of the three columns. Only its tooltip says what it is for.
local function AddColumnCheckbox(key, column, y, title)
	AddTooltip(AddCheckbox(key, COLUMNS[column] + (BOX_WIDTH - CHECKBOX_SIZE) / 2, y), title)
end

local function AddPreview()
	AddText("GameFontNormal", MARGIN, ROWS.preview, TEXT.preview)
	local className = AddText("GameFontHighlightSmall", MARGIN, ROWS.className, "")
	local uses = AddText("GameFontDisableSmall", MARGIN, ROWS.uses, "")
	local boxes = {}
	for index, left in ipairs(COLUMNS) do
		boxes[index] = CreateFrame("Frame", nil, window, "InsetFrameTemplate")
		boxes[index]:SetSize(BOX_WIDTH, BOX_HEIGHT)
		boxes[index]:SetPoint("TOPLEFT", left, -BOX_TOP)
	end
	window.UpdatePreview = CW.AddPreview(boxes, className, uses)
end

--- Adds the options for the stat, armor type and weapon type, in the columns below the preview.
local function AddRowOptions()
	for column, heading in ipairs({ TEXT.wrong, TEXT.right, TEXT.none }) do
		AddCenteredText("GameFontNormal", column, ROWS.headings, heading)
	end

	AddText("GameFontNormal", MARGIN, ROWS.primaryStat, TEXT.primaryStat)
	AddColumnCheckbox("enableSpecStatWarning", 1, ROWS.primaryStat, TEXT.wrongStat)
	AddColumnCheckbox("enableSpecStatMatch", 2, ROWS.primaryStat, TEXT.rightStat)
	AddColumnCheckbox("enableNoPrimaryStatInfo", 3, ROWS.primaryStat, TEXT.noStatOrArmor)

	AddText("GameFontNormal", MARGIN, ROWS.armorType, TEXT.armorType)
	AddColumnCheckbox("enableArmorTypeWarning", 1, ROWS.armorType, TEXT.wrongArmor)
	AddColumnCheckbox("enableArmorTypeMatch", 2, ROWS.armorType, TEXT.rightArmor)
	AddCenteredText("GameFontDisable", 3, ROWS.armorType, "-") -- the option above is for both

	AddText("GameFontNormal", MARGIN, ROWS.weaponType, TEXT.weaponType)
	AddColumnCheckbox("enableWeaponTypeWarning", 1, ROWS.weaponType, TEXT.unusableWeapon)
	AddCenteredText("GameFontDisable", 2, ROWS.weaponType, "-")
	AddCenteredText("GameFontDisable", 3, ROWS.weaponType, "-")
end

local function AddOtherOptions()
	AddLine(ROWS.firstLine)
	local embellished = AddLabeledCheckbox("enableEmbellishmentInfo", CHECKBOX_LEFT, ROWS.embellished, TEXT.embellished)
	AddTooltip(embellished, TEXT.embellished, TEXT.embellishedTooltip)

	AddLine(ROWS.secondLine)
	local reopen = AddLabeledCheckbox("autoOpenLastRecipe", CHECKBOX_LEFT, ROWS.reopen, TEXT.reopen)
	AddTooltip(reopen, TEXT.reopen, TEXT.reopenTooltip)
	AddLabeledCheckbox("forgetOnBack", EXCEPTIONS_LEFT, ROWS.reopen, TEXT.notAfterBack)
	AddLabeledCheckbox("forgetOnPlace", EXCEPTIONS_LEFT, ROWS.reopenSecond, TEXT.notAfterPlacing)
end

local function AddResetButton()
	local reset = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
	reset:SetSize(110, 22)
	reset:SetPoint("BOTTOMRIGHT", -MARGIN, 14)
	reset:SetText(TEXT.reset)
	reset:SetScript("OnClick", function()
		StaticPopup_Show("CRAFTWARN_RESET")
	end)
end

--- Shows the current options.
local function Refresh()
	window.UpdatePreview()
	for key, checkbox in pairs(window.checkboxes) do
		checkbox:SetChecked(CW.db[key])
	end
	window.checkboxes.forgetOnBack:SetShown(CW.db.autoOpenLastRecipe)
	window.checkboxes.forgetOnPlace:SetShown(CW.db.autoOpenLastRecipe)
end

--- Puts the addon's icon in the corner of the window, on a circle in the color of the window's background.
local function AddLogo()
	window:SetPortraitToAsset("Interface\\Buttons\\WHITE8X8")
	window:GetPortrait():SetVertexColor(0.26, 0.25, 0.23)
	local icon = window.PortraitContainer:CreateTexture(nil, "OVERLAY", nil, 1)
	icon:SetTexture("Interface\\AddOns\\CraftWarn\\Media\\Icon.tga")
	icon:SetSize(54, 54)
	-- The ring isn't exactly around the portrait, and the sign is in the lower part of its picture.
	icon:SetPoint("CENTER", window:GetPortrait(), -1, 5)
end

local function CreateWindow()
	window = CreateFrame("Frame", NAME, UIParent, "PortraitFrameTemplate")
	window:Hide()
	window:SetTitle(CW.TEXT.title)
	AddLogo()
	window:SetSize(WIDTH, HEIGHT)
	window:SetScale(CW.db.window.size / 100)
	window:SetFrameStrata("HIGH") -- so that it opens on top of the game's options
	window:SetToplevel(true)
	window.checkboxes = {}
	table.insert(UISpecialFrames, NAME) -- lets Escape close the window
	MakeMovable()
	AddGear()
	AddPreview()
	AddRowOptions()
	AddOtherOptions()
	AddResetButton()

	window:HookScript("OnShow", function(self)
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN)
		self:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
		Refresh()
	end)
	window:HookScript("OnHide", function(self)
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE)
		self:UnregisterEvent("PLAYER_SPECIALIZATION_CHANGED")
	end)
	window:HookScript("OnEvent", Refresh)
end

function CW:OpenWindow()
	if not window then
		CreateWindow()
	end
	if not window:IsShown() then
		Place()
		window:Show()
	end
	window:Raise()
end

function CW:ToggleWindow()
	if window and window:IsShown() then
		window:Hide()
	else
		self:OpenWindow()
	end
end

CW:OnSettingsChanged(function()
	if window and window:IsShown() then
		Refresh()
	end
end)
