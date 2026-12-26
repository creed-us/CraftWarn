local CW = CraftWarn

--- The examples at the top of the options window: a wrong item, a right one, and one without a stat and armor type.
-- They have the rows that the order form would show for the player.

local TEXT = CW.OPTIONS_TEXT
local MARGIN = 9

--- Returns what CW.AnalyzeItem would return for the examples.
local function GetExamples()
	local types = Enum.ItemArmorSubclass
	local stat, armor = CW.GetPlayerStat(), CW.GetPlayerArmor()
	local wrongStat = stat == LE_UNIT_STAT_INTELLECT and LE_UNIT_STAT_STRENGTH or LE_UNIT_STAT_INTELLECT
	local wrongArmor = armor == types.Cloth and types.Plate or types.Cloth
	return {
		{ name = TEXT.chest:format(CW.GetArmorName(wrongArmor)), item = { stats = { wrongStat }, armor = wrongArmor } },
		{ name = TEXT.chest:format(CW.GetArmorName(armor)), item = { stats = { stat }, armor = armor } },
		{ name = TEXT.ring, item = { stats = {}, universalSlot = TEXT.ring } },
	}
end

--- Fills one box. Returns a function that shows an example.
local function FillBox(box)
	local name = box:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	name:SetPoint("TOP", 0, -7)
	local nothing = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	nothing:SetPoint("CENTER", 0, -4)
	nothing:SetText(TEXT.showsNothing)
	local holder = CreateFrame("Frame", nil, box)
	holder:SetPoint("TOPLEFT", MARGIN - 4, -23)
	holder:SetPoint("BOTTOMRIGHT", -MARGIN, 0)
	local ShowRows = CW.NewRows(holder)

	return function(example, isEmbellished)
		local embellishedRow
		if isEmbellished and CW.db.enableEmbellishmentInfo then
			embellishedRow = CW.BuildEmbellishedRow(0, 0, false)
		end
		local rows = CW.CollectRows(CW.BuildStatRow(example.item), CW.BuildArmorRow(example.item), embellishedRow)
		name:SetText(example.name)
		nothing:SetShown(#rows == 0)
		ShowRows(rows)
	end
end

--- Fills three boxes with the examples, and the texts `className` and `uses` with what they are compared to. Returns a
-- function that updates everything.
function CW.AddPreview(boxes, className, uses)
	local ShowExample = {}
	for index, box in ipairs(boxes) do
		ShowExample[index] = FillBox(box)
	end

	return function()
		local stat, name, class = CW.GetPlayerStat(), UnitClass("player")
		local color = RAID_CLASS_COLORS[class]
		className:SetText(name)
		className:SetTextColor(color.r, color.g, color.b)
		local armor = CW.GetArmorName(CW.GetPlayerArmor())
		uses:SetText(stat and CW.PRIMARY_STATS[stat].name .. ", " .. armor or armor)
		for index, example in ipairs(GetExamples()) do
			ShowExample[index](example, index == 1)
		end
	end
end
