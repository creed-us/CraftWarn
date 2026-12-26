local CW = CraftWarn

local TEXT = CW.TEXT
local MOST_EQUIPPED = 2

--- Returns the row for embellished items, or nil to show nothing.
--
-- `isEmbellished` is whether the crafted item is, and `replacesEmbellished` whether it is a recraft of an embellished
-- item that the player has equipped.
function CW.BuildEmbellishedRow(equipped, inBags, isEmbellished, replacesEmbellished)
	if not CW.db.enableEmbellishmentInfo then
		return nil
	end
	local suffix = inBags > 0 and TEXT.embellishedInBags:format(inBags) or ""

	if isEmbellished then
		local after = equipped + (replacesEmbellished and 0 or 1)
		if after > MOST_EQUIPPED then
			return {
				state = "warning",
				text = TEXT.embellished:format(MOST_EQUIPPED) .. suffix,
				tooltip = TEXT.embellishedCappedTooltip,
			}
		end
		return {
			state = "match",
			text = TEXT.embellished:format(after) .. suffix,
			tooltip = replacesEmbellished and TEXT.embellishedReplacedTooltip or TEXT.embellishedTooltip,
		}
	elseif replacesEmbellished then
		return { state = "info", text = TEXT.embellishmentRemoved, tooltip = TEXT.embellishmentRemovedTooltip }
	elseif inBags > 0 then
		return {
			state = "info",
			text = TEXT.embellished:format(equipped) .. suffix,
			tooltip = TEXT.embellishedCountTooltip,
		}
	end
	return nil
end
