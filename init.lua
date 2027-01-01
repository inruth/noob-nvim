vim.g.mapleader = " "
vim.g.maplocalleader = " "

-----------------------------------------------------------------------
-- 1.  Bootstrap Lazy.nvim
-----------------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
		"https://github.com/folke/lazy.nvim.git", lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out,                            "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-----------------------------------------------------------------------
-- 2.  Global Options & Mappings
-----------------------------------------------------------------------
vim.opt.clipboard = "unnamedplus"
vim.opt.termguicolors = true
vim.opt.timeoutlen = 300
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.undofile = true
vim.opt.signcolumn = "yes"
vim.opt.scrolloff = 8

vim.tbl_flatten = vim.tbl_flatten or function(t)
	return vim.iter(t):flatten():totable()
end

-- nvim-treesitter calls vim.list.unique, which only exists in Neovim 0.12+
vim.list = vim.list or {
	unique = function(t)
		local seen, n = {}, 0
		for i = 1, #t do
			local v = t[i]
			t[i] = nil
			if not seen[v] then
				seen[v] = true
				n = n + 1
				t[n] = v
			end
		end
		return t
	end,
}

vim.keymap.set("n", "<leader>sf", function() Snacks.picker.files({ hidden = true }) end, { desc = "Search Files" })

-----------------------------------------------------------------------
-- 3.  All plugins + config
-----------------------------------------------------------------------
require("lazy").setup({

	-------------------------------------------------------------------
	-- 3-A  CodeCompanion.nvim (Replaces Avante for better Token Control)
	-------------------------------------------------------------------
	{
		"olimorris/codecompanion.nvim",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-treesitter/nvim-treesitter",
			"echasnovski/mini.icons",
		},
		opts = {
			strategies = {
				chat = { adapter = "gemini" },
				inline = { adapter = "gemini" },
			},
			adapters = {
				gemini = function()
					return require("codecompanion.adapters").extend("gemini", {
						env = {
							api_key = "GEMINI_API_KEY", -- Ensure this is exported in your shell
						},
						schema = {
							model = {
								default = "gemini-2.5-pro",
							},
						},
					})
				end,
			},
		},
		keys = {
			{ "<leader>cc", "<cmd>CodeCompanionChat Toggle<cr>", desc = "Toggle AI Chat" },
			{ "<leader>ca", "<cmd>CodeCompanionActions<cr>",     desc = "AI Actions" },
			{ "ga",         "<cmd>CodeCompanionChat Add<cr>",    mode = "v",             desc = "Add selected code to AI Chat" },
		},
	},
	-------------------------------------------------------------------
	-- 3-B  Core & Productivity (NEON UI UPDATED)
	-------------------------------------------------------------------
	{
		"folke/snacks.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			dashboard    = {
				enabled = true,
				preset = {},
				sections = {
					{
						section = "terminal",
						cmd = "chafa " ..
						    vim.fn.expand("~/.config/nvim/dashboard.png") ..
						    " --format=symbols --symbols=block -c full --size=60x17",
						height = 16,
						padding = 2,
					},
					{ section = "keys",   gap = 1, padding = 1 },
					{ section = "startup" },
				},
			},
			explorer     = { enabled = true },
			input        = { enabled = true },
			picker       = { enabled = true, ui_select = true },
			scope        = { enabled = true },
			scroll       = { enabled = true },
			bigfile      = { enabled = true },
			notifier     = { enabled = true },
			quickfile    = { enabled = true },
			statuscolumn = { enabled = true },
			words        = { enabled = true },
			image        = {
				enabled = true,
				doc = { inline = true, render_all = true },
			},
		},
		config = function(_, opts)
			require("snacks").setup(opts)
			vim.ui.input = function(...) return require("snacks").input(...) end
			vim.ui.select = function(...) return require("snacks").picker.select(...) end
		end,
	},
	{
		"zbirenbaum/copilot.lua",
		cmd = "Copilot",
		event = "InsertEnter",
		opts = {
			suggestion = {
				enabled = true,
				auto_trigger = true,
				keymap = { accept = "<M-l>" }, --alt+l
			},
			panel = { enabled = true },
			filetypes = {
				yaml = false,
				markdown = true,
				help = false,
				gitcommit = false,
				gitrebase = false,
				hgcommit = false,
				svn = false,
				cvs = false,
				["."] = false,
				["*"] = true,
			}
		}
	},

	-- FASTFONT PLUGIN
	{
		"inruth/FastFont---nvim-integration",
		opts = {
			-- Customize these to match your exact font names
			filetypes = { "markdown", "text", "org" },
			reading_font = "Fast_Serif",
			coding_font = "JetBrainsMono Nerd Font",
		},
		event = "BufEnter", -- Only load when opening a file to keep startup fast
	},

	-- SPACE COLORSCHEME
	{
		"folke/tokyonight.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			style = "storm", -- Deep blue space theme
			transparent = true,
		}
	},

	{ "nvim-lualine/lualine.nvim",         opts = { style = "storm", transparent = true } },
	{ "williamboman/mason.nvim",           build = ":MasonUpdate",                        opts = {} },
	{
		"williamboman/mason-lspconfig.nvim",
		dependencies = { "mason.nvim", "neovim/nvim-lspconfig" },
		opts = { ensure_installed = { "lua_ls", "pyright", "ts_ls" } },
	},
	{
		"saghen/blink.cmp",
		version = "1.*", -- Release tags ship a prebuilt fuzzy binary
		opts = {
			keymap = { preset = "default" },
			sources = { default = { "lsp", "path", "snippets", "buffer" } },
		},
	},
	{ "lewis6991/gitsigns.nvim", event = { "BufReadPre", "BufNewFile" }, opts = {} },

	{
		"stevearc/conform.nvim",
		cmd = "ConformInfo",
		keys = {
			{
				"<leader>f",
				function() require("conform").format({ async = true, lsp_format = "fallback" }) end,
				desc = "Format buffer",
			},
		},
		config = function()
			require("conform").setup({
				formatters_by_ft = {
					typescript = { "prettier" },
					javascript = { "prettier" },
					html = { "prettier" },
					css = { "prettier" },
					json = { "prettier" },
					markdown = { "prettier" },
					yaml = { "prettier" },
				},
			})
		end,
	},

	{ "akinsho/toggleterm.nvim", version = "*",     opts = { open_mapping = [[<c-\>]], direction = "float" } },
	{ "folke/which-key.nvim",    event = "VeryLazy" },
	{
		"folke/noice.nvim",
		event = "VeryLazy",
		dependencies = { "MunifTanjim/nui.nvim" },
		opts = {
			lsp = {
				override = {
					["vim.lsp.util.convert_input_to_markdown_lines"] = true,
					["vim.lsp.util.stylize_markdown"] = true,
				},
			},
			presets = {
				bottom_search = true,
				command_palette = true,
				long_message_to_split = true,
			},
		},
	},

	{
		"nvim-treesitter/nvim-treesitter",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			require("nvim-treesitter").install({
				"lua", "vim", "vimdoc", "bash", "markdown", "markdown_inline",
				"html", "javascript", "typescript", "tsx", "css", "json",
				"yaml", "python", "go", "rust", "java", "c", "cpp", "regex",
			})
			vim.api.nvim_create_autocmd("FileType", {
				callback = function() pcall(vim.treesitter.start) end,
			})
		end,
	},

	{
		"hrsh7th/nvim-pasta",
		config = function()
			local pasta = require("pasta")
			vim.keymap.set({ "n", "x" }, "p", require("pasta.mapping").p)
			vim.keymap.set({ "n", "x" }, "P", require("pasta.mapping").P)
			pasta.config.indent_fix = true
		end,
	},
})

-----------------------------------------------------------------------
-- 4.  Final UI Tweaks
-----------------------------------------------------------------------
vim.cmd.colorscheme("tokyonight-storm")

-- Neon Glow Highlights for Dashboard
vim.api.nvim_set_hl(0, "SnacksDashboardHeader", { fg = "#BB9AF7", bold = true }) -- Purple
vim.api.nvim_set_hl(0, "SnacksDashboardKey", { fg = "#00F0FF" })                 -- Cyan
vim.api.nvim_set_hl(0, "SnacksDashboardDesc", { fg = "#FF007C" })                -- Pink

local signs = { Error = " ", Warn = " ", Hint = " ", Info = " " }
for type, icon in pairs(signs) do
	local hl = "DiagnosticSign" .. type
	vim.fn.sign_define(hl, { text = icon, texthl = hl, numhl = "" })
end

vim.api.nvim_create_autocmd("BufWritePost", {
	pattern = "*.py",
	callback = function()
		local first_lines = table.concat(vim.api.nvim_buf_get_lines(0, 0, 15, false), "\n")
		if string.find(first_lines, "build123d") then
			vim.fn.jobstart({ "python", vim.fn.expand("%") })
		end
	end,
	desc = "Push build123d geometry to standalone viewer on save"
})
---------------------------------------------------------------------------
-- 6. Keybindings (ALL ORIGINAL LOGIC PRESERVED)
---------------------------------------------------------------------------
local map = vim.keymap.set

map("i", "jk", "<Esc>", { desc = "Exit insert mode" })
map("i", "kj", "<Esc>", { desc = "Exit insert mode" })
map("n", "<C-h>", "<C-w>h", { desc = "Go to left window" })
map("n", "<C-j>", "<C-w>j", { desc = "Go to lower window" })
map("n", "<C-k>", "<C-w>k", { desc = "Go to upper window" })
map("n", "<C-l>", "<C-w>l", { desc = "Go to right window" })
map("n", "<C-Up>", ":resize -2<CR>", { silent = true })
map("n", "<C-Down>", ":resize +2<CR>", { silent = true })
map("n", "<C-Left>", ":vertical resize -2<CR>", { silent = true })
map("n", "<C-Right>", ":vertical resize +2<CR>", { silent = true })
map("v", "<", "<gv", { desc = "Indent out" })
map("v", ">", ">gv", { desc = "Indent in" })
map("n", "<A-j>", ":m .+1<CR>==", { desc = "Move line down" })
map("n", "<A-k>", ":m .-2<CR>==", { desc = "Move line up" })
map("v", "<A-j>", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
map("v", "<A-k>", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })
map("n", "<leader>nh", ":nohlsearch<CR>", { desc = "Clear search highlights" })
map("n", "<S-l>", ":bnext<CR>", { desc = "Next buffer" })
map("n", "<S-h>", ":bprevious<CR>", { desc = "Previous buffer" })
map("n", "<leader>/", function() Snacks.picker.grep() end, { desc = "Search text in project" })
map("n", "<leader>e", function() Snacks.explorer() end, { desc = "File tree" })
map("n", "<leader>ss", function() Snacks.picker.lsp_symbols() end, { desc = "Symbols in file" })
map("n", "gd", function() Snacks.picker.lsp_definitions() end, { desc = "Go to definition" })

---------------------------------------------------------------------------
-- 6. Terminal Management (Logic for 1-9 PRESERVED)
---------------------------------------------------------------------------
for i = 1, 9 do
	map("n", "<leader>t" .. i, "<cmd>" .. i .. "ToggleTerm direction=float<CR>",
		{ desc = "Terminal " .. i .. " (Float)" })
	map("n", "<leader>t" .. i .. "v", "<cmd>" .. i .. "ToggleTerm direction=vertical size=60<CR>",
		{ desc = "Terminal " .. i .. " (Vertical)" })
	map("n", "<leader>t" .. i .. "h", "<cmd>" .. i .. "ToggleTerm direction=horizontal size=12<CR>",
		{ desc = "Terminal " .. i .. " (Horizontal)" })
end
map("n", "<leader>1", "<cmd>1ToggleTerm<CR>", { desc = "Toggle Terminal 1" })
map("n", "<leader>tt", "<cmd>ToggleTerm direction=float<CR>", { desc = "New Float Term" })
map("n", "<leader>tv", "<cmd>ToggleTerm direction=vertical size=60<CR>", { desc = "New Vertical Term" })
map("n", "<leader>th", "<cmd>ToggleTerm direction=horizontal size=12<CR>", { desc = "New Horizontal Term" })
