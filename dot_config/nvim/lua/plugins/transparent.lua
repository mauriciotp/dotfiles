-- Transparência em tudo, em qualquer tema (transparent.nvim)
--
-- O Ghostty só deixa translúcido (e com o blur do Hyprland) o fundo padrão do
-- terminal: grupo com cor de fundo fica opaco. O plugin tira o fundo dos
-- grupos abaixo na abertura, a cada troca de tema e a cada arquivo aberto (e
-- repete até 5 s depois, para os grupos que os plugins criam mais tarde).
-- :TransparentToggle liga e desliga (desligado, o tema volta com o fundo dele).
--
-- A statusline é à parte, no tema da lualine (plugins/colorscheme.lua): o
-- prefixo "lualine" do plugin tiraria a cor das pílulas também.

-- plugins do LazyVim que criam grupos sozinhos: Snacks (picker, grep,
-- explorer, notificações, input), abas, which-key, Trouble e Noice
local PREFIXES = { "Snacks", "BufferLine", "WhichKey", "Trouble", "Noice" }

-- dentro dos prefixos, o que marca algo continua com fundo: linha do cursor,
-- seleção, busca, o rótulo do "pick window", o escurecido atrás do picker e a
-- barra de progresso do Noice
local KEEP = { "Cursor", "Sel", "Search", "Match", "PickWin", "Backdrop", "Visual", "Diff", "Progress" }

-- nas abas, só a etiqueta de grupo: a aba ativa (BufferLine*Selected) fica
-- sem fundo, marcada pela barrinha colorida e pelo texto em destaque
local function keep(prefix, name)
  if prefix == "BufferLine" then return name:find("GroupLabel", 1, true) ~= nil end
  for _, k in ipairs(KEEP) do
    if name:find(k, 1, true) then return true end
  end
  return false
end

return {
  {
    "xiyaowong/transparent.nvim",
    lazy = false, -- o README pede: a limpeza tem de rodar desde a abertura
    init = function()
      -- sempre ligado ao abrir (sem isso, vale o último :TransparentToggle,
      -- guardado em ~/.local/share/nvim/transparent_cache; começa desligado)
      vim.g.transparent_enabled = true
    end,
    opts = {
      -- a lista padrão do plugin, sem o CursorLine (a linha do cursor fica)
      groups = {
        "Normal", "NormalNC", "Comment", "Constant", "Special", "Identifier",
        "Statement", "PreProc", "Type", "Underlined", "Todo", "String", "Function",
        "Conditional", "Repeat", "Operator", "Structure", "LineNr", "NonText",
        "SignColumn", "CursorLineNr", "StatusLine", "StatusLineNC", "EndOfBuffer",
      },
      -- janelas flutuantes, barras laterais ("SB" de tokyonight/catppuccin),
      -- dobras, abas e separadores. O menu de completar (Pmenu, blink.cmp)
      -- fica sólido: sem borda, ele se misturaria com o código
      extra_groups = {
        "NormalSB", "SignColumnSB", "NormalFloat", "FloatBorder", "FloatTitle", "FloatFooter",
        "FoldColumn", "Folded", "TabLine", "TabLineFill", "WinBar", "WinBarNC",
        "WinSeparator", "VertSplit", "MsgArea",
      },
      -- a exclusão do plugin é por nome exato: monta a lista a cada limpeza
      exclude_groups = function()
        local out = {}
        for _, prefix in ipairs(PREFIXES) do
          for _, name in ipairs(vim.fn.getcompletion(prefix, "highlight")) do
            if keep(prefix, name) then table.insert(out, name) end
          end
        end
        return out
      end,
    },
    config = function(_, opts)
      local transparent = require("transparent")
      transparent.setup(opts)
      for _, prefix in ipairs(PREFIXES) do
        transparent.clear_prefix(prefix)
      end
    end,
  },
}
