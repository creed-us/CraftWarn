local CW = CraftWarn

--- Keeps the rows on the order form up to date.

local ShowRows -- shows rows on the form, see CW.NewRows
local isQueued = false
local requested = {} -- [itemID] = true once the game was asked to load an item
local tooltipID -- the tooltip that the current rows depend on

--- Returns the order form while the player can see it.
local function GetForm()
	local form = ProfessionsCustomerOrdersFrame and ProfessionsCustomerOrdersFrame.Form
	return form and form:IsVisible() and form or nil
end

--- Returns a link of the item that the order would result in, with the chosen reagents.
local function GetOutputLink(form)
	local output = C_TradeSkillUI.GetRecipeOutputItemData(
		form.order.spellID,
		form.transaction:CreateCraftingReagentInfoTbl(),
		form.recraftGUID
	)
	return output and output.hyperlink
end

--- Returns whether the order is a recraft of an embellished item that the player has equipped.
local function ReplacesEmbellished(form)
	local location = form.recraftGUID and C_Item.GetItemLocation(form.recraftGUID)
	if not location or not location:IsEquipmentSlot() then
		return false
	end
	local itemLink = C_Item.GetItemLinkByGUID(form.recraftGUID)
	return itemLink ~= nil and CW.IsEmbellished(itemLink)
end

--- Returns the rows for the order that the player is writing. Orders that were already placed have none.
local function BuildRows(form)
	local order = form.order
	if not order or order.orderID or not order.spellID or not form.transaction then
		return {}
	end
	local itemLink = GetOutputLink(form)
	local item = itemLink and CW.AnalyzeItem(itemLink)
	if not item then
		return {}
	end

	tooltipID = item.tooltipID
	if not item.stats then
		local itemID = C_Item.GetItemInfoInstant(itemLink)
		if not requested[itemID] then
			requested[itemID] = true
			C_Item.RequestLoadItemDataByID(itemLink)
		end
	end

	local rows = {}
	local equipped, inBags = CW.CountEmbellished()
	-- Leaves no gaps for rows that show nothing.
	for _, row in ipairs({
		CW.BuildStatRow(item) or false,
		CW.BuildArmorRow(item) or false,
		CW.BuildEmbellishedRow(equipped, inBags, CW.IsEmbellished(itemLink), ReplacesEmbellished(form)) or false,
	}) do
		if row then
			rows[#rows + 1] = row
		end
	end
	return rows
end

--- Updates the rows in the next frame. The form often changes several times in a row.
function CW:QueueRefresh()
	if isQueued or not GetForm() then
		return
	end
	isQueued = true
	C_Timer.After(0, function()
		isQueued = false
		local form = GetForm()
		if form then
			ShowRows(BuildRows(form))
		end
	end)
end

local EVENTS = {
	"PLAYER_SPECIALIZATION_CHANGED",
	"PLAYER_EQUIPMENT_CHANGED",
	"BAG_UPDATE_DELAYED",
	"ITEM_DATA_LOAD_RESULT",
	"TOOLTIP_DATA_UPDATE",
}

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, id)
	if event == "ITEM_DATA_LOAD_RESULT" and not requested[id] then
		return
	elseif event == "TOOLTIP_DATA_UPDATE" and (not tooltipID or id ~= tooltipID) then
		return
	elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "BAG_UPDATE_DELAYED" then
		CW.ForgetEmbellished()
	end
	CW:QueueRefresh()
end)

--- Adds the rows below the star at the top of the form.
function CW:AddWarnings(form)
	local holder = CreateFrame("Frame", nil, form)
	holder:SetSize(1, 1)
	holder:SetPoint("TOPRIGHT", form.FavoriteButton, "BOTTOMRIGHT", 0, -10)
	ShowRows = CW.NewRows(holder)

	form:HookScript("OnShow", function()
		CW.ForgetEmbellished()
		wipe(requested)
		for _, event in ipairs(EVENTS) do
			events:RegisterEvent(event)
		end
		CW:QueueRefresh()
	end)
	form:HookScript("OnHide", function()
		for _, event in ipairs(EVENTS) do
			events:UnregisterEvent(event)
		end
		ShowRows({})
	end)
	-- Blizzard calls this after every change of the order: recipe, reagents, recipient and commission.
	hooksecurefunc(form, "UpdateListOrderButton", function()
		CW:QueueRefresh()
	end)
	CW:OnSettingsChanged(function()
		CW:QueueRefresh()
	end)
end
