-- Seletor de temas: cada linha tem um ícone com a paleta do tema (fundo e, em
-- volta, vermelho, amarelo, verde, azul e roxo do terminal). A lista, o "current"
-- e a contagem de papéis de parede vêm do `theme-set` sem argumento; escolher
-- roda `theme-set <tema>`.
--
-- O Noctalia só informa as cores do tema ativo, então as paletas ficam aqui:
-- as cores do terminal (bright) de cada tema embutido do Noctalia 5.6, lidas
-- do tema do Ghostty que ele gera (23/11). Tema novo sem paleta aqui: ícone padrão.

local THEME_SET = noctalia.expandPath("~/.local/bin/theme-set")

-- fundo, vermelho, amarelo, verde, azul, roxo
local PALETTES = {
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

-- Ícone: anel com as 5 cores em fatias e o fundo do tema no meio
local function svg(p)
  local parts = {
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">',
    string.format('<circle cx="32" cy="32" r="31" fill="%s"/>', p[1]),
  }
  local n, r = 5, 30
  for i = 0, n - 1 do
    local a1 = (i / n) * 2 * math.pi - math.pi / 2
    local a2 = ((i + 1) / n) * 2 * math.pi - math.pi / 2
    table.insert(parts, string.format(
      '<path d="M32 32 L%.2f %.2f A%d %d 0 0 1 %.2f %.2f Z" fill="%s"/>',
      32 + r * math.cos(a1), 32 + r * math.sin(a1), r, r,
      32 + r * math.cos(a2), 32 + r * math.sin(a2), p[i + 2]))
  end
  table.insert(parts, string.format('<circle cx="32" cy="32" r="15" fill="%s"/>', p[1]))
  table.insert(parts, "</svg>")
  return table.concat(parts, "\n")
end

-- Os SVG vão para a pasta de dados do plugin a cada carga (são pequenos)
local icons = {}
local dir = noctalia.pluginDataDir()
if dir then
  for name, p in pairs(PALETTES) do
    local path = dir .. "/" .. name:gsub("[^%w]", "-"):lower() .. ".svg"
    if noctalia.writeFile(path, svg(p)) then icons[name] = path end
  end
end

-- "Nord<TAB>current · 3 wallpapers" → resultado do launcher
local function result(line)
  local name, desc = line:match("^([^\t]+)\t?(.*)$")
  if not name then return nil end
  return { id = name, title = name, subtitle = desc, icon = icons[name] }
end

function onQuery(text)
  noctalia.runAsync({ THEME_SET }, function(res)
    local results = {}
    local q = text:lower()
    for line in res.stdout:gmatch("[^\n]+") do
      local r = result(line)
      if r and (q == "" or r.title:lower():find(q, 1, true)) then
        table.insert(results, r)
      end
    end
    launcher.setResults(text, results)
  end)
end

function onActivate(id)
  noctalia.runAsync({ THEME_SET, id })
end
