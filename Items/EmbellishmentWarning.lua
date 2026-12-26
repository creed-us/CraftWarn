local CW = CraftWarn

local TEXT = CW.TEXT
local MOST_EQUIPPED = 2

--- Returns the row for an embellished item.
--
-- `equipped` and `inBags` are how many the player has. `replacesOne` is whether the item is a recraft of an embellished
-- one that the player has equipped.
function CW.BuildEmbellishedRow(equipped, inBags, replacesOne)
	local inBagsText = inBags > 0 and TEXT.embellishedInBags:format(inBags) or ""
	local function Row(state, count, tooltip)
		return { state = state, text = TEXT.embellished:format(count) .. inBagsText, tooltip = tooltip }
	end

	if replacesOne then
		return Row("match", equipped, TEXT.embellishedReplacedTooltip)
	elseif equipped >= MOST_EQUIPPED then
		return Row("warning", MOST_EQUIPPED, TEXT.embellishedCappedTooltip)
	end
	return Row("match", equipped + 1, TEXT.embellishedTooltip)
end

--- Returns the row for a recraft that takes the embellishment off an equipped item.
function CW.BuildEmbellishmentRemovedRow()
	return { state = "info", text = TEXT.embellishmentRemoved, tooltip = TEXT.embellishmentRemovedTooltip }
end
