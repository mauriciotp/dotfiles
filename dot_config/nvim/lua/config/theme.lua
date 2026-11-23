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

-- Fundo transparente onde o plugin não tem opção para isso (base16): o
-- Ghostty só deixa translúcido (e com o blur do Hyprland) o fundo padrão
local function clear_bg()
  for _, group in ipairs({ "Normal", "NormalNC", "SignColumn", "LineNr", "EndOfBuffer" }) do
    local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
    hl.bg = nil
    vim.api.nvim_set_hl(0, group, hl)
  end
end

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
    require("base16-colorscheme").setup(palette.base16)
    vim.g.colors_name = "noctalia-base16"
    clear_bg()
    vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "noctalia-base16" })
    return
  end

  vim.cmd.colorscheme("catppuccin-mocha") -- Noctalia nunca rodou: o tema de antes
end

-- SIGUSR1 (hook do template): reaplica. Um handler só, mesmo se recarregado
function M.watch()
  if M.signal then return end
  M.signal = vim.uv.new_signal()
  M.signal:start("sigusr1", vim.schedule_wrap(M.apply))
end

return M
