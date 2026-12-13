-- ============================================================================
-- Neovim — Material You (Matugen live reload) + Liquid Glass + lazy.nvim
-- ============================================================================

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Core options
vim.opt.termguicolors = true
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.signcolumn = "yes"
vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.smartindent = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.clipboard = "unnamedplus"
vim.opt.scrolloff = 6
vim.opt.updatetime = 250
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.laststatus = 3

-- Bootstrap lazy.nvim automatically on first launch
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
    vim.fn.system({
        "git", "clone", "--filter=blob:none",
        "https://github.com/folke/lazy.nvim.git",
        "--branch=stable", lazypath,
    })
end
vim.opt.rtp:prepend(lazypath)

local function apply_matugen()
    package.loaded["matugen_colors"] = nil
    local ok, matugen = pcall(require, "matugen_colors")
    if ok and matugen.apply then
        matugen.apply()
        local has_lualine, lualine = pcall(require, "lualine")
        if has_lualine and matugen.lualine_theme then
            lualine.setup({
                options = {
                    theme = matugen.lualine_theme(),
                    component_separators = { left = "│", right = "│" },
                    section_separators = { left = "", right = "" },
                    globalstatus = true,
                },
                sections = {
                    lualine_a = { { "mode", separator = { left = "", right = "" } } },
                    lualine_b = { "branch", "diff" },
                    lualine_c = { { "filename", path = 1 } },
                    lualine_x = { "diagnostics", "filetype" },
                    lualine_y = { "progress" },
                    lualine_z = { { "location", separator = { left = "", right = "" } } },
                },
            })
        end
    end
end

require("lazy").setup({
    { "nvim-tree/nvim-web-devicons", lazy = true },

    {
        "goolord/alpha-nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        config = function()
            local alpha = require("alpha")
            local dashboard = require("alpha.themes.dashboard")
            dashboard.section.header.val = {
                "                   -`                    ",
                "                  .o+`                   ",
                "                 `ooo/                   ",
                "                `+oooo:                  ",
                "               `+oooooo:                 ",
                "               -+oooooo+:                ",
                "             `/:-:++oooo+:               ",
                "            `/++++/+++++++:              ",
                "           `/++++++++++++++:             ",
                "          `/+++ooooooooooooo/`           ",
                "         ./ooosssso++osssssso+`          ",
                "        .oossssso-````/ossssss+`         ",
                "       -osssssso.      :ssssssso.        ",
                "      :osssssss/        osssso+++.       ",
                "     /ossssssss/        +ssssooo/-       ",
                "   `/ossssso+/:-        -:/+osssso+-     ",
                "  `+sso+:-`                 `.-/+oso:    ",
                " `++:.                           `-/+/   ",
                " .`                                 `/   ",
            }
            dashboard.section.buttons.val = {
                dashboard.button("f", "󰍉  Find file",        "<cmd>Telescope find_files<cr>"),
                dashboard.button("r", "󰄉  Recent files",     "<cmd>Telescope oldfiles<cr>"),
                dashboard.button("g", "󰊄  Live grep",        "<cmd>Telescope live_grep<cr>"),
                dashboard.button("e", "󰙅  File explorer",    "<cmd>Neotree toggle<cr>"),
                dashboard.button("c", "󰒓  Hyprland config",  "<cmd>e ~/.config/hypr/hyprland.lua<cr>"),
                dashboard.button("q", "󰗼  Quit Neovim",      "<cmd>qa<cr>"),
            }
            dashboard.section.footer.val = "Arch Linux • Hyprland Lua • Material You"
            dashboard.section.header.opts.hl = "Keyword"
            dashboard.section.footer.opts.hl = "Comment"
            alpha.setup(dashboard.opts)
        end,
    },

    {
        "nvim-lualine/lualine.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        config = function() apply_matugen() end,
    },

    {
        "nvim-telescope/telescope.nvim",
        dependencies = { "nvim-lua/plenary.nvim" },
        keys = {
            { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find Files" },
            { "<leader>fg", "<cmd>Telescope live_grep<cr>",  desc = "Live Grep" },
            { "<leader>fb", "<cmd>Telescope buffers<cr>",    desc = "Buffers" },
            { "<leader>fr", "<cmd>Telescope oldfiles<cr>",   desc = "Recent Files" },
        },
        opts = {
            defaults = {
                borderchars = { "─", "│", "─", "│", "╭", "╮", "╯", "╰" },
                layout_config = { prompt_position = "top" },
                sorting_strategy = "ascending",
            },
        },
    },

    {
        "nvim-neo-tree/neo-tree.nvim",
        branch = "v3.x",
        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-tree/nvim-web-devicons",
            "MunifTanjim/nui.nvim",
        },
        keys = {
            { "<leader>e", "<cmd>Neotree toggle<cr>", desc = "File Explorer" },
        },
        opts = {
            window = { width = 30 },
            filesystem = {
                filtered_items = { hide_dotfiles = false },
            },
        },
    },

    {
        "lewis6991/gitsigns.nvim",
        opts = {},
    },

    {
        "lukas-reineke/indent-blankline.nvim",
        main = "ibl",
        opts = { indent = { char = "│" }, scope = { enabled = false } },
    },

    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        opts = {},
    },
}, {
    ui = { border = "rounded" },
    checker = { enabled = false },
})

apply_matugen()

-- Keymaps
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })
vim.keymap.set("n", "<C-s>", "<cmd>w<cr>", { desc = "Save file" })

-- Live Matugen color reload (:MatugenReload or SIGUSR1 from rice-theme)
vim.api.nvim_create_user_command("MatugenReload", apply_matugen, {})
vim.api.nvim_create_autocmd("Signal", {
    pattern = "SIGUSR1",
    callback = apply_matugen,
})
