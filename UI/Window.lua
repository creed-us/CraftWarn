local CW = CraftWarn

--- The options window. It is created when it is first opened.

local TEXT = CW.OPTIONS_TEXT
local NAME = "CraftWarnWindow"
local WIDTH, HEIGHT = 512, 372
local MARGIN = 20
local BOX_WIDTH, BOX_HEIGHT, BOX_GAP = 118, 78, 7
local COLUMNS = {} -- the left edges of the three columns
for index = 1, 3 do
	COLUMNS[index] = WIDTH - MARGIN - (4 - index) * BOX_WIDTH - (3 - index) * BOX_GAP
end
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

--- Adds a text whose middle is `y` below the top of the window.
local function AddText(font, x, y, text)
	local fontString = window:CreateFontString(nil, "ARTWORK", font)
	fontString:SetPoint("LEFT", window, "TOPLEFT", x, -y)
	fontString:SetText(text)
	return fontString
end

local function AddLine(y)
	local line = window:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 0.15)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", MARGIN, -y)
	line:SetPoint("TOPRIGHT", -MARGIN, -y)
end

--- Adds the checkbox of an option. Its middle is `y` below the top of the window. `title` and `text` are its tooltip.
local function AddCheckbox(key, x, y, label, title, text)
	local checkbox = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
	checkbox:SetSize(26, 26)
	checkbox:SetPoint("LEFT", window, "TOPLEFT", x, -y)
	if label then
		checkbox.Text:SetFontObject("GameFontHighlight")
		checkbox.Text:SetText(label)
		checkbox:SetHitRectInsets(0, -checkbox.Text:GetStringWidth() - 4, 0, 0)
	end
	checkbox:SetScript("OnClick", function(self)
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		CW:SetOption(key, self:GetChecked())
	end)
	if title then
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
	window.checkboxes[key] = checkbox
end

local function AddContents()
	AddText("GameFontNormal", MARGIN, 72, TEXT.preview)
	local className = AddText("GameFontHighlightSmall", MARGIN, 89, "")
	local uses = AddText("GameFontDisableSmall", MARGIN, 104, "")
	local boxes = {}
	for index, title in ipairs({ TEXT.wrong, TEXT.right, TEXT.none }) do
		local box = CreateFrame("Frame", nil, window, "InsetFrameTemplate")
		box:SetSize(BOX_WIDTH, BOX_HEIGHT)
		box:SetPoint("TOPLEFT", COLUMNS[index], -62)
		boxes[index] = box
		local heading = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		heading:SetPoint("CENTER", window, "TOPLEFT", COLUMNS[index] + BOX_WIDTH / 2, -154)
		heading:SetText(title)
	end
	window.UpdatePreview = CW.AddPreview(boxes, className, uses)

	local function AddToTable(key, column, y, title)
		AddCheckbox(key, COLUMNS[column] + (BOX_WIDTH - 26) / 2, y, nil, title)
	end
	AddText("GameFontNormal", MARGIN, 178, TEXT.primaryStat)
	AddToTable("enableSpecStatWarning", 1, 178, TEXT.wrongStat)
	AddToTable("enableSpecStatMatch", 2, 178, TEXT.rightStat)
	AddToTable("enableNoPrimaryStatInfo", 3, 178, TEXT.noStatOrArmor)
	local nothing = window:CreateFontString(nil, "ARTWORK", "GameFontDisable")
	nothing:SetPoint("CENTER", window, "TOPLEFT", COLUMNS[3] + BOX_WIDTH / 2, -206)
	nothing:SetText("-") -- the option above is for both
	AddText("GameFontNormal", MARGIN, 206, TEXT.armorType)
	AddToTable("enableArmorTypeWarning", 1, 206, TEXT.wrongArmor)
	AddToTable("enableArmorTypeMatch", 2, 206, TEXT.rightArmor)

	AddLine(228)
	AddCheckbox("enableEmbellishmentInfo", MARGIN - 4, 248, TEXT.embellished, TEXT.embellished, TEXT.embellishedTooltip)
	AddLine(268)
	AddCheckbox("autoOpenLastRecipe", MARGIN - 4, 288, TEXT.reopen, TEXT.reopen, TEXT.reopenTooltip)
	AddCheckbox("forgetOnBack", 212, 288, TEXT.notAfterBack)
	AddCheckbox("forgetOnPlace", 212, 314, TEXT.notAfterPlacing)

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
	AddContents()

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
