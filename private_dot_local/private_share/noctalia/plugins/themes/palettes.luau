--!nonstrict
-- Paletas dos temas embutidos do Noctalia 5.6 e o apelido de cada tema,
-- compartilhados pelo provedor do launcher (provider.luau) e pelo painel de
-- temas (themes.luau). O Noctalia
-- só informa as cores do tema ativo, então elas ficam aqui: as cores do
-- terminal (bright) de cada tema, lidas do tema do Ghostty que ele gera (23/11).
-- fundo, vermelho, amarelo, verde, azul, roxo
local palettes = {
  ["Ayu"] = { "#0b0e14", "#f07178", "#ffb454", "#aad94c", "#59c2ff", "#d2a6ff" },
  ["Catppuccin"] = { "#1e1e2e", "#f37799", "#ebd391", "#89d88b", "#74a8fc", "#f2aede" },
  ["Dracula"] = { "#282a36", "#ff6e6e", "#ffffa5", "#69ff94", "#d6acff", "#ff92df" },
  ["Eldritch"] = { "#212337", "#f16c75", "#f1fc79", "#69f8b3", "#a48cf2", "#fd92ce" },
  ["Gruvbox"] = { "#282828", "#fb4934", "#fabd2f", "#b8bb26", "#83a598", "#d3869b" },
  ["Kanagawa"] = { "#1f1f28", "#e82424", "#e6c384", "#98bb6c", "#7fb4ca", "#938aa9" },
  ["Noctalia"] = { "#15162e", "#f3a0b0", "#faebb4", "#b8e1b1", "#b9c8f5", "#d5b8ec" },
  ["Nord"] = { "#2e3440", "#bf616a", "#ebcb8b", "#a3be8c", "#81a1c1", "#b48ead" },
  ["Rosé Pine"] = { "#191724", "#eb6f92", "#f6c177", "#31748f", "#9ccfd8", "#c4a7e7" },
  ["Tokyo-Night"] = { "#1a1b26", "#f7768e", "#e0af68", "#9ece6a", "#7aa2f7", "#bb9af7" },
}

-- "Rosé Pine" → "rose-pine": o nome da pasta do tema, que o theme-set monta
-- com o iconv (só o "é" aparece nos nomes de hoje)
local function slug(name)
  return (name:lower():gsub("é", "e"):gsub(" ", "-"))
end

return { palettes = palettes, slug = slug }
