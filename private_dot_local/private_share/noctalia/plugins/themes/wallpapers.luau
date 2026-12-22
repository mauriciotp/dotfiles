--!nonstrict
-- Seletor de papel de parede em carrossel (SUPER+CTRL+W). Inspiração: o print
-- ~/Pictures/Screenshots/wallpaper_switcher.png. Plano do vault:
-- planos/2026-11-25-seletores-de-tema-e-wallpaper.
--
-- A lista vem do `theme-set --wallpapers`: a pasta do tema atual, com os links
-- simbólicos (o seletor do Noctalia não os mostra). As miniaturas vêm do
-- `theme-set --thumbs`, que só gera as que faltam; até lá, um bloco vazio.
-- ←/→ navega, Enter (ou clique na do meio) aplica e fecha, clique numa vizinha
-- a seleciona; a busca filtra pelo nome do arquivo. Esc fecha (o host).

local THEME_SET = noctalia.expandPath("~/.local/bin/theme-set")
-- limite para gerar as miniaturas que faltam (ver o load)
local THUMBS_TIMEOUT_MS = 60000

-- Um espaçamento só, para tudo: entre as imagens e entre as faixas do painel
local SPACE = 16

-- Tamanhos por distância do centro: 0 (selecionada), 1 e 2 (vizinhas), em
-- 16:9. As 5 imagens e os 4 vãos ocupam a largura útil inteira do painel
-- (width do plugin.toml, 1052, menos o padding do host, 14 de cada lado:
-- Style::panelPadding do Noctalia), e as das pontas encostam nas margens,
-- alinhadas com a busca e o rodapé: 336 + 2×200 + 2×112 + 4×16 = 1024.
-- O painel cabe no monitor vertical (1080 de largura); com 1100, o Noctalia o
-- encolhia até a tela e cortava as pontas
local SIZES = {
  [0] = { w = 336, h = 189, opacity = 1 },
  [1] = { w = 200, h = 113, opacity = 0.75 },
  [2] = { w = 112, h = 63, opacity = 0.35 },
}
local RADIUS = 14

-- Animação ao trocar de imagem: o carrossel começa onde estava (deslocado de
-- uma ou duas posições, conforme o salto) e desliza para o lugar, e cada
-- imagem cresce ou encolhe do tamanho antigo para o novo. Saída suave
-- (exponencial), cerca de 200 ms
-- Distância do centro até o centro da vizinha a 1 e a 2 posições
local CENTER = { [1] = SIZES[0].w / 2 + SPACE + SIZES[1].w / 2 }
CENTER[2] = CENTER[1] + SIZES[1].w / 2 + SPACE + SIZES[2].w / 2
local TAU_MS = 55

local theme = ""
local current = "" -- papel de parede na tela
local all = {} -- { path, thumb, name }
local shown = {} -- `all` filtrado pela busca
local index = 1
local query = ""
-- A cada abertura o campo de busca ganha uma chave nova: o ui.input do
-- Noctalia é "não controlado" (o value só preenche o campo quando ele é
-- criado), então com a mesma chave a busca anterior continuava lá ao reabrir
local opened = 0
local thumbsReady = false
local loading = true
local anim = 0 -- 1 → 0: quanto falta da animação; o sinal diz o lado
local jump = 1 -- posições do último salto: 1, ou 2 no clique na imagem da ponta

local render

local function basename(path)
  return path:match("([^/]+)$") or path
end

local function filter()
  shown = {}
  local q = query:lower()
  for _, w in ipairs(all) do
    if q == "" or w.name:lower():find(q, 1, true) then
      table.insert(shown, w)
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
  local started = noctalia.runAsync({ THEME_SET, "--wallpapers" }, function(res)
    if res.exitCode ~= 0 then
      fail()
      return
    end
    loading = false
    all = {}
    local n = 0
    for line in (res.stdout .. "\n"):gmatch("([^\n]*)\n") do
      n += 1
      if n == 1 then
        theme = line
      elseif n == 2 then
        current = line
      elseif line ~= "" then
        local path, thumb = line:match("^([^\t]+)\t(.+)$")
        if path then
          table.insert(all, { path = path, thumb = thumb, name = basename(path) })
        end
      end
    end
    -- a busca não é zerada aqui (o onOpen já zerou): o que foi digitado
    -- durante o carregamento continua no campo e passa a filtrar a lista
    filter()
    -- começa no papel de parede da tela
    index = 1
    for i, w in ipairs(shown) do
      if w.path == current then
        index = i
        break
      end
    end
    render()
    -- miniaturas que faltam; ao terminar, desenha de novo com elas
    -- O timeout padrão (5 s) mata o grupo inteiro do processo; um magick
    -- morto no meio deixaria uma miniatura truncada, que o theme-set aceitaria
    -- para sempre. 60 s é o máximo do runAsync
    noctalia.runAsync({ THEME_SET, "--thumbs" }, function()
      thumbsReady = true
      render()
    end, THUMBS_TIMEOUT_MS)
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
  -- o lado da animação: para a direita (+1) ou para a esquerda (-1), e de
  -- quantas posições (o clique na imagem da ponta pula duas); dar a volta
  -- conta como um passo
  local dir = if i > index then 1 else -1
  jump = math.min(math.abs(i - index), 2)
  index = new
  anim = dir
  panel.setNeedsFrameTick(true)
  render()
end

local function apply()
  local w = shown[index]
  if w == nil then
    return
  end
  noctalia.setWallpaper(w.path)
  current = w.path
  panel.close()
end

local function lerp(a, b, t)
  return a + (b - a) * t
end

-- Tamanho e opacidade antes da troca, para a imagem crescer ou encolher a
-- partir deles. Quem vinha de fora (distância 3 ou 4) começa como as das pontas, apagada
local function sizeAt(distance)
  return SIZES[distance] or { w = SIZES[2].w, h = SIZES[2].h, opacity = 0 }
end

local function tile(offset)
  local i = index + offset
  local w = shown[i]
  local size = SIZES[math.abs(offset)]
  local key = `slot_{offset}`
  -- vaga vazia nas pontas, para a selecionada ficar sempre no meio
  if w == nil then
    return ui.box({ key = key, width = size.w, height = size.h })
  end

  -- durante a animação: escala e opacidade saem da posição antiga
  local t = math.abs(anim) -- 1 no começo, 0 no fim
  local before = sizeAt(math.abs(offset + (if anim > 0 then jump elseif anim < 0 then -jump else 0)))
  local scale = lerp(1, before.w / size.w, t)
  local opacity = lerp(size.opacity, before.opacity, t)

  local onClick = if offset == 0
    then apply
    else function()
      choose(i)
    end
  local border = if offset == 0 then "primary" else "outline_variant"
  local borderWidth = if offset == 0 then 2 else 1
  local props = {
    key = key,
    width = size.w,
    height = size.h,
    radius = RADIUS,
    border = border,
    borderWidth = borderWidth,
    opacity = opacity,
    scale = scale,
    onClick = onClick,
  }
  -- miniatura pronta, ou o original se ela falhou; antes da 1ª geração, um bloco
  local exists = noctalia.fileInfo(w.thumb)
  if exists or thumbsReady then
    props.path = if exists then w.thumb else w.path
    props.fit = "cover"
    props.tooltip = w.name
    return ui.image(props)
  end
  props.fill = "surface_container"
  return ui.box(props)
end

render = function()
  local header = ui.row({ align = "center", gap = SPACE / 2 }, {
    ui.glyph({ name = "search", size = 18, color = "on_surface_variant" }),
    ui.input({
      key = `search-{opened}`,
      placeholder = "Search wallpapers...",
      value = query,
      frameVisible = false,
      focus = true,
      flexGrow = 1,
      onChange = "onSearchChange",
    }),
    ui.label({ text = theme:lower(), color = "on_surface_variant", fontSize = 13 }),
  })

  -- a faixa do carrossel tem altura mínima (a da imagem do meio): a mensagem
  -- de vazio e a troca de imagem não mexem no resto do painel
  local body
  if loading or #shown == 0 then
    local text = if loading then "Loading..." elseif #all == 0 then "No wallpapers for this theme" else "No matches"
    body = ui.label({ text = text, color = "on_surface_variant" })
  else
    body = ui.row({
      align = "center",
      justify = "center",
      gap = SPACE,
      -- desliza a fileira inteira: começa uma posição deslocada
      translateX = anim * CENTER[jump],
    }, {
      tile(-2),
      tile(-1),
      tile(0),
      tile(1),
      tile(2),
    })
  end

  -- rodapé de uma linha só, sempre com o mesmo texto ocupando o lugar do
  -- "current" (invisível quando não é a da tela): a altura não muda
  local w = shown[index]
  local isCurrent = w ~= nil and w.path == current
  local footer = ui.row({ align = "center", gap = SPACE / 2 }, {
    ui.label({ text = if w then w.name else " ", fontSize = 13, color = "on_surface", maxLines = 1, maxWidth = 700 }),
    ui.label({ text = "current", fontSize = 11, color = "primary", opacity = if isCurrent then 1 else 0 }),
    ui.spacer({ flexGrow = 1 }),
    ui.label({ text = if #shown > 0 then `{index}/{#shown}` else " ", fontSize = 13, color = "on_surface_variant" }),
  })

  panel.render(ui.column({ flexGrow = 1, gap = SPACE, align = "stretch" }, {
    header,
    ui.separator({}),
    -- clip: nada passa da borda do painel, nem durante o deslize
    -- o que sobrar da altura do painel fica aqui, dividido em cima e embaixo
    ui.row({ flexGrow = 1, minHeight = SIZES[0].h, align = "center", justify = "center", clip = true }, { body }),
    footer,
  }))
end

function onOpen(_context)
  opened += 1
  query = ""
  thumbsReady = false
  anim = 0
  render()
  load()
end

function onFrameTick(deltaMs)
  anim *= math.exp(-deltaMs / TAU_MS)
  if math.abs(anim) < 0.005 then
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
  if chord == "left" then
    choose(index - 1)
  elseif chord == "right" then
    choose(index + 1)
  elseif chord == "return" or chord == "kp_enter" then
    apply()
  end
end
