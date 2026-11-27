--!nonstrict
-- Cola dos atalhos do Hyprland (SUPER+F1).
--
-- A lista vem do ~/.local/bin/keybinds --tsv: uma linha por atalho, na ordem
-- em que o keybinds.lua os cria, "categoria<TAB>ação<TAB>teclas" (a descrição
-- "Window: close" já vem separada). O script faz o trabalho pesado no jq; aqui
-- só se agrupa e desenha, dentro do limite de CPU de cada chamada do Luau.
--
-- Agrupamento:
--   - categorias na ordem em que aparecem (a do keybinds.lua), em colunas
--     equilibradas pelo número de linhas;
--   - a mesma ação com várias teclas vira uma linha com todas elas;
--   - ações que só mudam por um número numa tecla de 0 a 9 ("go to 1" a
--     "go to 10", SUPER+1 a SUPER+0) viram uma linha: "go to N", "SUPER 1–0".
-- A busca filtra por categoria, ação e teclas. Esc fecha (o host).

local KEYBINDS = noctalia.expandPath("~/.local/bin/keybinds")

local SPACE = 16
local COLUMNS = 3
-- largura fixa: o flexGrow sozinho não divide a linha por igual (as colunas
-- se sobrepunham). 3 × 372 + 2 vãos de 22 cabe nos 1240 do painel, com o
-- padding e a barra de rolagem
local COLUMN_W = 372
local MODS = { SUPER = "Super", CTRL = "Ctrl", ALT = "Alt", SHIFT = "Shift" }

local categories = {} -- { name, entries = { { label, combos = { string } } } }
local query = ""
local loading = true
local failed = false

local function lower(s)
  return string.lower(s or "")
end

-- "SUPER+SHIFT+M" → { prefix = "SUPER+SHIFT", key = "M" }
local function split_combo(combo)
  local prefix, key = combo:match("^(.*)%+([^+]+)$")
  if prefix == nil then
    return { prefix = "", key = combo }
  end
  return { prefix = prefix, key = key }
end

-- Lê o TSV e agrupa (ver o topo)
local function build(stdout)
  local out, by_cat, by_entry = {}, {}, {}
  for line in stdout:gmatch("[^\n]+") do
    local cat, act, combo = line:match("^([^\t]*)\t([^\t]*)\t(.*)$")
    if cat then
      local c = by_cat[cat]
      if c == nil then
        c = { name = cat, entries = {} }
        by_cat[cat] = c
        table.insert(out, c)
      end
      local key = split_combo(combo).key
      local generic = act:gsub("%d+", "N")
      local family = generic ~= act and key:match("^%d$") ~= nil
      local id = cat .. "\0" .. (if family then generic else act)
      local e = by_entry[id]
      if e == nil then
        e = { label = if family then generic else act, family = family, combos = {} }
        by_entry[id] = e
        table.insert(c.entries, e)
      end
      table.insert(e.combos, combo)
    end
  end
  -- família de números com o mesmo modificador: "SUPER+1" … "SUPER+0" → "SUPER+1–0"
  for _, c in ipairs(out) do
    for _, e in ipairs(c.entries) do
      if e.family and #e.combos > 2 then
        local first, last = split_combo(e.combos[1]), split_combo(e.combos[#e.combos])
        local same = true
        for _, combo in ipairs(e.combos) do
          if split_combo(combo).prefix ~= first.prefix then same = false break end
        end
        if same then
          e.combos = { first.prefix .. "+" .. first.key .. "–" .. last.key }
        end
      end
      e.search = lower(c.name .. " " .. e.label .. " " .. table.concat(e.combos, " "))
    end
  end
  return out
end

local render

local function load()
  loading = true
  noctalia.runAsync({ KEYBINDS, "--tsv" }, function(res)
    loading = false
    failed = res == nil or res.exitCode ~= 0
    categories = if failed then {} else build(res.stdout)
    render()
  end)
end

-- Categorias e linhas que casam com a busca: cada palavra precisa aparecer
local function visible()
  local words = {}
  for w in lower(query):gmatch("%S+") do
    table.insert(words, w)
  end
  local out = {}
  for _, c in ipairs(categories) do
    local entries = {}
    for _, e in ipairs(c.entries) do
      local ok = true
      for _, w in ipairs(words) do
        if not e.search:find(w, 1, true) then ok = false break end
      end
      if ok then table.insert(entries, e) end
    end
    if #entries > 0 then
      table.insert(out, { name = c.name, entries = entries })
    end
  end
  return out
end

-- Cores por tipo de tecla (inspiradas no kenn/keybind-cheatsheet): papéis do
-- tema, então seguem o tema atual. Modificadores cheios; as teclas comuns em
-- tons suaves, com a cor do tipo no texto.
local KEY_COLORS = {
  super = { fill = "primary", text = "on_primary" },
  ctrl = { fill = "secondary", text = "on_secondary" },
  shift = { fill = "tertiary", text = "on_tertiary" },
  alt = { fill = "error", text = "on_error" },
  media = { fill = "secondary/0.25", text = "secondary" },
  number = { fill = "tertiary/0.25", text = "tertiary" },
  mouse = { fill = "error/0.2", text = "error" },
  other = { fill = "surface_container_highest", text = "on_surface_variant" },
}
local KEYS_W = 204 -- coluna das teclas: cabe Super Ctrl Alt Shift + tecla

local function key_kind(key)
  if key:match("^Media") then return "media" end
  if key:match("^%d") then return "number" end -- "3", e "1–0" das famílias
  if key:find("Click", 1, true) or key:find("Wheel", 1, true) or key:find("Button", 1, true) then return "mouse" end
  return "other"
end

-- "TAB" → "Tab" (o script põe em maiúsculas o que não tem nome próprio); "F12" fica
local function key_label(key)
  if key:match("^%u%u+$") then
    return key:sub(1, 1) .. key:sub(2):lower()
  end
  return key
end

local function pill(text, kind)
  local c = KEY_COLORS[kind]
  return ui.column({ minWidth = 20, fill = c.fill, radius = 4, paddingH = 6, paddingV = 3, align = "center" }, {
    ui.label({ text = text, color = c.text, fontSize = 12, fontWeight = "bold" }),
  })
end

-- "SUPER+SHIFT+M" → [Super] [Shift] [M], uma pílula por tecla
local function combo_pills(combo)
  local parts = {}
  for part in (combo .. "+"):gmatch("(.-)%+") do
    if part ~= "" then table.insert(parts, part) end
  end
  local pills = {}
  for i, part in ipairs(parts) do
    if i < #parts and MODS[part] then
      table.insert(pills, pill(MODS[part], lower(part)))
    else
      table.insert(pills, pill(key_label(part), key_kind(part)))
    end
  end
  return ui.row({ gap = 3, align = "center" }, pills)
end

-- "terminal" → "Terminal": a descrição vem em minúscula depois do "Apps: "
local function capitalize(s)
  return s:sub(1, 1):upper() .. s:sub(2)
end

-- teclas à esquerda (uma combinação por linha), descrição à direita
local function entry_row(e)
  local keys = {}
  for _, combo in ipairs(e.combos) do
    table.insert(keys, combo_pills(combo))
  end
  return ui.row({ gap = 6, align = "center", paddingV = 1 }, {
    ui.column({ width = KEYS_W, gap = 3 }, keys),
    ui.label({ text = capitalize(e.label), fontSize = 13, fontWeight = "bold", color = "on_surface", maxLines = 2, flexGrow = 1 }),
  })
end

local function section(c)
  local rows = {
    ui.row({ align = "center", gap = SPACE / 2 }, {
      ui.label({ text = string.upper(c.name), fontSize = 14, fontWeight = "bold", color = "primary" }),
      ui.label({ text = tostring(#c.entries), fontSize = 12, color = "on_surface_variant" }),
    }),
    ui.separator({ color = "outline_variant", thickness = 1, spacing = 1 }),
  }
  for _, e in ipairs(c.entries) do
    table.insert(rows, entry_row(e))
  end
  return ui.column({ gap = 3, paddingV = 3 }, rows)
end

-- Distribui as categorias em colunas: cada uma vai para a mais curta, na ordem
local function columns(list)
  local cols, heights = {}, {}
  for i = 1, COLUMNS do
    cols[i], heights[i] = {}, 0
  end
  for _, c in ipairs(list) do
    local best = 1
    for i = 2, COLUMNS do
      if heights[i] < heights[best] then best = i end
    end
    table.insert(cols[best], section(c))
    heights[best] += #c.entries + 2 -- o título e o respiro contam
  end
  local out = {}
  for i = 1, COLUMNS do
    table.insert(out, ui.column({ gap = SPACE / 2, width = COLUMN_W }, cols[i]))
  end
  return out
end

render = function()
  local list = visible()
  local total = 0
  for _, c in ipairs(list) do
    total += #c.entries
  end

  local header = ui.row({ align = "center", gap = SPACE / 2 }, {
    ui.glyph({ name = "keyboard", size = 20, color = "primary" }),
    ui.label({ text = "Keybinds", fontSize = 16, fontWeight = "bold", color = "on_surface" }),
    ui.spacer({ width = SPACE }),
    ui.glyph({ name = "search", size = 18, color = "on_surface_variant" }),
    ui.input({
      key = "search",
      placeholder = "Search keys, actions and categories...",
      value = query,
      frameVisible = false,
      focus = true,
      flexGrow = 1,
      onChange = "onSearchChange",
    }),
    ui.label({ text = if loading then "" else `{total} actions`, fontSize = 13, color = "on_surface_variant" }),
  })

  local body
  if loading or failed or #list == 0 then
    local text = if loading then "Loading..." elseif failed then "Could not read keybinds (~/.local/bin/keybinds --tsv)" else "No matches"
    body = ui.column({ flexGrow = 1, align = "center", justify = "center" }, {
      ui.label({ text = text, color = "on_surface_variant" }),
    })
  else
    body = ui.scroll({ flexGrow = 1 }, {
      ui.row({ gap = 22, align = "start" }, columns(list)),
    })
  end

  panel.render(ui.column({ flexGrow = 1, gap = SPACE, align = "stretch" }, {
    header,
    ui.separator({}),
    body,
  }))
end

function onOpen(_context)
  query = ""
  render()
  -- relê a cada abertura: um atalho novo aparece sem reiniciar o Noctalia
  load()
end

function onSearchChange(value)
  query = value
  render()
end
