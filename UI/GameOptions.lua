local CW = CraftWarn

--- Adds a page to the game's own options.
function CW:AddOptionsPage()
	local page = CreateFrame("Frame")
	page:Hide()
	local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText(self.TEXT.title)
	local text = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
	text:SetText(self.OPTIONS_TEXT.openText)
	local button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
	button:SetSize(140, 24)
	button:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -14)
	button:SetText(self.OPTIONS_TEXT.open)
	button:SetScript("OnClick", function()
		CW:OpenWindow()
	end)

	Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(page, self.TEXT.title))
end
