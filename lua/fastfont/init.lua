local M = {}

-- Define default configurations
local defaults = {
	filetypes = { "markdown", "text", "org" },
	reading_font = { "Fast_Serif", "Fast_Mono" }, -- the first installed one is used
	coding_font = "JetBrainsMono Nerd Font",
	gui_reading_font = "Fast_Serif:h14",
	gui_coding_font = "JetBrainsMono Nerd Font:h12",
}

-- Base64 encoder for WezTerm user variables
local function b64_encode(data)
	local b='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
	return ((data:gsub('.', function(x) 
		local r,b='',x:byte()
		for i=8,1,-1 do r=r..(b%2^i-b%2^(i-1)>0 and '1' or '0') end
		return r;
	end)..'0000'):gsub('%d%d%d?%d?%d?%d?', function(x)
	if (#x < 6) then return '' end
	local c=0
	for i=1,6 do c=c+(x:sub(i,i)=='1' and 2^(6-i) or 0) end
	return b:sub(c+1,c+1)
end)..({ '', '==', '=' })[#data%3+1])
end

-- Picks the first installed font; nil if none is. Without fc-list it trusts the first name.
local function pick_font(names)
	names = type(names) == "table" and names or { names }
	if vim.fn.executable("fc-list") == 0 then return names[1] end
	local installed = {}
	for _, line in ipairs(vim.fn.systemlist({ "fc-list", ":", "family" })) do
		for family in line:gmatch("[^,]+") do installed[vim.trim(family)] = true end
	end
	for _, name in ipairs(names) do
		if installed[name] then return name end
	end
end

-- An empty font name tells the hook to go back to the terminal's own font
local function send_wezterm(font)
	io.stdout:write("\x1b]1337;SetUserVar=FastFontMode=" .. b64_encode(font) .. "\x07")
	io.stdout:flush()
end

local function in_wezterm()
	return (os.getenv("TERM_PROGRAM") or ""):lower() == "wezterm"
end

local WEZTERM_HOOK = [[
-- [FastFont.nvim Auto-Generated Hook]
do
	local wezterm = require 'wezterm'
	wezterm.on('user-var-changed', function(window, pane, name, value)
		if name ~= 'FastFontMode' then return end
		local overrides = window:get_config_overrides() or {}
		if value ~= '' then
			overrides.font = wezterm.font_with_fallback { value, 'JetBrainsMono Nerd Font' }
		else
			overrides.font = nil
		end
		window:set_config_overrides(overrides)
	end)
end
]]

local function wezterm_config_path()
	local env = os.getenv("WEZTERM_CONFIG_FILE")
	if env and env ~= "" then return env end
	local home = vim.fn.expand("~/.wezterm.lua")
	local xdg = vim.fn.expand("~/.config/wezterm/wezterm.lua")
	if vim.fn.filereadable(home) == 0 and vim.fn.filereadable(xdg) == 1 then return xdg end
	return home
end

-- Copies the bundled Fast_Mono to the user's fonts (Linux), so there is always a reading font
local function install_bundled_font()
	if vim.fn.has("linux") == 0 or pick_font("Fast_Mono") then return end
	local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
	local dir = (os.getenv("XDG_DATA_HOME") or vim.fn.expand("~/.local/share")) .. "/fonts"
	vim.fn.mkdir(dir, "p")
	local ok, err = vim.uv.fs_copyfile(root .. "/fonts/Fast_Mono.ttf", dir .. "/Fast_Mono.ttf")
	if not ok then
		return vim.notify("FastFont: Could not install Fast_Mono: " .. err, vim.log.levels.ERROR)
	end
	if vim.fn.executable("fc-cache") == 1 then vim.fn.system({ "fc-cache", dir }) end
	vim.notify("FastFont: Installed Fast_Mono. Restart WezTerm and Neovim.", vim.log.levels.INFO)
end

-- Puts the hook above the final `return`, since Lua allows nothing after it
local function install_wezterm_hook()
	local path = wezterm_config_path()
	if vim.fn.filereadable(path) == 0 then
		local new = "local wezterm = require 'wezterm'\nlocal config = wezterm.config_builder()\n\n"
			.. WEZTERM_HOOK .. "\nreturn config"
		if vim.fn.writefile(vim.split(new, "\n"), path) ~= 0 then
			return vim.notify("FastFont: Could not write " .. path, vim.log.levels.ERROR)
		end
		return vim.notify("FastFont: Created " .. path, vim.log.levels.INFO)
	end
	local lines = vim.fn.readfile(path)
	local ret
	for i, line in ipairs(lines) do
		if line:find("FastFontMode", 1, true) then
			return vim.notify("FastFont: Hook is already installed in " .. path, vim.log.levels.INFO)
		end
		if line:find("^return%f[^%w_]") then ret = i end
	end
	if not ret then
		return vim.notify("FastFont: No top-level `return` in " .. path .. ", nothing changed", vim.log.levels.ERROR)
	end

	local new = vim.list_slice(lines, 1, ret - 1)
	vim.list_extend(new, vim.split(WEZTERM_HOOK, "\n"))
	vim.list_extend(new, vim.list_slice(lines, ret))
	local ok, err = loadstring(table.concat(new, "\n"))
	if not ok then
		return vim.notify("FastFont: Could not add the hook, nothing changed: " .. err, vim.log.levels.ERROR)
	end

	local backup = path .. ".fastfont-backup"
	if vim.fn.writefile(lines, backup) ~= 0 or vim.fn.writefile(new, path) ~= 0 then
		return vim.notify("FastFont: Could not write " .. path, vim.log.levels.ERROR)
	end
	vim.notify("FastFont: Hook added to " .. path .. " (old version: " .. backup .. ")", vim.log.levels.INFO)
end

local function set_font_mode(is_reading, config)
	local term = os.getenv("TERM_PROGRAM")

	-- GUI Clients
	if vim.fn.has("gui_running") == 1 or vim.g.neovide then
		vim.opt.guifont = is_reading and config.gui_reading_font or config.gui_coding_font

	-- WezTerm
	elseif term and term:lower() == "wezterm" then
		if not config.picked then
			config.picked = { reading = pick_font(config.reading_font), coding = pick_font(config.coding_font) }
		end
		send_wezterm((is_reading and config.picked.reading or config.picked.coding) or "")

	-- Kitty
	elseif term == "kitty" then
		local font = pick_font(is_reading and config.reading_font or config.coding_font)
		if not font then return end
		os.execute("kitty @ set-font-family '" .. font .. "'")
	end
end

-- The setup function lazy.nvim will call
function M.setup(user_opts)
	
	-- Setup command for terminal configuration
	vim.api.nvim_create_user_command("FastFontSetupTerm", function()
		local term = os.getenv("TERM_PROGRAM")

		if term and term:lower() == "wezterm" then
			install_bundled_font()
			install_wezterm_hook()

		elseif term == "kitty" then
			local kitty_path = vim.fn.expand("~/.config/kitty/kitty.conf")
			local f = io.open(kitty_path, "a")
			if f then
				f:write("\n# [FastFont.nvim] Allow font switching\nallow_remote_control yes\n")
				f:close()
				vim.notify("FastFont: Remote control enabled in kitty.conf. Please restart Kitty.", vim.log.levels.INFO)
			else
				vim.notify("FastFont: Could not open kitty.conf", vim.log.levels.ERROR)
			end
		else
			vim.notify("FastFont: Your terminal (" .. tostring(term) .. ") requires manual font setup.", vim.log.levels.WARN)
		end
	end, { desc = "Injects required terminal hooks for FastFont" })

	-- Merge user options with defaults
	local config = vim.tbl_deep_extend("force", defaults, user_opts or {})
	local group = vim.api.nvim_create_augroup("FastFontToggle", { clear = true })

	vim.api.nvim_create_autocmd({"BufEnter", "BufWinEnter"}, {
		group = group,
		callback = function()
			local ft = vim.bo.filetype
			local is_reading_file = false

			for _, v in ipairs(config.filetypes) do
				if ft == v then
					is_reading_file = true
					break
				end
			end

			set_font_mode(is_reading_file, config)
		end,
	})

	if in_wezterm() then
		vim.api.nvim_create_autocmd({ "VimLeave", "VimSuspend" }, {
			group = group,
			callback = function() send_wezterm("") end,
			desc = "Give the shell its own font back",
		})
		vim.api.nvim_create_autocmd("VimResume", {
			group = group,
			callback = function()
				set_font_mode(vim.tbl_contains(config.filetypes, vim.bo.filetype), config)
			end,
		})
	end
end

return M
