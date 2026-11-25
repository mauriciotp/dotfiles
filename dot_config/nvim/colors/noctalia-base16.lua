-- Tema de reserva (lua/config/theme.lua): base16 com as cores do terminal do
-- tema do Noctalia, para tema sem plugin próprio (o "Noctalia", paletas da
-- comunidade e do papel de parede). Como colorscheme de verdade, responde ao
-- :colorscheme e ao :TransparentToggle (que reaplica o tema).
local theme = require("config.theme")

local palette = theme.palette()
if not (palette and palette.base16) then
  error("noctalia-base16: no palette in " .. theme.palette_file)
end

-- o base16 não limpa o tema anterior: os grupos que ele não define ficariam
-- com as cores de lá
vim.cmd.highlight("clear")
require("base16-colorscheme").setup(palette.base16)
vim.g.colors_name = "noctalia-base16"
