local CW = CraftWarn

--- Draws the rows. The order form and the preview in the options use the same ones.

local ROWS = 3 -- an item has an armor type or a weapon type, but never both
local ICON_SIZE, ICON_GAP, SPACING = 15, 2, 3

local function OnRowEnter(row)
	GameTooltip:SetOwner(row, "ANCHOR_LEFT")
	GameTooltip:SetText(row.tooltip, 1, 1, 1, 1, true)
	GameTooltip:Show()
end

local function NewRow(parent)
	local row = CreateFrame("Frame", nil, parent)
	row:SetHeight(ICON_SIZE)
	row:EnableMouse(true)
	row:SetScript("OnEnter", OnRowEnter)
	row:SetScript("OnLeave", GameTooltip_Hide)
	row:Hide()

	row.icon = row:CreateTexture(nil, "OVERLAY")
	row.icon:SetSize(ICON_SIZE, ICON_SIZE)
	row.icon:SetPoint("RIGHT")

	row.text = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	row.text:SetWordWrap(false)
	row.text:SetPoint("RIGHT", row.icon, "LEFT", -ICON_GAP, 0)
	return row
end

--- Returns an array of rows without those that are nil, so that nothing leaves a gap.
function CW.CollectRows(...)
	local rows = {}
	for index = 1, select("#", ...) do
		rows[#rows + 1] = (select(index, ...))
	end
	return rows
end

--- Creates the rows below the top right corner of `holder`. Returns a function that shows an array of rows, see
-- Items/ItemAnalysis.lua.
function CW.NewRows(holder)
	local rows = {}
	for index = 1, ROWS do
		local row = NewRow(holder)
		row:SetPoint("TOPRIGHT", 0, -(index - 1) * (ICON_SIZE + SPACING))
		rows[index] = row
	end

	return function(contents)
		for index, row in ipairs(rows) do
			local content = contents[index]
			if content then
				local style = CW.ROW_STYLES[content.state]
				row.icon:SetTexture(style.icon)
				row.icon:SetVertexColor(unpack(style.tint))
				row.text:SetText(content.text)
				row.text:SetTextColor(unpack(style.color))
				-- No wider, because rows catch the mouse, and the items of a recraft are next to them.
				row:SetWidth(row.text:GetStringWidth() + ICON_GAP + ICON_SIZE)
				row.tooltip = content.tooltip
			end
			row:SetShown(content ~= nil)
		end
	end
end
