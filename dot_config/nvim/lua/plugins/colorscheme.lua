-- Temas: o do Neovim segue o do sistema (lua/config/theme.lua escolhe pelo
-- tema ativo no Noctalia). Um plugin por tema embutido do Noctalia, todos
-- lazy: o lazy.nvim carrega só o ativo, no :colorscheme.
--
-- O fundo transparente é do transparent.nvim (plugins/transparent.lua), igual
-- em todos os temas. As opções de transparência dos temas ficam desligadas: o
-- :TransparentToggle desliga reaplicando o tema, que precisa voltar sólido.

--- Tema da lualine: o "auto" (ou o base16, no tema de reserva, cujas cores o
--- "auto" não acha) sem o fundo das seções do meio, como o
--- lualine-transparent.lua do omarchy-nvim. Ficam só as pílulas do modo e da
--- hora. A lualine chama a função de novo a cada troca de tema e no
--- :TransparentToggle. O prefixo "lualine" do transparent.nvim tiraria a cor
--- das pílulas também
local function lualine_theme()
  local name = vim.g.colors_name == "noctalia-base16" and "base16" or "auto"
  local theme = require("lualine.utils.loader").load_theme(name)
  if vim.g.transparent_enabled then
    for _, mode in pairs(theme) do
      for _, section in ipairs({ "b", "c", "x", "y" }) do
        if type(mode[section]) == "table" then
          mode[section].bg = "NONE"
        end
      end
    end
  end
  return theme
end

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
  { "RRethy/base16-nvim", lazy = true }, -- o tema de reserva (colors/noctalia-base16.lua)

  -- Abas com as cores do tema atual. Quando o Neovim abre no Catppuccin, o
  -- LazyVim fixa nas abas as cores dele (catppuccin.special.bufferline), que
  -- não mudavam mais na troca de tema. Função, e não tabela, para substituir
  -- essas cores em vez de mesclar. A aba ativa fica sem fundo
  -- (transparent.nvim), marcada pelo nome em negrito e pela barrinha na cor de
  -- destaque do tema (a do Function: a padrão some em vários temas)
  {
    "akinsho/bufferline.nvim",
    opts = function(_, opts)
      opts.highlights = {
        indicator_selected = { fg = { attribute = "fg", highlight = "Function" } },
      }
    end,
  },

  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options.theme = lualine_theme
    end,
  },

  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        require("config.theme").setup()
      end,
    },
  },
}
