-----------------------------------------------------------------------
-- 1.  Bootstrap Lazy.nvim
-----------------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
    local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", "https://github.com/folke/lazy.nvim.git", lazypath })
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({
            { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
            { out, "WarningMsg" },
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

vim.tbl_flatten = vim.tbl_flatten or function(t)
    return vim.iter(t):flatten():totable()
end

vim.keymap.set('n', 'p', 'p`[v`]=', { noremap = true, silent = true })
vim.keymap.set('n', 'P', 'P`[v`]=', { noremap = true, silent = true })

-----------------------------------------------------------------------
-- 3.  All plugins + config
-----------------------------------------------------------------------
require("lazy").setup({
    -------------------------------------------------------------------
    -- 3-A  Avante.nvim
    -------------------------------------------------------------------
    {
        "yetone/avante.nvim",
        build = vim.fn.has("win32") ~= 0
            and "powershell -ExecutionPolicy Bypass -File Build.ps1 -BuildFromSource false"
            or "make",
        event   = "VeryLazy",
        lazy    = false,
        version = false,
        opts = {
            provider = "gemini",
            providers = {
                gemini = {
                    model = "gemini-2.5-pro",
                    timeout = 30000,
                    max_tokens = 4096,
                    temperature = 0,
                },
            },
        },
        dependencies = {
            "stevearc/dressing.nvim",
            "nvim-lua/plenary.nvim",
            "MunifTanjim/nui.nvim",
            "echasnovski/mini.icons",
            "nvim-tree/nvim-web-devicons",
            {
                "HakonHarnes/img-clip.nvim",
                event = "VeryLazy",
                opts = {
                    default = {
                        embed_image_as_base64 = false,
                        prompt_for_file_name  = false,
                        drag_and_drop         = { insert_mode = true },
                        use_absolute_path      = true,
                    },
                },
            },
            {
                "MeanderingProgrammer/render-markdown.nvim",
                ft = { "markdown", "Avante" },
                opts = function()
                    local latex_bin = vim.fn.expand("~/.local/share/nvim/venv-tools/bin/latex2text")
                    local has_latex = vim.fn.executable(latex_bin) == 1
                    return {
                        file_types = { "markdown", "Avante" },
                        latex = {
                            enabled = true,
                            converter = has_latex and latex_bin or nil,
                        },
                    }
                end,
            },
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
            dashboard = {
                enabled = true,
                preset = {
                    -- SPACE ASCII HEADER
                    header = [[
           .          .           .     .                .       .
    .      .        .      .      .      .     .            .
       .           .        .                     .        .
             .          .            .          .             .
      .        _..._               .           .              .
             .'     '.      .               .             .
    .       /    .-""-\   .          .             .         .
           |    /  _  \  |    .           .           .
           |    | ( ) |  |          .           .        .
    .       \    \ _ /  /    .          .             .
             '.   '--'   .'       .             .            .
        .      '._     _.'    .            .              .
    .             '---'                .            .
        ]],
                },
                sections = {
                    { section = "header", padding = 2 },
                    { section = "keys", gap = 1, padding = 1 },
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
            image = { 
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
                keymap = { accept = "<M-l>" },
            },
            panel = { enabled = true },
        } 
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
    
    { "nvim-lualine/lualine.nvim", opts = { style = "storm", transparent = true } },

    {
        "nvim-neo-tree/neo-tree.nvim",
        branch       = "v3.x",
        dependencies = { "nvim-lua/plenary.nvim", "nvim-tree/nvim-web-devicons", "MunifTanjim/nui.nvim" },
        cmd          = "Neotree",
        opts         = { filesystem = { filtered_items = { visible = true } } },
    },

    { "williamboman/mason.nvim", build = ":MasonUpdate", opts = {} },
    { "williamboman/mason-lspconfig.nvim", dependencies = "mason.nvim", opts = {} },
    { "neovim/nvim-lspconfig", event = "VeryLazy" },
    { "hrsh7th/cmp-nvim-lsp", event = "InsertEnter" },
    { "hrsh7th/nvim-cmp", event = "InsertEnter" },

    {
        "stevearc/conform.nvim",
        event = "BufWritePre",
        config = function()
            require("conform").setup({
                formatters_by_ft = {
                    typescript = { "prettier" }, javascript = { "prettier" },
                    html = { "prettier" }, css = { "prettier" },
                    json = { "prettier" }, markdown = { "prettier" },
                    yaml = { "prettier" },
                },
                format_on_save = { timeout_ms = 2000, lsp_fallback = true },
            })
            vim.keymap.set("n", "<leader>f", function()
                require("conform").format({ async = true, lsp_fallback = true })
            end, { desc = "Format buffer" })
        end,
    },

    { "akinsho/toggleterm.nvim", version = "*", opts = { open_mapping = [[<c-\>]], direction = "float" } },
    { "folke/which-key.nvim", event = "VeryLazy" },
    {
        "folke/noice.nvim",
        event = "VeryLazy",
        dependencies = { "MunifTanjim/nui.nvim" },
        opts = {
            lsp = {
                override = {
                    ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
                    ["vim.lsp.util.stylize_markdown"] = true,
                    ["cmp.entry.get_documentation"] = true,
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
        build = ":TSUpdate", 
        event = "VeryLazy",
        config = function()
            -- Note: Using correct .configs setup
            require("nvim-treesitter.config").setup({
                ensure_installed = { 
                    "lua", "vim", "vimdoc", "bash", "markdown", "markdown_inline", 
                    "html", "javascript", "typescript", "tsx", "css", "json",
                    "yaml", "python", "go", "rust", "java", "c", "cpp", "regex",
                },
                highlight = { enable = true, additional_vim_regex_highlighting = false },
                indent = { enable = true },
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
-- 4.  Final UI Tweaks (NEON OVERRIDES APPLIED)
-----------------------------------------------------------------------
vim.cmd.colorscheme("tokyonight-storm")

-- Neon Glow Highlights for Dashboard
vim.api.nvim_set_hl(0, "SnacksDashboardHeader", { fg = "#BB9AF7", bold = true }) -- Purple
vim.api.nvim_set_hl(0, "SnacksDashboardKey", { fg = "#00F0FF" })                -- Cyan
vim.api.nvim_set_hl(0, "SnacksDashboardDesc", { fg = "#FF007C" })               -- Pink

local signs = { Error = " ", Warn = " ", Hint = " ", Info = " " }
for type, icon in pairs(signs) do
    local hl = "DiagnosticSign" .. type
    vim.fn.sign_define(hl, { text = icon, texthl = hl, numhl = "" })
end

vim.api.nvim_create_autocmd({ "FileType" }, {
  pattern = { "markdown" },
  callback = function() vim.treesitter.start() end,
})


---------------------------------------------------------------------------
-- 6. Keybindings (ALL ORIGINAL LOGIC PRESERVED)
---------------------------------------------------------------------------
local map = vim.keymap.set
vim.g.mapleader = " "
vim.g.maplocalleader = " "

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
map("n", "<Tab>", ":bnext<CR>", { desc = "Next buffer" })
map("n", "<S-Tab>", ":bprevious<CR>", { desc = "Previous buffer" })

---------------------------------------------------------------------------
-- 6. Terminal Management (Logic for 1-9 PRESERVED)
---------------------------------------------------------------------------
for i = 1, 9 do
    map("n", "<leader>t" .. i, "<cmd>" .. i .. "ToggleTerm direction=float<CR>", { desc = "Terminal " .. i .. " (Float)" })
    map("n", "<leader>t" .. i .. "v", "<cmd>" .. i .. "ToggleTerm direction=vertical size=60<CR>", { desc = "Terminal " .. i .. " (Vertical)" })
    map("n", "<leader>t" .. i .. "h", "<cmd>" .. i .. "ToggleTerm direction=horizontal size=12<CR>", { desc = "Terminal " .. i .. " (Horizontal)" })
end
map("n", "<leader>1", "<cmd>1ToggleTerm<CR>", { desc = "Toggle Terminal 1" })
map("n", "<leader>tt", "<cmd>ToggleTerm direction=float<CR>", { desc = "New Float Term" })
map("n", "<leader>tv", "<cmd>ToggleTerm direction=vertical size=60<CR>", { desc = "New Vertical Term" })
map("n", "<leader>th", "<cmd>ToggleTerm direction=horizontal size=12<CR>", { desc = "New Horizontal Term" })
