-- Tema de reserva (lua/config/theme.lua): base16 com as cores do terminal do
-- tema do Noctalia, para tema sem plugin próprio (o "Noctalia", paletas da
-- comunidade e do papel de parede). As cores vêm de
-- ~/.local/state/noctalia/nvim.lua, gerado pelo template "nvim" do Noctalia.
-- Como colorscheme de verdade, responde ao :colorscheme (e ao
-- :TransparentToggle, que reaplica o tema) e dispara o ColorScheme sozinho.
local state = (vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")) .. "/noctalia/nvim.lua"
local ok, palette = pcall(dofile, state)
if not ok or type(palette) ~= "table" or not palette.base16 then
  error("noctalia-base16: sem paleta em " .. state)
end

-- o base16 não limpa as cores do tema anterior (os grupos que ele não define
-- ficariam com elas)
vim.cmd.highlight("clear")
require("base16-colorscheme").setup(palette.base16)
vim.g.colors_name = "noctalia-base16"
