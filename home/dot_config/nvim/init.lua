-- ============================================================================
-- Options
-- ============================================================================
vim.opt.number = true
vim.opt.relativenumber = false
vim.opt.cursorline = true
vim.opt.signcolumn = "yes"
vim.opt.termguicolors = true
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.scrolloff = 8
vim.opt.undofile = true
vim.opt.showmode = false -- shown in lualine
vim.opt.showcmd = false  -- hide raw keycode echoes in bottom-right cmdline

-- ============================================================================
-- Plugins (native Neovim vim.pack)
-- ============================================================================
vim.pack.add({
  "https://github.com/RRethy/base16-nvim",
  "https://github.com/nvim-tree/nvim-web-devicons",
  "https://github.com/nvim-lualine/lualine.nvim",
  "https://github.com/NvChad/nvim-colorizer.lua",
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/echasnovski/mini.pairs",
  "https://github.com/lewis6991/gitsigns.nvim",
}, { confirm = false })

-- ============================================================================
-- Theme (Noctalia matugen) + transparent rounded lualine
-- ============================================================================
local ok, matugen = pcall(require, 'matugen')
if ok then
  matugen.setup()
end
for _, g in ipairs({ "StatusLine", "StatusLineNC" }) do
  local def = vim.api.nvim_get_hl(0, { name = g, link = false })
  def.bg = nil
  def.ctermbg = nil
  vim.api.nvim_set_hl(0, g, def)
end

local lualine_theme = "base16"
local ok_ll, t = pcall(require, "lualine.themes.base16")
if ok_ll and type(t) == "table" then
  for _, mode in pairs(t) do
    if type(mode) == "table" and type(mode.c) == "table" then
      mode.c.bg = "NONE"
    end
  end
  lualine_theme = t
end

require("lualine").setup({
  options = {
    theme = lualine_theme,
    globalstatus = true,
    section_separators = { left = "", right = "" },
    component_separators = "",
  },
  sections = {
    lualine_a = { { "mode", separator = { left = "", right = "" }, right_padding = 2 } },
    lualine_b = { "branch" },
    lualine_c = { { "filename", path = 1 } },
    lualine_x = { "diagnostics" },
    lualine_y = { "progress", "location" },
    lualine_z = {
      {
        function()
          return " " .. os.date("%R")
        end,
        separator = { left = "", right = "" },
        left_padding = 2,
      },
    },
  },
})

-- ============================================================================
-- Editor plugins
-- ============================================================================
require("colorizer").setup({
  filetypes = { "*" },
  user_default_options = {
    names = true,
    RGB = true,
    RRGGBB = true,
    RRGGBBAA = true,
    mode = "background",
  },
})

vim.opt.rtp:append(vim.fn.stdpath("data") .. "/site/pack/core/opt/nvim-treesitter/runtime")
local ok_ts, ts = pcall(require, "nvim-treesitter")
if ok_ts and ts.install then
  ts.install({ "bash", "json", "lua", "markdown", "toml", "yaml" })
end
vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    pcall(vim.treesitter.start, ev.buf)
  end,
})

require("mini.pairs").setup()
require("gitsigns").setup()
