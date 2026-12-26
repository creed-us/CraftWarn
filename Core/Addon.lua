local ADDON_NAME = ...
local CW = CraftWarn

--- Starts the addon.

local ORDERS_ADDON = "Blizzard_ProfessionsCustomerOrders" -- the game loads it when it is needed

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")

local function AddToOrders()
	events:UnregisterEvent("ADDON_LOADED")
	CW:AddWarnings(ProfessionsCustomerOrdersFrame.Form)
	CW:AddLastRecipe(ProfessionsCustomerOrdersFrame)
end

events:SetScript("OnEvent", function(self, event, name)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		if CW.db.showLoadedMessage then
			DEFAULT_CHAT_FRAME:AddMessage(CW.TEXT.loadedMessage:format("|cfc7f03ff" .. CW.TEXT.title .. "|r"))
		end
	elseif name == ADDON_NAME then
		CW:LoadSettings()
		CW:AddOptionsPage()
		self:RegisterEvent("PLAYER_LOGIN")
		if select(2, C_AddOns.IsAddOnLoaded(ORDERS_ADDON)) then
			AddToOrders()
		end
	elseif name == ORDERS_ADDON and CW.db then
		AddToOrders()
	end
end)

SLASH_CRAFTWARN1 = "/craftwarn"
SLASH_CRAFTWARN2 = "/cwarn"
SlashCmdList.CRAFTWARN = function()
	CW:ToggleWindow()
end
