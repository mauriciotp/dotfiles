--!nonstrict
-- Seletor de temas: cada linha tem um ícone com a paleta do tema (fundo e, em
-- volta, vermelho, amarelo, verde, azul e roxo do terminal). A lista, o "current"
-- e a contagem de papéis de parede vêm do `theme-set` sem argumento; escolher
-- roda `theme-set <tema>`.
--
-- As paletas e o apelido dos temas ficam no palettes.luau (compartilhado com o
-- painel de temas).
-- Tema novo sem paleta lá: ícone padrão.

local THEME_SET = noctalia.expandPath("~/.local/bin/theme-set")

-- fundo, vermelho, amarelo, verde, azul, roxo (palettes.luau)
local themes = require("./palettes.luau")
local PALETTES, slug = themes.palettes, themes.slug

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
    table.insert(
      parts,
      string.format(
        '<path d="M32 32 L%.2f %.2f A%d %d 0 0 1 %.2f %.2f Z" fill="%s"/>',
        32 + r * math.cos(a1),
        32 + r * math.sin(a1),
        r,
        r,
        32 + r * math.cos(a2),
        32 + r * math.sin(a2),
        p[i + 2]
      )
    )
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
    local path = dir .. "/" .. slug(name) .. ".svg"
    if noctalia.writeFile(path, svg(p)) then
      icons[name] = path
    end
  end
end

-- "Nord<TAB>current · 3 wallpapers" → resultado do launcher
local function result(line)
  local name, desc = line:match("^([^\t]+)\t?(.*)$")
  if not name then
    return nil
  end
  return { id = name, title = name, subtitle = desc, icon = icons[name] }
end

function onQuery(text)
  local started = noctalia.runAsync({ THEME_SET }, function(res)
    local results = {}
    -- o theme-set falhou: lista vazia, como no painel de temas (themes.luau)
    if res.exitCode == 0 then
      local q = text:lower()
      for line in res.stdout:gmatch("[^\n]+") do
        local r = result(line)
        if r and (q == "" or r.title:lower():find(q, 1, true)) then
          table.insert(results, r)
        end
      end
    end
    launcher.setResults(text, results)
  end)
  -- O runAsync devolve false quando não aceita o comando (já há comandos
  -- demais rodando: 8 por entrada, 32 no Noctalia todo), e aí o callback nunca
  -- vem. Sem isto o launcher ficaria com o resultado da consulta anterior
  if not started then
    launcher.setResults(text, {})
  end
end

function onActivate(id)
  noctalia.runAsync({ THEME_SET, id })
end
