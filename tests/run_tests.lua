--- Runs all specs. From the repository root:
--     lua tests/run_tests.lua
--
-- To run some of them, add a pattern: lua tests/run_tests.lua -p TestWindow
-- Plain Lua can't list a directory, so new spec files have to be added to SPECS.

local SPECS = {
	"toc_spec",
	"addon_spec",
	"settings_spec",
	"warnings_spec",
	"embellishment_spec",
	"lastrecipe_spec",
	"window_spec",
}

package.path = "tests/?.lua;tests/lib/?.lua;tests/support/?.lua;" .. package.path

local luaunit = require("luaunit")
for _, spec in ipairs(SPECS) do
	require(spec)
end
os.exit(luaunit.LuaUnit.run())
