-- Temas: o do Neovim segue o do sistema (lua/config/theme.lua escolhe pelo
-- tema ativo no Noctalia). Um plugin por tema embutido do Noctalia; todos
-- lazy, só o ativo carrega (o lazy.nvim carrega o plugin no :colorscheme).
--
-- Fundo transparente em todos: o Ghostty só aplica o background-opacity (e o
-- blur do Hyprland atrás dele) ao fundo padrão do terminal; célula com cor de
-- fundo explícita fica opaca. Janelas flutuantes, statusline e seleção
-- continuam sólidas.
return {
  { "catppuccin/nvim", name = "catppuccin", lazy = true, opts = { transparent_background = true } },
  { "folke/tokyonight.nvim", lazy = true, opts = { style = "night", transparent = true } },
  { "ellisonleao/gruvbox.nvim", lazy = true, opts = { transparent_mode = true } },
  { "rebelot/kanagawa.nvim", lazy = true, opts = { transparent = true } },
  { "gbprod/nord.nvim", lazy = true, opts = { transparent = true } },
  { "rose-pine/neovim", name = "rose-pine", lazy = true, opts = { styles = { transparency = true } } },
  { "Mofiqul/dracula.nvim", lazy = true, opts = { transparent_bg = true } },
  { "eldritch-theme/eldritch.nvim", lazy = true, opts = { transparent = true } },
  {
    "Shatur/neovim-ayu",
    main = "ayu",
    lazy = true,
    -- sem opção de transparência: a receita do README (overrides)
    opts = {
      overrides = {
        Normal = { bg = "None" },
        NormalNC = { bg = "None" },
        SignColumn = { bg = "None" },
        FoldColumn = { bg = "None" },
        Folded = { bg = "None" },
        ColorColumn = { bg = "None" },
        VertSplit = { bg = "None" },
      },
    },
  },
  -- reserva para tema sem plugin: paleta do terminal (template "nvim" do Noctalia)
  { "RRethy/base16-nvim", lazy = true },

  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        local theme = require("config.theme")
        theme.apply()
        theme.watch()
      end,
    },
  },
}
