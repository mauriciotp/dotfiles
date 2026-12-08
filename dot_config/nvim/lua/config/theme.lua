-- Tema do Neovim seguindo o do sistema (Noctalia).
--
-- O Neovim usa o plugin do mesmo tema que está ativo no Noctalia, na variante
-- do modo claro ou escuro. Tema sem plugin (o "Noctalia", paletas da
-- comunidade e do papel de parede, ou um tema só escuro no modo claro) cai no
-- noctalia-base16 (colors/noctalia-base16.lua), com as cores do terminal.
--
-- O modo e as cores vêm do arquivo gerado pelo template "nvim" do Noctalia
-- (noctalia/templates/nvim.lua). A cada troca de tema, o hook do template
-- manda SIGUSR1 e o Neovim aberto troca junto.
local M = {}

-- Tema do Noctalia → colorscheme por modo (sem `light`: só tem versão escura).
-- Variantes conferidas contra as paletas embutidas do Noctalia 5.6
---@type table<string, { dark: string, light?: string }>
local THEMES = {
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

M.palette_file = vim.fs.joinpath(vim.env.XDG_STATE_HOME or vim.fs.normalize("~/.local/state"), "noctalia", "nvim.lua")

---@class NoctaliaPalette
---@field mode "dark"|"light"
---@field base16 table<string, string> base00..base0F

--- A paleta gerada pelo Noctalia; nil se ele nunca rodou
---@return NoctaliaPalette?
function M.palette()
  local ok, palette = pcall(dofile, M.palette_file)
  if ok and type(palette) == "table" then
    return palette
  end
end

--- O tema embutido ativo no Noctalia ("builtin Gruvbox" → "Gruvbox"); nil fora
--- da sessão gráfica (tty, ssh) ou com paleta que não é embutida
---@return string?
local function active_scheme()
  if vim.fn.executable("noctalia") == 0 then
    return nil
  end
  local res = vim.system({ "noctalia", "msg", "color-scheme-get" }, { text = true }):wait(1000)
  if res.code ~= 0 then
    return nil
  end
  local source, name = vim.trim(res.stdout or ""):match("^(%S+)%s+(.+)$")
  if source == "builtin" then
    return name
  end
end

function M.apply()
  local palette = M.palette()
  local mode = palette and palette.mode == "light" and "light" or "dark"
  vim.o.background = mode

  local variants = THEMES[active_scheme() or ""] or {}
  if variants[mode] and pcall(vim.cmd.colorscheme, variants[mode]) then
    return
  end
  if pcall(vim.cmd.colorscheme, "noctalia-base16") then -- falha sem a paleta
    return
  end
  vim.cmd.colorscheme("catppuccin-mocha") -- Noctalia nunca rodou: o tema de antes
end

--- Aplica o tema e passa a reaplicá-lo a cada SIGUSR1, pelo autocmd Signal do
--- Neovim (:h Signal). O augroup com clear deixa um autocmd só, mesmo se o
--- setup rodar de novo
function M.setup()
  M.apply()
  vim.api.nvim_create_autocmd("Signal", {
    group = vim.api.nvim_create_augroup("noctalia_theme", { clear = true }),
    pattern = "SIGUSR1",
    callback = function()
      M.apply()
    end,
  })
end

return M
