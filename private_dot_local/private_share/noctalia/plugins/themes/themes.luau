--!nonstrict
-- Seletor de temas (SUPER+CTRL+T). Inspiração: o print
-- ~/Pictures/Screenshots/theme_switcher.png. Plano do vault:
-- planos/2026-11-25-seletores-de-tema-e-wallpaper.
--
-- Uma linha por tema: a cor do tema num quadrado, o nome ("•" no atual) e a
-- paleta à direita. A linha selecionada cresce num cartão com o nome grande, a
-- paleta e a prévia do papel de parede que o tema usaria (theme-set --themes).
-- ↑/↓ navega, Enter (ou clique no cartão) aplica com o theme-set e fecha,
-- clique numa linha a seleciona; a busca filtra pelo nome. Esc fecha (o host).

local THEME_SET = noctalia.expandPath("~/.local/bin/theme-set")
-- fundo, vermelho, amarelo, verde, azul, roxo
local PALETTES = require("./palettes.luau")
-- limite para gerar as prévias que faltam (ver o load)
local THUMBS_TIMEOUT_MS = 60000

-- Espaçamento único, como no carrossel de papéis de parede
local SPACE = 16
local ROW_H = 44 -- linha comum
local CARD_H = 112 -- linha selecionada
local PREVIEW_W = 260 -- larga: o degradê da borda esquerda come parte dela
local RADIUS = 14
-- Animação ao selecionar (~200 ms, saída suave): a prévia desliza da direita e
-- aparece. O cartão já nasce na altura final: a rolagem (revealKey) o mede na
-- hora em que ele é selecionado, e um cartão que crescesse depois ficaria
-- com a parte de baixo para fora da lista
local SLIDE = 40
local TAU_MS = 55

local all = {} -- { name, label, current, count, preview, thumb }
local shown = {}
local index = 1
local query = ""
-- A cada abertura o campo de busca ganha uma chave nova: o ui.input do
-- Noctalia é "não controlado" (o value só preenche o campo quando ele é
-- criado), então com a mesma chave a busca anterior continuava lá ao reabrir
local opened = 0
local loading = true
local anim = 0 -- 1 → 0

local render

-- "Rosé Pine" → "rose-pine": o nome da pasta, como no print. A mesma regra
-- está no slug() do provider.luau (o nome do ícone): mudar nos dois
local function label(name)
  return (name:lower():gsub("é", "e"):gsub(" ", "-"))
end

local function filter()
  shown = {}
  local q = query:lower()
  for _, t in ipairs(all) do
    if q == "" or t.label:find(q, 1, true) or t.name:lower():find(q, 1, true) then
      table.insert(shown, t)
    end
  end
  if index > #shown then
    index = #shown
  end
  if index < 1 then
    index = 1
  end
end

-- Lista vazia quando o theme-set falha ou nem roda: o filter() refaz o
-- shown, que senão ficaria com a lista da abertura anterior
local function fail()
  loading = false
  all = {}
  filter()
  render()
end

local function load()
  loading = true
  local started = noctalia.runAsync({ THEME_SET, "--themes" }, function(res)
    if res.exitCode ~= 0 then
      fail()
      return
    end
    loading = false
    all = {}
    local missing = { THEME_SET, "--fades" }
    for line in res.stdout:gmatch("[^\n]+") do
      local name, cur, count, preview, thumb = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)$")
      if name then
        table.insert(all, {
          name = name,
          label = label(name),
          current = cur == "1",
          count = tonumber(count) or 0,
          preview = preview,
          thumb = thumb,
        })
        if preview ~= "" and not noctalia.fileInfo(thumb) then
          table.insert(missing, preview)
        end
      end
    end
    -- a busca não é zerada aqui (o onOpen já zerou): o que foi digitado
    -- durante o carregamento continua no campo e passa a filtrar a lista
    filter()
    -- começa no tema atual
    index = 1
    for i, t in ipairs(shown) do
      if t.current then
        index = i
        break
      end
    end
    render()
    -- prévias com degradê que faltam; ao terminar, desenha de novo
    if #missing > 2 then
      -- O timeout padrão (5 s) mata o grupo inteiro do processo; um magick
      -- morto no meio deixaria uma miniatura truncada, que o theme-set aceitaria
      -- para sempre. 60 s é o máximo do runAsync
      noctalia.runAsync(missing, function()
        render()
      end, THUMBS_TIMEOUT_MS)
    end
  end)
  -- O runAsync devolve false quando não aceita o comando (já há comandos
  -- demais rodando: 8 por entrada, 32 no Noctalia todo), e aí o callback nunca
  -- vem. Sem isto o painel ficaria em "Loading…" até ser reaberto
  if not started then
    fail()
  end
end

local function choose(i)
  if #shown == 0 then
    return
  end
  local new = ((i - 1) % #shown) + 1 -- dá a volta nas pontas
  if new == index then
    return
  end
  index = new
  anim = 1
  panel.setNeedsFrameTick(true)
  render()
end

local function apply()
  local t = shown[index]
  if t == nil then
    return
  end
  noctalia.runAsync({ THEME_SET, t.name })
  panel.close()
end

-- bolinhas da paleta (vermelho, amarelo, verde, azul, roxo)
local function dots(p, size, gap)
  local children = {}
  if p then
    for i = 2, 6 do
      table.insert(children, ui.box({ width = size, height = size, radius = size / 2, fill = p[i] }))
    end
  end
  return ui.row({ gap = gap, align = "center" }, children)
end

local function row(t, i)
  local p = PALETTES[t.name]
  return ui.row({
    key = `theme_{t.name}`,
    height = ROW_H,
    gap = SPACE / 2 + 4,
    paddingH = SPACE / 2,
    align = "center",
    radius = RADIUS,
    onClick = function()
      choose(i)
    end,
  }, {
    -- quadrado com a cor do tema (o azul da paleta) no meio
    ui.row(
      { width = 32, height = 32, radius = 10, fill = "surface_container", align = "center", justify = "center" },
      {
        ui.box({ width = 12, height = 12, radius = 6, fill = if p then p[5] else "primary" }),
      }
    ),
    ui.label({
      text = (if t.current then "• " else "") .. t.label,
      fontSize = 14,
      color = "on_surface",
      fontWeight = "medium",
    }),
    ui.spacer({ flexGrow = 1 }),
    dots(p, 8, 5),
  })
end

local function card(t)
  local p = PALETTES[t.name]
  local preview
  -- prévia com degradê (theme-set --fades): a borda esquerda some no cartão.
  -- Enquanto ela é gerada (só na 1ª vez), nada no lugar
  if t.preview ~= "" and noctalia.fileInfo(t.thumb) then
    preview = ui.image({
      path = t.thumb,
      width = PREVIEW_W,
      height = CARD_H,
      fit = "cover",
      radius = RADIUS,
      opacity = 1 - anim,
      translateX = anim * SLIDE,
    })
  elseif t.preview ~= "" then
    preview = ui.box({ width = PREVIEW_W, height = CARD_H })
  else
    -- tema sem papel de parede: o fundo do tema no lugar da prévia
    preview = ui.box({
      width = PREVIEW_W,
      height = CARD_H,
      radius = RADIUS,
      fill = if p then p[1] else "surface",
      opacity = 1 - anim,
      translateX = anim * SLIDE,
    })
  end
  return ui.row({
    key = `theme_{t.name}`,
    height = CARD_H,
    align = "center",
    radius = RADIUS,
    fill = "surface_container_high",
    clip = true,
    onClick = apply,
  }, {
    ui.column({ flexGrow = 1, gap = 10, paddingH = SPACE }, {
      ui.label({
        text = (if t.current then "• " else "") .. t.label,
        fontSize = 20,
        fontWeight = "bold",
        color = "on_surface",
      }),
      dots(p, 12, 6),
    }),
    preview,
  })
end

render = function()
  local header = ui.row({ align = "center", gap = SPACE / 2 }, {
    ui.glyph({ name = "search", size = 18, color = "on_surface_variant" }),
    ui.input({
      key = `search-{opened}`,
      placeholder = "Search themes...",
      value = query,
      frameVisible = false,
      focus = true,
      flexGrow = 1,
      onChange = "onSearchChange",
    }),
    ui.label({ text = if #shown > 0 then `{index}/{#shown}` else "", fontSize = 13, color = "on_surface_variant" }),
  })

  local list = {}
  if loading or #shown == 0 then
    table.insert(
      list,
      ui.label({ text = if loading then "Loading..." else "No matches", color = "on_surface_variant" })
    )
  else
    for i, t in ipairs(shown) do
      table.insert(list, if i == index then card(t) else row(t, i))
    end
  end

  local selected = shown[index]
  panel.render(ui.column({ flexGrow = 1, gap = SPACE, align = "stretch" }, {
    header,
    ui.separator({}),
    -- rolagem nativa (barra e roda do mouse); revealKey traz a selecionada
    ui.scroll({ flexGrow = 1, gap = 4, revealKey = if selected then `theme_{selected.name}` else nil }, list),
  }))
end

function onOpen(_context)
  opened += 1
  query = ""
  anim = 0
  render()
  load()
end

function onFrameTick(deltaMs)
  anim *= math.exp(-deltaMs / TAU_MS)
  if anim < 0.005 then
    anim = 0
    panel.setNeedsFrameTick(false)
  end
  render()
end

function onSearchChange(value)
  query = value
  filter()
  index = 1
  anim = 0
  render()
end

function onKey(chord, pressed, _repeated)
  if not pressed then
    return
  end
  if chord == "up" then
    choose(index - 1)
  elseif chord == "down" then
    choose(index + 1)
  elseif chord == "return" or chord == "kp_enter" then
    apply()
  end
end
