-- Transparência em tudo, em qualquer tema (transparent.nvim).
--
-- O Ghostty só deixa translúcido (e com o blur do Hyprland) o fundo padrão do
-- terminal: grupo com cor de fundo fica opaco. O plugin tira o fundo dos
-- grupos na abertura, a cada troca de tema e a cada arquivo aberto (e repete
-- até 5 s depois, para os grupos que os plugins criam mais tarde).
-- :TransparentToggle liga e desliga (desligado, o tema volta com o fundo dele).
--
-- A statusline fica à parte, no tema da lualine (plugins/colorscheme.lua).

-- Plugins do LazyVim que criam grupos sozinhos: Snacks (picker, grep,
-- explorer, notificações, input), abas, which-key, Trouble e Noice
local PREFIXES = { "Snacks", "BufferLine", "WhichKey", "Trouble", "Noice" }

-- Dentro dos prefixos, o que marca algo continua com fundo: linha do cursor,
-- seleção, busca, o rótulo do "pick window", o escurecido atrás do picker e a
-- barra de progresso do Noice
local KEEP_PATTERNS = { "Cursor", "Sel", "Search", "Match", "PickWin", "Backdrop", "Visual", "Diff", "Progress" }

--- Se o grupo do prefixo fica com fundo. Nas abas, só a etiqueta de grupo: a
--- aba ativa (BufferLine*Selected) fica sem fundo
---@param prefix string
---@param name string
---@return boolean
local function keeps_background(prefix, name)
  if prefix == "BufferLine" then
    return name:find("GroupLabel", 1, true) ~= nil
  end
  for _, pattern in ipairs(KEEP_PATTERNS) do
    if name:find(pattern, 1, true) then
      return true
    end
  end
  return false
end

--- Grupos que não perdem o fundo. A exclusão do plugin é por nome exato, então
--- a lista é montada a cada limpeza. A linha do cursor fica (o plugin a limpa
--- por padrão)
---@return string[]
local function excluded_groups()
  local groups = { "CursorLine" }
  for _, prefix in ipairs(PREFIXES) do
    for _, name in ipairs(vim.fn.getcompletion(prefix, "highlight")) do
      if keeps_background(prefix, name) then
        table.insert(groups, name)
      end
    end
  end
  return groups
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
      -- além da lista padrão: janelas flutuantes, barras laterais ("SB" do
      -- tokyonight e do catppuccin), dobras, abas e separadores. O menu de
      -- completar (Pmenu, blink.cmp) fica sólido: sem borda, ele se
      -- misturaria com o código
      extra_groups = {
        "NormalSB",
        "SignColumnSB",
        "NormalFloat",
        "FloatBorder",
        "FloatTitle",
        "FloatFooter",
        "FoldColumn",
        "Folded",
        "TabLine",
        "TabLineFill",
        "WinBar",
        "WinBarNC",
        "WinSeparator",
        "VertSplit",
        "MsgArea",
      },
      exclude_groups = excluded_groups,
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
