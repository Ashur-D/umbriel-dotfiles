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
-- Bootstrap lazy.nvim
-- ============================================================================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- ============================================================================
-- Helpers (Noctalia matugen theme + transparent rounded lualine)
-- ============================================================================
local function get_lualine_theme()
  package.loaded["lualine.themes.base16"] = nil
  local ok, theme = pcall(require, "lualine.themes.base16")
  if not ok or type(theme) ~= "table" then
    return "base16"
  end
  for _, mode in pairs(theme) do
    if type(mode) == "table" and type(mode.c) == "table" then
      mode.c.bg = "NONE"
    end
  end
  return theme
end

local function lualine_config()
  return {
    options = {
      theme = get_lualine_theme(),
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
  }
end

local function apply_matugen()
  package.loaded["matugen"] = nil
  local ok, matugen = pcall(require, "matugen")
  if ok then
    matugen.setup()
  end
  for _, g in ipairs({ "StatusLine", "StatusLineNC" }) do
    local def = vim.api.nvim_get_hl(0, { name = g, link = false })
    def.bg = nil
    def.ctermbg = nil
    vim.api.nvim_set_hl(0, g, def)
  end
  if package.loaded["lualine"] then
    pcall(require("lualine").setup, lualine_config())
  end
  if _G.__matugen_signal then
    _G.__matugen_signal:stop()
    _G.__matugen_signal:close()
  end
  local sig = vim.uv.new_signal()
  if sig then
    _G.__matugen_signal = sig
    sig:start("sigusr1", vim.schedule_wrap(apply_matugen))
  end
end

-- ============================================================================
-- Plugins
-- ============================================================================
require("lazy").setup({
  {
    "RRethy/base16-nvim",
    lazy = false,
    priority = 1000,
    config = apply_matugen,
  },
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = lualine_config,
  },
  {
    "NvChad/nvim-colorizer.lua",
    event = "BufReadPre",
    opts = {
      filetypes = { "*" },
      user_default_options = {
        names = true,
        RGB = true,
        RRGGBB = true,
        RRGGBBAA = true,
        mode = "background",
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      local ok, ts = pcall(require, "nvim-treesitter")
      if ok and ts.install then
        ts.install({ "bash", "json", "lua", "markdown", "toml", "yaml" })
      end
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          pcall(vim.treesitter.start, ev.buf)
        end,
      })
    end,
  },
  {
    "echasnovski/mini.pairs",
    event = "InsertEnter",
    opts = {},
  },
  {
    "lewis6991/gitsigns.nvim",
    event = "BufReadPre",
    opts = {},
  },
}, {
  rocks = { enabled = false },
  checker = { enabled = false },
})
