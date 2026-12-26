--- Simulated frames, textures and texts. They only have the methods that the addon uses and that the game has, so
-- calling any other method fails, as in the game.
--
-- Positions are worked out from anchors, sizes and scales like in the game: GetLeft() and the like are correct.

local Widgets = {}

local SCREEN_WIDTH, SCREEN_HEIGHT = 1920, 1080

-------------------------------------------------------------------------------
-- Positions, in units of the screen
-------------------------------------------------------------------------------

local ACROSS = { TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0, TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1 }
local UP = { BOTTOMLEFT = 0, BOTTOM = 0, BOTTOMRIGHT = 0, TOPLEFT = 1, TOP = 1, TOPRIGHT = 1 }

--- Returns the start and size in one direction. `places` has positions by their place within the region, 0 to 1.
local function Resolve(places, size)
	local first, last = 2, -1
	for place in pairs(places) do
		first, last = math.min(first, place), math.max(last, place)
	end
	if first < last then
		size = (places[last] - places[first]) / (last - first)
	end
	return places[first] - first * size, size
end

--- Returns the left and bottom edge, the width and the height, or nil without a position.
function Widgets.Rect(region)
	if region == UIParent then
		return 0, 0, SCREEN_WIDTH, SCREEN_HEIGHT
	end
	local scale = region:GetEffectiveScale()
	local across, up = {}, {}
	for _, anchor in ipairs(region.anchors) do
		local left, bottom, width, height = Widgets.Rect(anchor.relativeTo)
		if not left then
			return nil
		end
		across[ACROSS[anchor.point] or 0.5] = left + (ACROSS[anchor.relativePoint] or 0.5) * width + anchor.x * scale
		up[UP[anchor.point] or 0.5] = bottom + (UP[anchor.relativePoint] or 0.5) * height + anchor.y * scale
	end
	if not next(across) then
		return nil
	end
	local left, width = Resolve(across, region:OwnWidth() * scale)
	local bottom, height = Resolve(up, region:OwnHeight() * scale)
	return left, bottom, width, height
end

-------------------------------------------------------------------------------
-- Classes
-------------------------------------------------------------------------------

local function NewClass(parent)
	local class = {}
	class.__index = class
	return setmetatable(class, parent)
end

local Region = NewClass()
local Texture, FontString, Frame = NewClass(Region), NewClass(Region), NewClass(Region)
local Button = NewClass(Frame)
local CheckButton, DropdownButton = NewClass(Button), NewClass(Button)

local function New(class, kind, parent)
	local region = setmetatable({ kind = kind, parent = parent, anchors = {}, shown = true, alpha = 1 }, class)
	if parent then
		parent.children = parent.children or {}
		table.insert(parent.children, region)
	end
	return region
end

--- "addon" while code of the addon runs, including functions of the game that it calls. What they create then counts as
-- made by the addon, and the game doesn't trust it any more.
Widgets.actor = nil

--- Makes a function run as whoever hands it over now.
function Widgets.Own(callback)
	local owner = Widgets.actor
	return function(...)
		local before = Widgets.actor
		Widgets.actor = owner or before
		local results = { pcall(callback, ...) }
		Widgets.actor = before
		if not results[1] then
			error(results[2], 0)
		end
		return unpack(results, 2)
	end
end

local function Fire(frame, script, ...)
	local handler = frame.scripts and frame.scripts[script]
	if handler then
		handler(frame, ...)
	end
end
Widgets.Fire = Fire

-- Region ---------------------------------------------------------------------

function Region:IsShown()
	return self.shown
end

function Region:IsVisible()
	return self.shown and (not self.parent or self.parent:IsVisible())
end

--- Whether the game tells the frames inside first that they are shown or hidden. The addon mustn't depend on it.
Widgets.tellsChildrenFirst = false

local function Announce(region, script)
	if not Widgets.tellsChildrenFirst then
		Fire(region, script)
	end
	for _, child in ipairs(region.children or {}) do
		if child.shown then
			Announce(child, script)
		end
	end
	if Widgets.tellsChildrenFirst then
		Fire(region, script)
	end
end

function Region:SetShown(shown)
	shown = shown and true or false
	if shown ~= self.shown then
		self.shown = shown
		if not self.parent or self.parent:IsVisible() then
			Announce(self, shown and "OnShow" or "OnHide")
		end
	end
end

function Region:Show()
	self:SetShown(true)
end

function Region:Hide()
	self:SetShown(false)
end

function Region:GetScale()
	return self.scale or 1
end

function Region:GetEffectiveScale()
	return self:GetScale() * (self.parent and self.parent:GetEffectiveScale() or 1)
end

function Region:SetPoint(point, relativeTo, relativePoint, x, y)
	if type(relativeTo) ~= "table" then -- SetPoint(point [, x, y])
		relativeTo, relativePoint, x, y = self.parent, point, relativeTo, relativePoint
	elseif type(relativePoint) ~= "string" then -- SetPoint(point, relativeTo [, x, y])
		relativePoint, x, y = point, relativePoint, x
	end
	assert(relativeTo ~= self, "a region can't be anchored to itself")
	for index, anchor in ipairs(self.anchors) do
		if anchor.point == point then
			table.remove(self.anchors, index)
			break
		end
	end
	table.insert(
		self.anchors,
		{ point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x or 0, y = y or 0 }
	)
end

function Region:ClearAllPoints()
	self.anchors = {}
end

function Region:SetSize(width, height)
	self.width, self.height = width, height
end

function Region:SetWidth(width)
	self.width = width
end

function Region:SetHeight(height)
	self.height = height
end

function Region:OwnWidth()
	return self.width or 0
end

function Region:OwnHeight()
	return self.height or 0
end

function Region:GetWidth()
	local _, _, width = Widgets.Rect(self)
	return width and width / self:GetEffectiveScale() or self:OwnWidth()
end

function Region:GetHeight()
	local _, _, _, height = Widgets.Rect(self)
	return height and height / self:GetEffectiveScale() or self:OwnHeight()
end

function Region:GetLeft()
	local left = Widgets.Rect(self)
	return left and left / self:GetEffectiveScale()
end

function Region:GetTop()
	local left, bottom, _, height = Widgets.Rect(self)
	return left and (bottom + height) / self:GetEffectiveScale()
end

function Region:GetCenter()
	local left, bottom, width, height = Widgets.Rect(self)
	if left then
		local scale = self:GetEffectiveScale()
		return (left + width / 2) / scale, (bottom + height / 2) / scale
	end
end

-- Texture --------------------------------------------------------------------

function Texture:SetTexture(texture, wrapHorizontal, wrapVertical)
	assert(texture, "SetTexture without a texture")
	self.texture, self.atlas, self.color = texture, nil, nil
	self.wrapHorizontal, self.wrapVertical = wrapHorizontal, wrapVertical
end

function Texture:SetAtlas(atlas)
	assert(C_Texture.GetAtlasInfo(atlas), "there is no atlas with the name " .. tostring(atlas))
	self.atlas, self.texture, self.color = atlas, nil, nil
end

function Texture:SetColorTexture(r, g, b, a)
	assert(r and g and b, "SetColorTexture without a color")
	self.color, self.texture, self.atlas = { r, g, b, a or 1 }, nil, nil
end

function Texture:SetVertexColor(r, g, b, a)
	self.vertexColor = { r, g, b, a or 1 }
end

function Texture:SetDesaturated(isDesaturated)
	self.isDesaturated = isDesaturated
end

-- FontString -----------------------------------------------------------------

function FontString:SetText(text)
	assert(self.font, "a font string needs a font before its text")
	self.text = text
end

function FontString:GetText()
	return self.text
end

function FontString:SetFontObject(font)
	self.font = font
end

function FontString:SetTextColor(r, g, b, a)
	self.textColor = { r, g, b, a or 1 }
end

function FontString:SetJustifyH(justify)
	self.justify = justify
end

function FontString:SetWordWrap() end

--- Close to the average width of the game's font.
function FontString:GetStringWidth()
	local text = tostring(self.text or ""):gsub("|[TA].-|[ta]", "xxxx")
	return #text * (self.font:find("Small") and 5.6 or 6.6)
end

function FontString:OwnWidth()
	return self.width or self:GetStringWidth()
end

function FontString:OwnHeight()
	return self.height or self.font:find("Small") and 10 or 12
end

-- Frame ----------------------------------------------------------------------

function Frame:CreateTexture(_, layer, _, sublevel)
	local texture = New(Texture, "Texture", self)
	texture.layer, texture.sublevel = layer or "ARTWORK", sublevel or 0
	return texture
end

function Frame:CreateFontString(_, layer, font)
	local fontString = New(FontString, "FontString", self)
	fontString.layer, fontString.sublevel, fontString.font = layer or "ARTWORK", 0, font
	return fontString
end

function Frame:SetScript(name, script)
	self.scripts[name] = script and Widgets.Own(script)
end

function Frame:HookScript(name, script)
	local original = self.scripts[name]
	script = Widgets.Own(script)
	self.scripts[name] = function(...)
		if original then
			original(...)
		end
		script(...)
	end
end

function Frame:RegisterEvent(event)
	self.events[event] = true
end

function Frame:UnregisterEvent(event)
	self.events[event] = nil
end

function Frame:SetScale(scale)
	self.scale = scale
end

function Frame:SetFrameStrata(strata)
	self.strata = strata
end

function Frame:SetToplevel() end

function Frame:Raise()
	self.isRaised = true
end

function Frame:EnableMouse() end

function Frame:SetMovable(isMovable)
	self.isMovable = isMovable
end

function Frame:SetUserPlaced(isUserPlaced)
	self.isUserPlaced = isUserPlaced
end

function Frame:SetClampedToScreen() end

function Frame:RegisterForDrag() end

function Frame:SetHitRectInsets(...)
	self.hitRectInsets = { ... }
end

function Frame:StartMoving()
	assert(self.isMovable, "the frame isn't movable")
	self.isMoving, self.isUserPlaced = true, true
end

function Frame:StopMovingOrSizing()
	self.isMoving = false
end

-- Button ---------------------------------------------------------------------

function Button:SetEnabled(isEnabled)
	self.isEnabled = isEnabled
end

function Button:IsEnabled()
	return self.isEnabled
end

function Button:SetText(text)
	if not self.label then
		self.label = self:CreateFontString(nil, "ARTWORK", self.font or "GameFontNormal")
		self.label:SetPoint("CENTER")
	end
	self.label:SetText(text)
end

function Button:SetMotionScriptsWhileDisabled(isOn)
	self.motionScriptsWhileDisabled = isOn
end

--- Points at the button like the player does. The game ignores this on a disabled button, unless it is told not to.
function Button:PlayerPoints()
	assert(self:IsVisible(), "the player can't see the button")
	if self.isEnabled or self.motionScriptsWhileDisabled then
		Fire(self, "OnEnter")
	end
end

--- Clicks the button like the player does. The game doesn't have this function under this name.
function Button:PlayerClicks()
	assert(self:IsVisible(), "the player can't see the button")
	if self.isEnabled then
		if self.SetChecked then
			self:SetChecked(not self:GetChecked())
		end
		Fire(self, "OnClick", "LeftButton")
	end
end

function CheckButton:SetChecked(isChecked)
	self.isChecked = isChecked and true or false
end

function CheckButton:GetChecked()
	return self.isChecked
end

-- DropdownButton -------------------------------------------------------------

local Description = {}
Description.__index = Description

local function NewDescription()
	return setmetatable({ entries = {} }, Description)
end

local function AddEntry(description, entry)
	table.insert(description.entries, entry)
	return entry
end

function Description:CreateTitle(text)
	AddEntry(self, { title = text })
end

function Description:CreateDivider()
	AddEntry(self, { isDivider = true })
end

local function CreateChoice(description, kind, text, isSelected, onSelect, data)
	assert(text and isSelected and onSelect, "a choice needs a text and two functions")
	return AddEntry(description, {
		kind = kind,
		text = text,
		IsSelected = function()
			return isSelected(data)
		end,
		Pick = function()
			onSelect(data)
		end,
	})
end

function Description:CreateCheckbox(...)
	return CreateChoice(self, "checkbox", ...)
end

--- Adds a frame from a template. Its initializers have to return its size.
function Description:CreateTemplate(template)
	local entry = { template = template, initializers = {}, resetters = {} }
	function entry:AddInitializer(initializer)
		table.insert(self.initializers, initializer)
	end
	function entry:AddResetter(resetter)
		table.insert(self.resetters, resetter)
	end
	return AddEntry(self, entry)
end

--- Returns the entry with a text. Further texts are for submenus. Pictures at the start of a text are left out.
function Description:Find(text, ...)
	for _, entry in ipairs(self.entries) do
		if entry.text and entry.text:gsub("^|[TA].-|[ta] ", "") == text then
			if ... then
				return entry:Find(...)
			end
			return entry
		end
	end
	error("the menu has no entry " .. text, 2)
end

function DropdownButton:SetupMenu(build)
	self.build = build
	self:GenerateMenu()
end

function DropdownButton:GenerateMenu()
	self.menu = NewDescription()
	self.build(self, self.menu)
end

function DropdownButton:SetMenuAnchor(anchor)
	self.menuAnchor = anchor
end

--- Opens the menu and picks an entry, like the player does.
function DropdownButton:PlayerPicks(...)
	assert(self:IsVisible() and self.isEnabled, "the player can't open the menu")
	self:GenerateMenu()
	self.menu:Find(...).Pick()
end

local Create

--- Opens the menu and returns its first slider.
function DropdownButton:PlayerOpens()
	assert(self:IsVisible() and self.isEnabled, "the player can't open the menu")
	self:GenerateMenu()
	local slider
	for _, entry in ipairs(self.menu.entries) do
		if entry.template then
			entry.frame = Create("Frame", nil, nil, entry.template)
			for _, initialize in ipairs(entry.initializers) do
				local width, height = initialize(entry.frame, entry, self.menu)
				assert(width and height, "without a size, the menu is too small for the frame")
			end
			slider = slider or entry.frame
		end
	end
	return slider
end

--- Closes the menu. The game keeps the frames for other menus, so nothing may be left behind.
function DropdownButton:PlayerCloses()
	for _, entry in ipairs(self.menu.entries) do
		if entry.template then
			for _, reset in ipairs(entry.resetters) do
				reset(entry.frame)
			end
			assert(not next(entry.frame.callbacks) and not entry.frame.isInitialized, "the frame wasn't cleaned up")
		end
	end
end

-------------------------------------------------------------------------------
-- Templates
-------------------------------------------------------------------------------

local TEMPLATES = {
	PortraitFrameTemplate = function(frame)
		frame.isPortraitFrame = true
		frame.CloseButton = Create("Button", nil, frame)
		frame.CloseButton:SetSize(24, 24)
		frame.CloseButton:SetPoint("TOPRIGHT", 1, 0)
		frame.CloseButton:SetScript("OnClick", function()
			frame:Hide()
		end)
		function frame:SetTitle(text)
			self.title = text
		end
		frame.PortraitContainer = Create("Frame", nil, frame)
		frame.PortraitContainer:SetSize(1, 1)
		frame.PortraitContainer:SetPoint("TOPLEFT")
		local portrait = frame.PortraitContainer:CreateTexture(nil, "OVERLAY")
		portrait:SetSize(62, 62)
		portrait:SetPoint("TOPLEFT", -5, 7)
		portrait.isRound = true
		function frame:GetPortrait()
			return portrait
		end
		function frame:SetPortraitToAsset(asset)
			portrait:SetTexture(asset)
		end
	end,
	SquareIconButtonTemplate = function(button)
		button:SetSize(32, 32)
		button.Icon = button:CreateTexture(nil, "ARTWORK")
	end,
	InsetFrameTemplate = function(frame)
		frame.isInset = true
	end,
	UIPanelButtonTemplate = function(button)
		button.isPanelButton = true
	end,
	UICheckButtonTemplate = function(button)
		button:SetSize(32, 32)
		button.isPanelCheckbox = true
		button.Text = button:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		button.Text:SetPoint("LEFT", button, "RIGHT", -2, 0)
	end,
	UIPanelIconDropdownButtonTemplate = function(button)
		button:SetSize(15, 16)
		button.isGear = true
	end,
	MinimalSliderWithSteppersTemplate = function(frame)
		frame.callbacks = {} -- [owner] = function
		function frame:SetEnabled() end
		function frame:Init(value, low, high, steps, formatters)
			self.isInitialized = true
			self.value, self.low, self.high, self.step, self.formatters =
				value, low, high, (high - low) / steps, formatters
			self.topText = formatters[MinimalSliderWithSteppersMixin.Label.Top](value)
		end
		function frame:Release()
			self.isInitialized = false
		end
		function frame:RegisterCallback(event, callback, owner)
			assert(event == "OnValueChanged" and callback and owner)
			self.callbacks[owner] = callback
		end
		function frame:UnregisterCallback(_, owner)
			self.callbacks[owner] = nil
		end
		--- Drags the slider. The value isn't exactly a whole number, as in the game.
		function frame:PlayerSlides(value)
			value = math.max(self.low, math.min(self.high, value))
			self.value = self.low + math.floor((value - self.low) / self.step + 0.5) * self.step - 0.00001
			self.topText = self.formatters[MinimalSliderWithSteppersMixin.Label.Top](self.value)
			for owner, callback in pairs(self.callbacks) do
				callback(owner, self.value)
			end
		end
	end,
}

local CLASSES = {
	Frame = Frame,
	Button = Button,
	CheckButton = CheckButton,
	DropdownButton = DropdownButton,
}

function Create(kind, name, parent, template)
	local frame = New(assert(CLASSES[kind], "unknown kind of frame"), kind, parent)
	frame.name, frame.template, frame.events, frame.scripts = name, template, {}, {}
	if name then
		_G[name] = frame
	end
	if kind ~= "Frame" then
		frame.isEnabled = true
	end
	if kind == "DropdownButton" then
		frame.menuPoint, frame.menuRelativePoint, frame.menuPointX, frame.menuPointY = "TOPLEFT", "BOTTOMLEFT", 0, 0
	end
	if template then
		assert(TEMPLATES[template], "unknown template " .. template)(frame)
	end
	return frame
end
Widgets.Create = Create

return Widgets
