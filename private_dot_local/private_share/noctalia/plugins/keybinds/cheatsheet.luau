--!nonstrict
-- Cola dos atalhos do Hyprland (SUPER+F1).
--
-- A lista vem do ~/.local/bin/keybinds --tsv: uma linha por atalho, na ordem
-- em que o keybinds.lua os cria, "categoria<TAB>ação<TAB>teclas" (a descrição
-- "Window: close" já vem separada). O script faz o trabalho pesado no jq; aqui
-- só se agrupa e desenha.
--
-- Agrupamento:
--   - categorias na ordem em que aparecem (a do keybinds.lua), em colunas
--     equilibradas pela altura estimada;
--   - a mesma ação com várias teclas vira uma linha, uma combinação embaixo
--     da outra;
--   - ações que só mudam por um número numa tecla de 0 a 9 ("go to 1" a
--     "go to 10", SUPER+1 a SUPER+0) viram uma linha: "Go to N", Super 1–0.
-- A busca filtra por categoria, ação e teclas (cada palavra precisa aparecer).
-- Esc fecha (o host).
--
-- Layout e cores das teclas inspirados no kenn/keybind-cheatsheet.

local KEYBINDS = noctalia.expandPath("~/.local/bin/keybinds")

-- ===== Medidas =====
-- Uma escala só de espaçamento (múltiplos de 4), usada em tudo
local S = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24 }

-- O painel tem 1240 de largura (plugin.toml) e o Noctalia põe 14 de padding
-- em cada lado (Style::panelPadding, lib/ui/style.h): sobram 1212. Três
-- colunas de 380 com dois vãos de 24 ocupam 1188 e deixam 24 para a barra de
-- rolagem, que não cobre o texto
local PANEL_W = 1240
local COLUMN_W = 380
-- Numa tela mais estreita que o painel (o monitor vertical, 1080 lógicos), o
-- Noctalia o encolhe até a largura dela, e a terceira coluna ficava cortada:
-- ali vão duas (2 × 380 + 24 = 784), e a cola fica mais alta, com rolagem.
-- Escolhido a cada abertura, pela tela em foco (onde o painel abre)
local WIDE_COLUMNS, NARROW_COLUMNS = 3, 2
local column_count = WIDE_COLUMNS
local COLUMN_GAP = S.xl
-- Coluna das teclas: cabe a combinação mais longa (Super Ctrl Alt Shift +
-- tecla, ~194). A descrição fica com o resto (380 − 200 − 12 = 168) e quebra
-- em quantas linhas precisar: nada é cortado
local KEYS_W = 200
local DESC_W = COLUMN_W - KEYS_W - S.md
-- Altura mínima de uma linha: a de uma pílula com folga, para o ritmo vertical
-- ser o mesmo com uma ou duas linhas de descrição
local ROW_MIN_H = 26

local TYPE = {
  title = { fontSize = 16, fontWeight = "bold" },
  section = { fontSize = 12, fontWeight = "bold" },
  body = { fontSize = 13, fontWeight = "medium" },
  meta = { fontSize = 12 },
  key = { fontSize = 12, fontWeight = "bold" },
}

-- Cores por tipo de tecla: papéis do tema, então mudam com ele. Os
-- modificadores são cheios, cada um com um papel; as teclas especiais usam um
-- véu de 20% da cor do tipo, com o texto nessa cor; as demais são neutras,
-- com o texto em on_surface (contraste pleno)
local KEY_COLORS = {
  super = { fill = "primary", text = "on_primary" },
  ctrl = { fill = "secondary", text = "on_secondary" },
  shift = { fill = "tertiary", text = "on_tertiary" },
  alt = { fill = "error", text = "on_error" },
  number = { fill = "tertiary/0.2", text = "tertiary" },
  media = { fill = "secondary/0.2", text = "secondary" },
  mouse = { fill = "error/0.2", text = "error" },
  other = { fill = "surface_container_highest", text = "on_surface" },
}
local MODS = { SUPER = "Super", CTRL = "Ctrl", ALT = "Alt", SHIFT = "Shift" }

-- ===== Dados =====

local categories = {} -- { name, entries = { { label, combos, search, height } } }
local total = 0
local query = ""
-- A cada abertura o campo de busca ganha uma chave nova: o ui.input do
-- Noctalia é "não controlado" (o value só preenche o campo quando ele é
-- criado, e depois o texto é dele), então com a mesma chave a busca anterior
-- continuava lá ao reabrir. Campo novo: vazio e com o foco
local opened = 0
local loading = true
local failed = false

local function lower(s)
  return string.lower(s or "")
end

-- "terminal" → "Terminal": a descrição vem em minúscula depois do "Apps: "
local function capitalize(s)
  return s:sub(1, 1):upper() .. s:sub(2)
end

-- "SUPER+SHIFT+M" → { prefix = "SUPER+SHIFT", key = "M" }
local function split_combo(combo)
  local prefix, key = combo:match("^(.*)%+([^+]+)$")
  if prefix == nil then
    return { prefix = "", key = combo }
  end
  return { prefix = prefix, key = key }
end

-- Altura estimada de uma linha, em px, para distribuir as colunas: a maior
-- entre as pílulas empilhadas e as linhas de texto (~7 px por caractere em
-- 13 px; ~18 px por linha). Não precisa ser exata
local PILL_H = 22
local LINE_H = 18
local function entry_height(e)
  local pills = #e.combos * PILL_H + (#e.combos - 1) * S.xs
  local lines = math.max(1, math.ceil(#e.label * 7 / DESC_W))
  return math.max(ROW_MIN_H, pills, lines * LINE_H + 4)
end
-- título (18), linha (1) e os dois vãos de S.sm até a 1ª linha
local SECTION_HEAD_H = 18 + 1 + 2 * S.sm
-- menor trecho de uma categoria partida entre colunas
local MIN_SPLIT = 3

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
        e = { label = capitalize(if family then generic else act), family = family, combos = {} }
        by_entry[id] = e
        table.insert(c.entries, e)
      end
      table.insert(e.combos, combo)
    end
  end
  local count = 0
  for _, c in ipairs(out) do
    for _, e in ipairs(c.entries) do
      -- família com o mesmo modificador: "SUPER+1" … "SUPER+0" → "SUPER+1–0"
      if e.family and #e.combos > 2 then
        local first, last = split_combo(e.combos[1]), split_combo(e.combos[#e.combos])
        local same = true
        for _, combo in ipairs(e.combos) do
          if split_combo(combo).prefix ~= first.prefix then
            same = false
            break
          end
        end
        if same then
          e.combos = { first.prefix .. "+" .. first.key .. "–" .. last.key }
        end
      end
      e.search = lower(c.name .. " " .. e.label .. " " .. table.concat(e.combos, " "))
      e.height = entry_height(e)
      count += 1
    end
  end
  return out, count
end

local render

local function load()
  loading = true
  local started = noctalia.runAsync({ KEYBINDS, "--tsv" }, function(res)
    loading = false
    failed = res.exitCode ~= 0
    if failed then
      categories, total = {}, 0
    else
      categories, total = build(res.stdout)
    end
    render()
  end)
  -- O runAsync devolve false quando não aceita o comando (já há comandos
  -- demais rodando: 8 por entrada, 32 no Noctalia todo), e aí o callback nunca
  -- vem. Sem isto o painel ficaria em "Loading…" até ser reaberto
  if not started then
    loading = false
    failed = true
    categories, total = {}, 0
    render()
  end
end

-- Categorias e linhas que casam com a busca
local function visible()
  local words = {}
  for w in lower(query):gmatch("%S+") do
    table.insert(words, w)
  end
  local out, shown = {}, 0
  for _, c in ipairs(categories) do
    local entries = {}
    for _, e in ipairs(c.entries) do
      local ok = true
      for _, w in ipairs(words) do
        if not e.search:find(w, 1, true) then
          ok = false
          break
        end
      end
      if ok then
        table.insert(entries, e)
      end
    end
    if #entries > 0 then
      table.insert(out, { name = c.name, entries = entries })
      shown += #entries
    end
  end
  return out, shown
end

-- ===== Teclas =====

local function key_kind(key)
  if key:match("^Media") then
    return "media"
  end
  if key:match("^%d") then
    return "number"
  end -- "3", e "1–0" das famílias
  if key:find("Click", 1, true) or key:find("Wheel", 1, true) or key:find("Button", 1, true) then
    return "mouse"
  end
  return "other"
end

-- Teclas de mídia (XF86Audio*, que o script entrega como "Media" + o resto)
local MEDIA_NAMES = {
  MediaRaiseVolume = "Vol +",
  MediaLowerVolume = "Vol −",
  MediaMute = "Mute",
  MediaMicMute = "Mic mute",
  MediaPlay = "Play",
  MediaPause = "Pause",
  MediaStop = "Stop",
  MediaNext = "Next",
  MediaPrev = "Prev",
}

-- "TAB" → "Tab" (o script põe em maiúsculas o que não tem nome próprio);
-- "F12" e "PgDn" ficam
local function key_label(key)
  if MEDIA_NAMES[key] then
    return MEDIA_NAMES[key]
  elseif key:match("^Media") then
    return key:sub(6)
  end
  if key:match("^%u%u+$") then
    return key:sub(1, 1) .. key:sub(2):lower()
  end
  return key
end

local function pill(text, kind)
  local c = KEY_COLORS[kind]
  return ui.row(
    { minWidth = 24, height = 22, paddingH = 6, radius = 6, fill = c.fill, align = "center", justify = "center" },
    {
      ui.label({ text = text, color = c.text, fontSize = TYPE.key.fontSize, fontWeight = TYPE.key.fontWeight }),
    }
  )
end

-- "SUPER+SHIFT+M" → [Super] [Shift] [M]
local function combo_pills(combo)
  local parts = {}
  for part in (combo .. "+"):gmatch("(.-)%+") do
    if part ~= "" then
      table.insert(parts, part)
    end
  end
  local pills = {}
  for i, part in ipairs(parts) do
    if i < #parts and MODS[part] then
      table.insert(pills, pill(MODS[part], lower(part)))
    else
      table.insert(pills, pill(key_label(part), key_kind(part)))
    end
  end
  return ui.row({ gap = S.xs, align = "center" }, pills)
end

-- ===== Linhas, seções e colunas =====

-- Teclas à esquerda (uma combinação por linha), descrição à direita. Topo
-- alinhado: com várias combinações, a descrição fica na altura da primeira
local function entry_row(e, key)
  local keys = {}
  for _, combo in ipairs(e.combos) do
    table.insert(keys, combo_pills(combo))
  end
  return ui.row({ key = key, gap = S.md, align = "start", minHeight = ROW_MIN_H }, {
    ui.column({ width = KEYS_W, gap = S.xs }, keys),
    -- o paddingV centraliza a 1ª linha do texto (~18) com a pílula (22)
    ui.column({ width = DESC_W, paddingV = 2 }, {
      ui.label({
        text = e.label,
        color = "on_surface",
        fontSize = TYPE.body.fontSize,
        fontWeight = TYPE.body.fontWeight,
        maxWidth = DESC_W,
      }),
    }),
  })
end

-- Um trecho de uma categoria: as linhas first..last. Uma categoria que não
-- cabe na coluna continua na seguinte, com o título repetido e "cont."
local function section(c, first, last)
  local head = {
    ui.label({
      text = string.upper(c.name),
      color = "primary",
      fontSize = TYPE.section.fontSize,
      fontWeight = TYPE.section.fontWeight,
    }),
  }
  if first == 1 then
    table.insert(
      head,
      ui.label({ text = tostring(#c.entries), color = "on_surface_variant", fontSize = TYPE.meta.fontSize })
    )
  else
    table.insert(head, ui.label({ text = "cont.", color = "on_surface_variant", fontSize = TYPE.meta.fontSize }))
  end
  local rows = {
    ui.row({ align = "center", gap = S.sm }, head),
    ui.separator({ color = "outline_variant", thickness = 1, spacing = 0 }),
  }
  for i = first, last do
    table.insert(rows, entry_row(c.entries[i], `{c.name}-{i}`))
  end
  return ui.column({ key = `section-{c.name}-{first}`, gap = S.sm }, rows)
end

-- Distribuição em colunas, na ordem de leitura (de cima para baixo, da
-- esquerda para a direita). Uma categoria pode continuar na coluna seguinte,
-- com o título repetido ("cont."), desde que cada parte tenha pelo menos
-- MIN_SPLIT linhas; senão ela muda de coluna inteira.
--
-- plan(list, limit) enche as colunas em ordem, quebrando antes de passar de
-- limit; columns() procura o menor limit que cabe em column_count colunas. São
-- ~130 linhas e poucas dezenas de tentativas: barato.

-- Pode quebrar antes da linha i de c? No começo da categoria (o título vai
-- junto) ou num ponto que deixe MIN_SPLIT linhas de cada lado
local function can_break(c, first, i)
  if i == 1 then
    return true
  end
  return i - first >= MIN_SPLIT and #c.entries - i + 1 >= MIN_SPLIT
end

-- Colunas de trechos { c, first, last } e a altura de cada uma. Se uma linha
-- não cabe e ali não se pode quebrar, volta ao último ponto permitido do
-- trecho (no limite, o começo da categoria, que muda de coluna inteira)
local function plan(list, limit)
  local cols = { {} }
  local heights = { 0 }
  local col = 1
  for _, c in ipairs(list) do
    local first = 1
    -- abre a categoria nesta coluna: vão (se já houver algo) e título
    local base = heights[col] + (if #cols[col] > 0 then S.xl else 0) + SECTION_HEAD_H
    local h = base
    local i = 1
    while i <= #c.entries do
      local need = c.entries[i].height + S.sm
      if h + need > limit and col < column_count then
        -- último ponto j (first < j <= i, ou o começo da categoria se a coluna
        -- já tem outra coisa) em que se pode quebrar
        local j = i
        while j > first and not can_break(c, first, j) do
          j -= 1
        end
        local at_start = j == first and first == 1 and #cols[col] > 0
        if j > first or at_start then
          if j > first then
            -- altura do trecho first..j-1
            local hj = base
            for k = first, j - 1 do
              hj += c.entries[k].height + S.sm
            end
            table.insert(cols[col], { c = c, first = first, last = j - 1 })
            heights[col] = hj
          end
          col += 1
          cols[col], heights[col] = {}, 0
          first = j
          base = SECTION_HEAD_H
          h = base
          i = j
          need = c.entries[i].height + S.sm
        end
      end
      h += need
      i += 1
    end
    table.insert(cols[col], { c = c, first = first, last = #c.entries })
    heights[col] = h
  end
  return cols, heights
end

-- As colunas desenhadas, já equilibradas
local function columns(list)
  local sum = 0
  for _, c in ipairs(list) do
    sum += SECTION_HEAD_H + S.xl
    for _, e in ipairs(c.entries) do
      sum += e.height + S.sm
    end
  end
  -- do ideal (o total ÷ column_count) para cima, de 4 em 4 px, até nenhuma coluna
  -- passar do limite. Varredura e não busca binária: as quebras só podem cair
  -- em alguns pontos, e um limite maior nem sempre cabe melhor que um menor
  local hi = sum / column_count
  while hi < sum do
    local _, heights = plan(list, hi)
    local fits = true
    for _, h in ipairs(heights) do
      if h > hi then
        fits = false
        break
      end
    end
    if fits then
      break
    end
    hi += 4
  end
  local cols = plan(list, hi)

  local out = {}
  for i = 1, column_count do
    local sections = {}
    for _, part in ipairs(cols[i] or {}) do
      table.insert(sections, section(part.c, part.first, part.last))
    end
    table.insert(out, ui.column({ width = COLUMN_W, gap = S.xl }, sections))
  end
  return out
end

-- ===== Painel =====

local function message(glyph, text)
  return ui.column({ flexGrow = 1, gap = S.md, align = "center", justify = "center" }, {
    ui.glyph({ name = glyph, size = 32, color = "on_surface_variant" }),
    ui.label({ text = text, color = "on_surface_variant", fontSize = TYPE.body.fontSize }),
  })
end

render = function()
  local list, shown = visible()

  local count = ""
  if not loading and not failed then
    count = if query == "" then `{total} shortcuts` else `{shown} of {total}`
  end

  local header = ui.row({ align = "center", gap = S.md }, {
    ui.glyph({ name = "keyboard", size = 20, color = "primary" }),
    ui.label({
      text = "Keybinds",
      color = "on_surface",
      fontSize = TYPE.title.fontSize,
      fontWeight = TYPE.title.fontWeight,
    }),
    ui.spacer({ flexGrow = 1 }),
    -- busca com moldura: a área de digitar fica evidente, e o foco já está nela
    ui.row({ width = 420, gap = S.sm, align = "center" }, {
      ui.glyph({ name = "search", size = 16, color = "on_surface_variant" }),
      ui.input({
        key = `search-{opened}`,
        placeholder = "Search keys, actions or categories",
        value = query,
        focus = true,
        flexGrow = 1,
        onChange = "onSearchChange",
      }),
    }),
    -- a contagem muda de largura ao digitar ("130 shortcuts" → "12 of 130"):
    -- numa caixa de largura fixa, com o texto à direita, ela não empurra a
    -- busca (o width no próprio label não segurava, e o spacer compensava)
    ui.row({ width = 104, justify = "end", align = "center" }, {
      ui.label({ text = count, color = "on_surface_variant", fontSize = TYPE.meta.fontSize }),
    }),
  })

  local body
  if loading then
    body = message("keyboard", "Loading shortcuts…")
  elseif failed then
    body = message("alert-triangle", "Could not read the shortcuts (keybinds --tsv)")
  elseif #list == 0 then
    body = message("search-off", `No shortcuts match “{query}”`)
  else
    -- revealKey na 1ª seção: o painel abre no topo, e uma busca nova volta a ele
    -- (o Noctalia só rola quando a chave muda ou a seção reaparece)
    body = ui.scroll({ flexGrow = 1, revealKey = `section-{list[1].name}-1` }, {
      -- paddingV: a última linha não encosta na borda do painel ao fim da rolagem
      ui.row({ gap = COLUMN_GAP, align = "start", paddingV = S.sm }, columns(list)),
    })
  end

  panel.render(ui.column({ flexGrow = 1, gap = S.lg, align = "stretch" }, {
    header,
    ui.separator({ color = "outline_variant", thickness = 1, spacing = 0 }),
    body,
  }))
end

-- Colunas para a tela em foco: duas se o painel não cabe nela (ver o topo).
-- O nome vem do focusedOutputName(), que acompanha o foco; o campo focused do
-- outputs() não serve: ele só é refeito quando uma tela entra ou sai
-- (application_services.cpp do Noctalia 5.8, m_syncScriptApiOutputs), e
-- apontava a tela de antes. A largura, sim, vem do outputs()
local function columns_for_focused_output()
  local focused = noctalia.focusedOutputName()
  for _, output in ipairs(noctalia.outputs() or {}) do
    if output.name == focused then
      return if output.width < PANEL_W then NARROW_COLUMNS else WIDE_COLUMNS
    end
  end
  return WIDE_COLUMNS
end

function onOpen(_context)
  opened += 1
  query = ""
  column_count = columns_for_focused_output()
  render()
  -- relê a cada abertura: um atalho novo aparece sem reiniciar o Noctalia
  load()
end

function onSearchChange(value)
  query = value
  render()
end
