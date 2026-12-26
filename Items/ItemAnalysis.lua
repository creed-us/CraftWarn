local CW = CraftWarn

--- Compares the stat, armor type and weapon type of an item with what the player uses.

local TEXT, PRIMARY_STATS, PRIMARY_STAT_ORDER = CW.TEXT, CW.PRIMARY_STATS, CW.PRIMARY_STAT_ORDER

--- Returns the primary stat of the player's specialization, or nil without one.
function CW.GetPlayerStat()
	local index = C_SpecializationInfo.GetSpecialization()
	local stat = index and select(6, C_SpecializationInfo.GetSpecializationInfo(index))
	return PRIMARY_STATS[stat] and stat or nil
end

--- Returns the armor type of the player's class.
function CW.GetPlayerArmor()
	local _, class = UnitClass("player")
	return CW.ARMOR_BY_CLASS[class]
end

function CW.GetArmorName(armor)
	return armor and C_Item.GetItemSubClassInfo(Enum.ItemClass.Armor, armor) or TEXT.unknown
end

--- Returns the primary stats that an item always gives, as an array.
local function GetPrimaryStats(itemLink)
	local stats, found = C_Item.GetItemStats(itemLink) or {}, {}
	for _, stat in ipairs(PRIMARY_STAT_ORDER) do
		if (stats[PRIMARY_STATS[stat].key] or 0) > 0 then
			found[#found + 1] = stat
		end
	end
	return found
end

--- Some trinkets give a primary stat only through an effect, which their tooltip describes. Returns whether that is so.
local function HasStatProc(tooltip)
	for _, line in ipairs(tooltip.lines) do
		if line.leftText and line.type ~= Enum.TooltipDataLineType.FlavorText then
			for _, stat in ipairs(PRIMARY_STAT_ORDER) do
				if line.leftText:find(PRIMARY_STATS[stat].name, 1, true) then
					return true
				end
			end
		end
	end
	return false
end

--- Returns what the player's class can't use about a weapon: its type, such as "Axe", or its type only in this hand, such
-- as "Two-Hand Mace". Returns nil if the class can use it.
local function FindUnusableType(tooltip)
	for _, line in ipairs(tooltip.lines) do
		if line.type == Enum.TooltipDataLineType.EquipSlot then
			-- The game says false for what can't be used, and may say nothing while it is loading.
			local hand, weaponType = line.leftText, line.rightText
			if line.isValidItemType == false then
				return weaponType
			elseif line.isValidInvSlot == false then
				return weaponType and hand .. " " .. weaponType or hand
			end
		end
	end
	return nil
end

--- Adds what only the tooltip of an item says, if an option needs it.
local function ReadTooltip(item, itemLink, class)
	local needsProc = #item.stats == 0 and CW.db.enableNoPrimaryStatInfo
	local needsType = class == Enum.ItemClass.Weapon and CW.db.enableWeaponTypeWarning
	local tooltip = (needsProc or needsType) and C_TooltipInfo.GetHyperlink(itemLink)
	if not tooltip then
		return
	end
	item.tooltipID = tooltip.dataInstanceID
	if needsProc then
		item.hasStatProc = HasStatProc(tooltip)
	end
	if needsType then
		item.unusableType = FindUnusableType(tooltip)
	end
end

--- Returns what matters about an item, or nil if it is no gear, such as a potion or a profession tool:
--   stats            its primary stats, or nil while the game is still loading them
--   hasStatProc      whether an effect gives a primary stat
--   armor            its armor type
--   unusableType     see FindUnusableType, only while the option is on
--   universalSlot    the name of its slot, if every class can wear it
--   tooltipID        the number that the game uses to announce changes of the tooltip, if it was read
function CW.AnalyzeItem(itemLink)
	if not C_Item.IsEquippableItem(itemLink) then
		return nil
	end
	local _, _, _, slot, _, class, subclass = C_Item.GetItemInfoInstant(itemLink)
	if class == Enum.ItemClass.Profession then
		return nil
	end
	local item = {
		armor = class == Enum.ItemClass.Armor and subclass or nil,
		universalSlot = CW.UNIVERSAL_SLOTS[slot] and (_G[slot] or TEXT.unknown) or nil,
	}
	if C_Item.IsItemDataCachedByID(itemLink) then
		item.stats = GetPrimaryStats(itemLink)
		ReadTooltip(item, itemLink, class)
	end
	return item
end

-------------------------------------------------------------------------------
-- Rows. Each is a table with the state ("warning", "match" or "info"), text and tooltip, or nil to show nothing.
-------------------------------------------------------------------------------

--- Returns the row for an item without a primary stat.
local function BuildNoStatRow(item)
	if item.hasStatProc then
		return { state = "info", text = TEXT.statProc, tooltip = TEXT.statProcTooltip }
	elseif item.universalSlot then
		return { state = "info", text = TEXT.universal, tooltip = TEXT.universalTooltip }
	end
	return { state = "info", text = TEXT.noStat, tooltip = TEXT.noStatTooltip }
end

--- Returns the names of stats, such as "Strength/Agility".
local function JoinNames(stats)
	local names = {}
	for index, stat in ipairs(stats) do
		names[index] = PRIMARY_STATS[stat].name
	end
	return table.concat(names, "/")
end

function CW.BuildStatRow(item)
	local expected, db = CW.GetPlayerStat(), CW.db
	if not expected or not item.stats then
		return nil
	end

	local expectedName = PRIMARY_STATS[expected].name
	if #item.stats == 0 then
		if db.enableNoPrimaryStatInfo then
			return BuildNoStatRow(item)
		end
	elseif tContains(item.stats, expected) then
		if db.enableSpecStatMatch then
			return { state = "match", text = expectedName, tooltip = TEXT.statMatchTooltip }
		end
	elseif db.enableSpecStatWarning then
		local tooltip = TEXT.statMismatchTooltip:format(expectedName)
		return { state = "warning", text = JoinNames(item.stats), tooltip = tooltip }
	end
	return nil
end

--- Returns the row for an item that every class can wear.
local function BuildUniversalRow(item)
	-- Without a stat, the row about the stat already says "Universal".
	local hasStat = item.stats and (#item.stats > 0 or item.hasStatProc)
	if CW.db.enableNoPrimaryStatInfo and hasStat then
		return { state = "info", text = item.universalSlot, tooltip = TEXT.universalTooltip }
	end
	return nil
end

function CW.BuildArmorRow(item)
	if item.universalSlot then
		return BuildUniversalRow(item)
	end

	-- Weapons, shields and the like have no type to compare.
	local expected, armor, types = CW.GetPlayerArmor(), item.armor, Enum.ItemArmorSubclass
	if not expected or not armor or armor < types.Cloth or armor > types.Plate then
		return nil
	end

	if armor == expected then
		if CW.db.enableArmorTypeMatch then
			return { state = "match", text = CW.GetArmorName(armor), tooltip = TEXT.armorMatchTooltip }
		end
	elseif CW.db.enableArmorTypeWarning then
		local tooltip = TEXT.armorMismatchTooltip:format(CW.GetArmorName(expected))
		return { state = "warning", text = CW.GetArmorName(armor), tooltip = tooltip }
	end
	return nil
end

function CW.BuildWeaponRow(item)
	if item.unusableType then
		return { state = "warning", text = item.unusableType, tooltip = TEXT.weaponTooltip }
	end
	return nil
end
