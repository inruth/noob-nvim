-- Tests for lua/fixnotes.lua. Needs neither Ollama nor plugins; everything is written
-- to a temporary directory. Run from anywhere:
--   nvim --headless -u NONE -l ~/.config/nvim/tests/fixnotes_spec.lua
local root = vim.fs.dirname(vim.fs.dirname(vim.uv.fs_realpath(debug.getinfo(1, "S").source:sub(2))))
vim.opt.rtp:prepend(root)

local tmp = vim.uv.fs_realpath(vim.fn.tempname():match("^(.*)/")) .. "/fixnotes-spec"
vim.env.XDG_CACHE_HOME = tmp .. "/cache" -- keeps the real index out of reach
assert(vim.startswith(vim.fn.stdpath("cache"), tmp), "cache is not redirected, refusing to run")

local notes = {
	serial = [[
# micro-ROS agent cannot open serial port after reboot
Setup: ROS 2 Humble, Ubuntu 22.04
Error: Serial port not found. device: /dev/ttyUSB0
Cause: brltty grabs the USB chip after a reboot
Fix: sudo systemctl mask brltty-udev.service
Didn't work: adding myself to the dialout group
]],
	docker = [[
# Docker build runs out of disk space
Setup: Docker 27.1
Error: no space left on device while writing overlay2 layer
Cause: old build cache was never pruned
Fix: docker builder prune
]],
	template = "# micro-ROS serial port\nSetup: \nError: Serial port not found. device: /dev/ttyUSB0\nCause: \nFix: \nDidn't work: \n",
}
vim.fn.mkdir(tmp .. "/notes", "p")
for name, text in pairs(notes) do
	vim.fn.writefile(vim.split(text, "\n"), tmp .. "/notes/" .. name .. ".md")
end

local fixnotes = require("fixnotes")
local ollama = { url = "http://127.0.0.1:1", used = {} } -- nothing listens on port 1
local TIMEOUT = 500 -- ms, shortened so the timer can be waited for
fixnotes.setup({ dir = tmp .. "/notes", ollama = ollama, timeout = TIMEOUT })

local function names(found)
	return vim.tbl_map(function(note) return vim.fn.fnamemodify(note.path, ":t:r") end, found)
end
local function eq(expected, actual)
	if not vim.deep_equal(expected, actual) then
		error(("expected %s, got %s"):format(vim.inspect(expected), vim.inspect(actual)), 2)
	end
end
local function rank(question) return names(fixnotes.rank(fixnotes._.read_notes(), question)) end
---@return string[] names, integer calls
local function lookup(question)
	local found, calls = nil, 0
	fixnotes.lookup(question, function(result) found, calls = result, calls + 1 end)
	assert(vim.wait(6000, function() return found ~= nil end, 10), "lookup never answered")
	vim.wait(TIMEOUT + 100) -- the timeout must not answer a second time
	return names(found), calls
end

local SERIAL = "Serial port not found. device: /dev/ttyUSB0"
local tests = {
	{ "keywords: a pasted error finds its note", function() eq({ "serial" }, rank(SERIAL)) end },
	{ "keywords: an error line inside a long log finds its note", function()
		local log = {}
		for i = 1, 40 do log[i] = "unrelated" .. i .. " output" .. i .. " token" .. i end
		table.insert(log, 20, "no space left on device while writing overlay2 layer")
		eq({ "docker" }, rank(table.concat(log, "\n")))
	end },
	{ "keywords: an unfilled template is not a note", function()
		local found = names(fixnotes._.read_notes())
		table.sort(found)
		eq({ "docker", "serial" }, found)
	end },
	{ "fallback: Ollama unreachable, keywords still find the note, once", function()
		local vecs, done
		fixnotes._.embed({ "x" }, function(result) vecs, done = result, true end)
		assert(vim.wait(6000, function() return done end, 10), "embed never answered")
		eq(nil, vecs)
		local found, calls = lookup(SERIAL)
		eq({ "serial" }, found)
		eq(1, calls)
	end },
	{ "fallback: Ollama unreachable, unrelated question finds nothing", function()
		eq({}, (lookup("How do I center a div with flexbox in CSS?")))
	end },
	{ "no match: unrelated questions", function()
		eq({}, rank("How do I center a div with flexbox in CSS?"))
		eq({}, rank("Write a Python function that reverses a linked list"))
		eq({}, rank("thanks"))
	end },
	{ "version: a different version warns and names both", function()
		eq("This note was written for ubuntu 22.04, so the fix is untested on ubuntu 24.04.",
			fixnotes._.mismatch("# t\nSetup: Ubuntu 22.04\nFix: x", "broken on Ubuntu 24.04"))
		eq("This note was written for ROS humble, so the fix is untested on ROS jazzy.",
			fixnotes._.mismatch(notes.serial, SERIAL .. " on Jazzy"))
	end },
	{ "version: same, more precise or unnamed version does not warn", function()
		eq(nil, fixnotes._.mismatch(notes.serial, "serial port on ROS 2 Humble, Ubuntu 22.04"))
		eq(nil, fixnotes._.mismatch(notes.serial, "serial port on Ubuntu 22.04.5"))
		eq(nil, fixnotes._.mismatch(notes.serial, "serial port not found"))
		eq(nil, fixnotes._.mismatch(notes.serial, "serial port with Python 3.12"))
	end },
}

local failed = 0
for _, test in ipairs(tests) do
	local ok, err = pcall(test[2])
	if not ok then failed = failed + 1 end
	io.write(ok and "ok    " or "FAIL  ", test[1], ok and "" or "\n      " .. tostring(err), "\n")
end
vim.fn.delete(tmp, "rf")
io.write(("%d passed, %d failed\n"):format(#tests - failed, failed))
os.exit(failed == 0 and 0 or 1)
