-- Temas: o do Neovim segue o do sistema (lua/config/theme.lua escolhe pelo
-- tema ativo no Noctalia). Um plugin por tema embutido do Noctalia; todos
-- lazy, só o ativo carrega (o lazy.nvim carrega o plugin no :colorscheme).
--
-- Fundo transparente: cada tema liga a opção dele (cobre o editor e o que o
-- tema conhece melhor) e o theme.lua tira o fundo do resto em qualquer tema:
-- janelas flutuantes, picker, explorer, abas, statusline. Seleção, linha do
-- cursor e o menu de completar continuam sólidos.
return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = true,
    opts = { transparent_background = true, float = { transparent = true } },
  },
  {
    "folke/tokyonight.nvim",
    lazy = true,
    opts = { style = "night", transparent = true, styles = { sidebars = "transparent", floats = "transparent" } },
  },
  { "ellisonleao/gruvbox.nvim", lazy = true, opts = { transparent_mode = true } },
  { "rebelot/kanagawa.nvim", lazy = true, opts = { transparent = true } },
  { "gbprod/nord.nvim", lazy = true, opts = { transparent = true } },
  { "rose-pine/neovim", name = "rose-pine", lazy = true, opts = { styles = { transparency = true } } },
  { "Mofiqul/dracula.nvim", lazy = true, opts = { transparent_bg = true } },
  { "eldritch-theme/eldritch.nvim", lazy = true, opts = { transparent = true } },
  -- sem opção de transparência: fica toda com o theme.lua
  { "Shatur/neovim-ayu", lazy = true },
  -- reserva para tema sem plugin: paleta do terminal (template "nvim" do Noctalia)
  { "RRethy/base16-nvim", lazy = true },

  -- Statusline com o meio transparente e as pílulas das pontas (modo, branch,
  -- hora) coloridas. O tema vira uma função, que a lualine chama de novo a
  -- cada troca de tema: o "auto" do LazyVim sem o fundo das seções c e x. As
  -- setas de transição entre as seções já nascem certas. No base16 de reserva,
  -- o tema base16 da lualine: o "auto" não acha cor (o fundo é transparente)
  -- e pinta a pílula do meio de preto
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options.theme = function()
        local name = vim.g.colors_name == "noctalia-base16" and "base16" or "auto"
        local theme = require("lualine.utils.loader").load_theme(name)
        for _, mode in pairs(theme) do
          for _, section in ipairs({ "c", "x" }) do
            if type(mode[section]) == "table" then mode[section].bg = "NONE" end
          end
        end
        return theme
      end
    end,
  },

  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        local theme = require("config.theme")
        theme.setup()
        theme.apply()
      end,
    },
  },
}
