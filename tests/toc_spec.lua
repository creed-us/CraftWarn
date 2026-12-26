--- Tests for the TOC file and the packaging: mistakes in them only show in the game or in a release.

local lu = require("luaunit")
local client = require("client")

local TOC = "CraftWarn.toc"

local function Read(path)
	local file = assert(io.open(path, "rb"))
	local text = file:read("*a")
	file:close()
	return text
end

TestToc = {}

function TestToc:testEveryListedFileExists()
	for _, path in ipairs(client.TocFiles(TOC)) do
		Read(path)
	end
end

function TestToc:testTheFolderNameIsTheSameEverywhere()
	-- The game only finds an addon if its folder and TOC have the same name. The packager takes the folder's name from
	-- .pkgmeta.
	lu.assertEquals(Read(".pkgmeta"):match("package%-as:%s*(%S+)"), "CraftWarn")
	for _, path in ipairs({ TOC, "UI/Window.lua" }) do
		lu.assertEquals(Read(path):match("Interface\\+AddOns\\+([^\\]+)\\"), "CraftWarn")
	end
end

function TestToc:testTheChangelogExists()
	-- Without it, the packager publishes the commit messages instead.
	Read(assert(Read(".pkgmeta"):match("filename:%s*(%S+)")))
end

function TestToc:testTheIconIsAPictureThatTheGameCanLoad()
	local path = Read(TOC):match("## IconTexture: Interface\\AddOns\\CraftWarn\\(%S+)"):gsub("\\", "/")
	lu.assertEquals(#Read(path), 18 + 64 * 64 * 4, "an uncompressed 32-bit TGA has 4 bytes for each pixel")
end
