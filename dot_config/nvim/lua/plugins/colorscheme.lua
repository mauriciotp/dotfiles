-- Temas: o do Neovim segue o do sistema (lua/config/theme.lua escolhe pelo
-- tema ativo no Noctalia). Um plugin por tema embutido do Noctalia; todos
-- lazy, só o ativo carrega (o lazy.nvim carrega o plugin no :colorscheme).
--
-- Fundo transparente: transparent.nvim (plugins/transparent.lua), igual em
-- todos os temas. As opções de transparência dos temas ficam desligadas: o
-- :TransparentToggle desliga reaplicando o tema, que precisa voltar sólido.
return {
  { "catppuccin/nvim", name = "catppuccin", lazy = true },
  { "folke/tokyonight.nvim", lazy = true, opts = { style = "night" } },
  { "ellisonleao/gruvbox.nvim", lazy = true },
  { "rebelot/kanagawa.nvim", lazy = true },
  { "gbprod/nord.nvim", lazy = true },
  { "rose-pine/neovim", name = "rose-pine", lazy = true },
  { "Mofiqul/dracula.nvim", lazy = true },
  { "eldritch-theme/eldritch.nvim", lazy = true },
  { "Shatur/neovim-ayu", lazy = true },
  -- reserva para tema sem plugin: colors/noctalia-base16.lua
  { "RRethy/base16-nvim", lazy = true },

  -- Abas com as cores do tema atual. O LazyVim, quando o Neovim abre no
  -- Catppuccin, fixa nas abas as cores dele (catppuccin.special.bufferline), e
  -- elas não mudavam mais na troca de tema: no Gruvbox, a aba ativa saía com
  -- as cores do Catppuccin. Sem isso, o bufferline tira as cores do tema a
  -- cada troca. A aba ativa fica sem fundo (transparent.nvim): marcada pelo
  -- nome em negrito e pela barrinha à esquerda, na cor de destaque do tema
  -- (a do Function; a padrão some em vários temas)
  {
    "akinsho/bufferline.nvim",
    opts = function(_, opts)
      opts.highlights = {
        indicator_selected = { fg = { attribute = "fg", highlight = "Function" } },
      }
    end,
  },

  -- Statusline transparente, só com as pílulas das pontas: o modo e a hora
  -- (como o lualine-transparent.lua do omarchy-nvim); o prefixo "lualine" do
  -- transparent.nvim tiraria a cor delas também. O tema vira uma função, que a
  -- lualine chama de novo a cada troca de tema (e no :TransparentToggle): o
  -- "auto" do LazyVim sem o fundo das seções b, c, x e y (branch, arquivo,
  -- posição). As setas de transição entre as seções já nascem certas.
  -- No base16 de reserva, o tema base16 da lualine (as cores da paleta): o
  -- "auto" não acha as cores dele
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options.theme = function()
        local name = vim.g.colors_name == "noctalia-base16" and "base16" or "auto"
        local theme = require("lualine.utils.loader").load_theme(name)
        if not vim.g.transparent_enabled then return theme end
        for _, mode in pairs(theme) do
          for _, section in ipairs({ "b", "c", "x", "y" }) do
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
