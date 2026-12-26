local CW = CraftWarn

--- The saved settings: CraftWarnDB has the options, and CraftWarnDB.window those of the options window.

local listeners = {}

--- Calls `listener` after every change of an option.
function CW:OnSettingsChanged(listener)
	listeners[#listeners + 1] = listener
end

local function Notify()
	for _, listener in ipairs(listeners) do
		listener()
	end
end

--- Adds what is missing in `settings`, and replaces values of the wrong type.
local function FillIn(settings, defaults)
	for key, default in pairs(defaults) do
		if type(settings[key]) ~= type(default) then
			settings[key] = default
		end
	end
	return settings
end

--- Reads the saved settings. They are available from the addon's ADDON_LOADED event on.
function CW:LoadSettings()
	local isUpdate = type(CraftWarnDB) == "table"
	CraftWarnDB = isUpdate and CraftWarnDB or {}
	self.db = CraftWarnDB
	if isUpdate and self.db.showLoadedMessage == nil then
		self.db.showLoadedMessage = true -- the message was always on before it had an option
	end
	-- Older versions saved the last recipe.
	self.db.lastOrderContext, self.db.restoreTTLSeconds = nil, nil

	FillIn(self.db, self.DEFAULTS)
	self.db.window = FillIn(type(self.db.window) == "table" and self.db.window or {}, self.WINDOW_DEFAULTS)
end

function CW:SetOption(key, value)
	self.db[key] = value
	Notify()
end

--- Restores the defaults of all options. The window stays where it is.
function CW:ResetOptions()
	for key, default in pairs(self.DEFAULTS) do
		self.db[key] = default
	end
	Notify()
end
