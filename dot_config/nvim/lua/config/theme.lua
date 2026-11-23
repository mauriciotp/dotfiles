-- Tema do Neovim seguindo o do sistema (Noctalia).
--
-- O Neovim usa o plugin do mesmo tema que está ativo no Noctalia
-- (`noctalia msg color-scheme-get`), na variante do modo claro/escuro. Tema
-- sem plugin (o "Noctalia", paletas da comunidade e do papel de parede, ou um
-- tema só escuro no modo claro): base16 com as cores do terminal do tema.
--
-- O modo e as cores vêm de ~/.local/state/noctalia/nvim.lua, gerado pelo
-- template "nvim" do Noctalia (noctalia/templates/nvim.lua). A cada troca de
-- tema o hook dele manda SIGUSR1, e o Neovim aberto troca junto.
local M = {}

-- tema do Noctalia → colorscheme por modo (sem "light": só tem versão escura).
-- As variantes são as que batem com as paletas embutidas do Noctalia 5.6
-- (fundo do terminal conferido tema a tema em 23/11)
local themes = {
  Ayu = { dark = "ayu-dark", light = "ayu-light" },
  Catppuccin = { dark = "catppuccin-mocha", light = "catppuccin-latte" },
  Dracula = { dark = "dracula" },
  Eldritch = { dark = "eldritch" },
  Gruvbox = { dark = "gruvbox", light = "gruvbox" }, -- segue o vim.o.background
  Kanagawa = { dark = "kanagawa-wave", light = "kanagawa-lotus" },
  Nord = { dark = "nord" },
  ["Rosé Pine"] = { dark = "rose-pine-main", light = "rose-pine-dawn" },
  ["Tokyo-Night"] = { dark = "tokyonight-night", light = "tokyonight-day" },
}

local state = (vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")) .. "/noctalia/nvim.lua"

---------------------------------------------------------------------------
-- Transparência em tudo, em qualquer tema
--
-- O Ghostty só deixa translúcido (e com o blur do Hyprland) o fundo padrão do
-- terminal: grupo com cor de fundo fica opaco. A opção de transparência de
-- cada tema só cobre o editor; janelas flutuantes, picker, explorer, abas e
-- barras laterais continuavam pintados. Mesma ideia do transparent.nvim e do
-- plugin/after/transparency.lua do Omarchy (omarchy-nvim): tirar o fundo dos
-- grupos depois de cada troca de tema, e por prefixo nos plugins que criam
-- grupos sozinhos.
---------------------------------------------------------------------------

-- grupos do Neovim (e os "SB" de barra lateral de tokyonight/catppuccin)
local GROUPS = {
  "Normal", "NormalNC", "NormalSB", "NormalFloat", "FloatBorder", "FloatTitle", "FloatFooter",
  "SignColumn", "SignColumnSB", "LineNr", "CursorLineNr", "FoldColumn", "Folded", "EndOfBuffer",
  "StatusLine", "StatusLineNC", "TabLine", "TabLineFill", "WinBar", "WinBarNC",
  "WinSeparator", "VertSplit", "MsgArea",
}

-- plugins do LazyVim: Snacks (picker, grep, explorer, notificações, input),
-- abas, which-key, Trouble e Noice. A statusline (lualine) é no tema dela
-- (plugins/colorscheme.lua): ela cria os grupos das setas só quando o modo
-- muda, depois desta limpeza
local PREFIXES = { "Snacks", "BufferLine", "WhichKey", "Trouble", "Noice" }

-- dentro dos prefixos, o que marca algo continua com fundo: linha do cursor,
-- seleção, busca, o rótulo do "pick window", o escurecido atrás do picker, a
-- etiqueta de grupo das abas e a barra de progresso do Noice
local KEEP = { "Cursor", "Sel", "Search", "Match", "PickWin", "Backdrop", "Visual", "Diff", "GroupLabel", "Progress" }

-- O menu de completar (Pmenu, blink.cmp) fica sólido: sem borda, ele se
-- misturaria com o código

local function clear(name)
  local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
  if hl.bg then
    hl.bg = nil
    vim.api.nvim_set_hl(0, name, hl)
  end
end

local function keep(name)
  for _, k in ipairs(KEEP) do
    if name:find(k, 1, true) then return true end
  end
  return false
end

function M.transparent()
  for _, name in ipairs(GROUPS) do clear(name) end
  for name in pairs(vim.api.nvim_get_hl(0, {})) do
    for _, prefix in ipairs(PREFIXES) do
      if vim.startswith(name, prefix) and not keep(name) then
        clear(name)
        break
      end
    end
  end
end

---------------------------------------------------------------------------

-- "builtin Gruvbox" → "Gruvbox"; nil se o Noctalia não responder (tty, ssh)
local function current_scheme()
  local ok, res = pcall(function()
    return vim.system({ "noctalia", "msg", "color-scheme-get" }, { text = true }):wait(1000)
  end)
  if not ok or res.code ~= 0 or not res.stdout then return nil end
  local source, name = vim.trim(res.stdout):match("^(%S+)%s+(.+)$")
  return source == "builtin" and name or nil
end

function M.apply()
  local ok, palette = pcall(dofile, state)
  if not ok then palette = nil end
  local mode = palette and palette.mode == "light" and "light" or "dark"
  vim.o.background = mode

  local scheme = current_scheme()
  local name = scheme and themes[scheme] and themes[scheme][mode]
  if name and pcall(vim.cmd.colorscheme, name) then return end

  if palette and palette.base16 then
    -- o base16 não limpa as cores do tema anterior (os grupos que ele não
    -- define ficariam com elas)
    vim.cmd.highlight("clear")
    require("base16-colorscheme").setup(palette.base16)
    vim.g.colors_name = "noctalia-base16"
    -- o base16 não dispara o ColorScheme: dispara aqui (transparência, abas)
    vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "noctalia-base16" })
    return
  end

  vim.cmd.colorscheme("catppuccin-mocha") -- Noctalia nunca rodou: o tema de antes
end

-- Uma vez, na abertura: transparência a cada troca de tema e o SIGUSR1
function M.setup()
  if M.signal then return end
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("theme_transparent", { clear = true }),
    callback = function()
      -- agora: as abas e a statusline calculam as cores delas a partir do
      -- Normal e do TabLine já sem fundo. Depois (schedule): o que os plugins
      -- recriaram no ColorScheme deles
      M.transparent()
      vim.schedule(M.transparent)
    end,
  })
  M.signal = vim.uv.new_signal()
  M.signal:start("sigusr1", vim.schedule_wrap(M.apply))
end

return M
