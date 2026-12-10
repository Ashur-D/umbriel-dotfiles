local function get_lualine_theme()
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

local function apply_matugen()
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
end

return {
  {
    "RRethy/base16-nvim",
    lazy = false,
    priority = 1000,
    config = apply_matugen,
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = apply_matugen,
    },
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.theme = get_lualine_theme()
      opts.options.section_separators = { left = "", right = "" }
      opts.options.component_separators = ""

      opts.sections = opts.sections or {}
      opts.sections.lualine_a = {
        { "mode", separator = { left = "" }, right_padding = 2 },
      }
      if opts.sections.lualine_z and #opts.sections.lualine_z > 0 then
        local last = opts.sections.lualine_z[#opts.sections.lualine_z]
        if type(last) == "table" then
          last.separator = { right = "" }
          last.left_padding = 2
        else
          opts.sections.lualine_z[#opts.sections.lualine_z] = {
            last,
            separator = { right = "" },
            left_padding = 2,
          }
        end
      end
    end,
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
}
