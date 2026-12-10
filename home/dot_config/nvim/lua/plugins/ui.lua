local function apply_matugen()
  local ok, matugen = pcall(require, "matugen")
  if ok then
    matugen.setup()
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
      opts.options.theme = "base16"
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
