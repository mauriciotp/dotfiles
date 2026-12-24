--!nonstrict
-- Painel dos webapps (SUPER+CTRL+U): a aba New cria, a Installed remove.
--
-- Só a URL é obrigatória (com ela e Ctrl+Enter, o resto é o sugerido): quando a digitação para, o webapp-icons busca os
-- ícones e o nome do site, e o painel já escolhe o melhor ícone, propõe o
-- nome e sugere uma tecla livre. Tudo pode ser trocado antes de criar. O que
-- você mexeu (nome, ícone, tecla) nenhuma busca muda mais.
--
-- Ctrl+Enter ou Enter no nome cria; Esc fecha (o host), e fechar limpa tudo.
-- Quem cria é o webapp-install --bind; se der erro, o painel fica aberto com a
-- mensagem, e nada foi criado.
--
-- Remover pede confirmação na própria linha, porque também edita os dotfiles
-- (o atalho). Quem remove é o webapp-remove, com a mesma garantia: se o atalho
-- não puder sair, o webapp continua inteiro.

local INSTALL = noctalia.expandPath("~/.local/bin/webapp-install")
local ICONS = noctalia.expandPath("~/.local/bin/webapp-icons")
local REMOVE = noctalia.expandPath("~/.local/bin/webapp-remove")
local BIND = noctalia.expandPath("~/.local/bin/webapp-bind")
local LAUNCH = noctalia.expandPath("~/.local/bin/webapp-launch")
local shortcuts = require("./shortcuts.luau")

-- ===== Medidas =====
-- Espaçamento em múltiplos de 4, como na cola de atalhos
local S = { xs = 4, sm = 8, md = 12, lg = 16 }
local RADIUS = 12
-- 7 × 72 + 6 × 8 = 552, a largura útil (580 menos 2 × 14 de padding)
local ICONS_PER_ROW = 7
local TILE, ICON = 72, 48
local ICON_ROWS = 2 -- no máximo
local KEY_W, KEY_H = 44, 32
-- A lista ocupa a altura do formulário com uma linha de ícones: a troca de aba
-- não muda o tamanho do painel, e as abas não saem de baixo do mouse
local LIST_H = 502
local ROW_H, ROW_ICON = 56, 32
local TYPE = {
  title = { fontSize = 18, fontWeight = "bold" },
  section = { fontSize = 13, fontWeight = "bold" },
  body = { fontSize = 13, fontWeight = "medium" },
  meta = { fontSize = 12 },
}

-- espera a digitação parar antes de buscar
local DEBOUNCE_MS = 700
-- o webapp-icons desiste sozinho em ~12 s, mais as conversões
local ICONS_TIMEOUT_MS = 30000
-- baixar nada, mas aplicar com o chezmoi e recarregar o Hyprland (e desfazer)
local INSTALL_TIMEOUT_MS = 60000

local VIEWS = { { label = "New", value = "new" }, { label = "Installed", value = "installed" } }
local NO_ICON = { path = "", source = "Chrome icon", px = 0 }
local LAYER_OPTIONS = {
  { label = "None", value = "" },
  { label = "Super Shift", value = shortcuts.LAYERS[1] },
  { label = "Super Shift Alt", value = shortcuts.LAYERS[2] },
}

-- ===== Estado =====

local draft -- { url, name, title, icon, iconTouched, layer, letter, keyTouched }
local icons = {} -- { path, source, px }
local fetched = "" -- a URL da última busca
local fetching, creating, addingIcon = false, false, false
-- criar foi pedido com a busca em curso: espera o ícone chegar
local createAfterFetch = false
local view = "new"
local installed = nil -- { id, name, icon, class }; nil enquanto carrega
local listProblem = "" -- a lista não pôde ser lida
local confirming, removing = "", "" -- o id do webapp em cada situação
local removeProblem = { id = "", text = "" }
local dueAt: number? = nil -- quando a busca pendente sai (ms)
local problem, iconProblem = "", ""
local taken = {} -- teclas → descrição
local webapps = {} -- os que já têm atalho: classe da janela → { layer, letter, name }
local keysOf = {} -- classe da janela → teclas ("SUPER+SHIFT+T")
-- Resposta de uma busca que já não é a última é descartada
local generation = 0
-- e a de um ícone pedido antes de o formulário ser limpo, também
local session = 0
-- O ui.input é "não controlado" (o value só vale quando o campo é criado):
-- chave nova para trocar o texto por aqui
local urlRev, nameRev, refRev = 0, 0, 0

local render, create

local function trim(s)
  return s:match("^%s*(.-)%s*$")
end

local function reset()
  draft = {
    url = "",
    name = "",
    title = "", -- o nome do site, que vale enquanto o campo está vazio
    icon = NO_ICON,
    iconTouched = false,
    layer = "",
    letter = "",
    keyTouched = false,
  }
  icons, fetched = {}, ""
  fetching, addingIcon, createAfterFetch, dueAt = false, false, false, nil
  problem, iconProblem = "", ""
  view, installed, listProblem = "new", nil, ""
  confirming, removeProblem = "", { id = "", text = "" }
  generation += 1
  session += 1
  urlRev += 1
  nameRev += 1
  refRev += 1
end

-- "notion.so/x" → "notion.so"; nil enquanto não parece um endereço. Quem valida
-- de verdade é o script; aqui é só para não buscar "noti"
local function hostOf(url)
  local rest = trim(url):gsub("^[hH][tT][tT][pP][sS]?://", "")
  if rest:find("[%s]") or rest:find("^%a[%w+.-]*://") then
    return nil
  end
  local host = rest:match("^[^/?#]+")
  if host == nil then
    return nil
  end
  local bare = host:gsub(":%d+$", "")
  if bare == "localhost" or bare:find("^%[[%x:]+%]$") or bare:find("^[^.].*%.[^.]+$") then
    return host
  end
  return nil
end

-- O nome do webapp: o digitado, ou o do site com o campo vazio. O do site
-- aparece como placeholder, e não como texto: preencher o campo exigiria
-- recriá-lo, e quem já estava nele perdia o foco e o que digitava
local function nameOf()
  local typed = trim(draft.name)
  return if typed ~= "" then typed else draft.title
end

-- ===== Atalho =====

-- O webapp que já existe para esta URL, com a tecla e o nome dele, ou nil. É
-- pela janela, como no webapp-bind, e não pelo nome, que pode ter mudado
local function existing()
  return webapps[shortcuts.windowClass(trim(draft.url))]
end

-- A tecla acompanha o nome até você escolher uma
local function suggestKey()
  if draft.keyTouched then
    return
  end
  if nameOf() == "" then
    draft.layer, draft.letter = "", ""
    return
  end
  local own = existing()
  local layer, letter
  if own then
    layer, letter = own.layer, own.letter
  else
    layer, letter = shortcuts.best(nameOf(), taken)
  end
  draft.layer, draft.letter = layer or "", letter or ""
end

-- O que ocupa uma tecla, ou nil se ela está livre. O atalho que o próprio
-- webapp já tem não conta: criar de novo só o atualiza
local function ownerOf(layer, letter)
  local desc = taken[`{layer}+{letter}`]
  if desc == nil then
    return nil
  end
  local own = existing()
  if own and own.layer == layer and own.letter == letter then
    return nil
  end
  return if desc == "" then "another shortcut" else desc
end

local function loadShortcuts()
  noctalia.runAsync({ BIND, "--list" }, function(res)
    if res.exitCode == 0 then
      taken, webapps, keysOf = shortcuts.parse(res.stdout)
      suggestKey()
      render()
    end
  end)
end

-- ===== Ícones =====

local function lastLine(text)
  local last = ""
  for line in text:gmatch("[^\n]+") do
    last = line
  end
  return last
end

-- "webapp-install: the URL must be..." → "The URL must be..."
local function errorOf(res)
  if res.timedOut then
    return "It took too long and was stopped."
  end
  local text = lastLine(res.stderr):gsub("^webapp%-%a+: ", "")
  if text == "" then
    return "Something went wrong (see the Noctalia log)."
  end
  return text:sub(1, 1):upper() .. text:sub(2)
end

local function parseIcons(stdout)
  local title, list = "", {}
  for line in stdout:gmatch("[^\n]+") do
    local path, source, px = line:match("^icon\t([^\t]+)\t([^\t]+)\t(%d+)$")
    if path then
      table.insert(list, { path = path, source = source, px = tonumber(px) })
    else
      title = line:match("^title\t(.+)$") or title
    end
  end
  return title, list
end

local function fetch()
  dueAt = nil
  panel.setNeedsFrameTick(false)
  local url = trim(draft.url)
  if hostOf(url) == nil or url == fetched then
    return
  end
  fetched = url
  generation += 1
  local mine = generation
  fetching = true
  iconProblem = ""
  local argv = { ICONS, url }
  if trim(draft.name) ~= "" then
    table.insert(argv, trim(draft.name))
  end
  local started = noctalia.runAsync(argv, function(res)
    if mine ~= generation then
      return
    end
    fetching = false
    if res.exitCode ~= 0 then
      icons = {}
      iconProblem = errorOf(res)
    else
      local title, list = parseIcons(res.stdout)
      icons = list
      -- o que já existe continua com o nome que você deu a ele
      local own = existing()
      title = own and own.name or title
      draft.title = title
      suggestKey()
      if #list == 0 then
        iconProblem = "No icon found. Add one below, or keep the Chrome icon."
      end
    end
    -- o ícone que você pôs à mão continua, na frente dos do site
    if draft.iconTouched and draft.icon.source == "custom" then
      table.insert(icons, 1, draft.icon)
    else
      draft.icon, draft.iconTouched = icons[1] or NO_ICON, false
    end
    if createAfterFetch then
      createAfterFetch = false
      create()
      return
    end
    render()
  end, ICONS_TIMEOUT_MS)
  if not started then
    fetching, createAfterFetch, fetched = false, false, ""
    iconProblem = "Noctalia is busy. Press Enter in the URL to try again."
  end
  render()
end

function onFrameTick(_deltaMs)
  if dueAt == nil then
    panel.setNeedsFrameTick(false)
  elseif noctalia.nowMs() >= dueAt then
    fetch()
  end
end

-- ===== Criar =====

-- O que falta para criar, ou nil. Com a busca em curso o nome ainda pode vir dela
local function missing(waiting)
  if trim(draft.url) == "" then
    return "Enter the site URL."
  elseif hostOf(draft.url) == nil then
    return "That doesn't look like a site URL."
  elseif nameOf() == "" then
    return if waiting then nil else "Enter a name."
  elseif nameOf():find("/", 1, true) then
    return "The name can't have a slash."
  elseif draft.layer ~= "" and draft.letter == "" then
    return "Pick a key, or None."
  elseif draft.layer ~= "" and ownerOf(draft.layer, draft.letter) then
    return "That shortcut is already in use."
  end
  return nil
end

create = function()
  if creating or createAfterFetch then
    return
  end
  local waiting = (fetching or dueAt ~= nil) and not (draft.iconTouched and nameOf() ~= "")
  problem = missing(waiting) or ""
  if problem ~= "" then
    render()
    return
  end
  if waiting then
    createAfterFetch = true
    if dueAt then
      fetch()
    end
    render()
    return
  end
  local name, url = nameOf(), trim(draft.url)
  local argv = { INSTALL }
  local keys = ""
  if draft.layer ~= "" then
    keys = shortcuts.spec(draft.layer, draft.letter)
    table.insert(argv, "--bind")
    table.insert(argv, keys)
  end
  for _, arg in ipairs({ name, url, draft.icon.path }) do
    table.insert(argv, arg)
  end
  creating = true
  local mine = session
  local started = noctalia.runAsync(argv, function(res)
    creating = false
    if res.exitCode ~= 0 then
      local reason = errorOf(res)
      noctalia.log(`webapp-install failed: {res.stderr}`)
      -- fechado (e limpo) no meio: o erro já não é do que está no painel
      if mine == session then
        problem = reason
      else
        noctalia.notifyError(`Could not create {name}`, reason)
      end
      loadShortcuts()
      render()
      return
    end
    -- fechado e reaberto no meio: o painel já é de outro webapp, e continua
    if mine == session then
      panel.close()
    end
    loadShortcuts()
    render()
    noctalia.notify(`{name} is ready`, if keys == "" then "Open it from the launcher." else `Open it with {keys}.`, {
      actions = { { id = "open", label = "Open" } },
      onAction = "onCreatedAction",
      context = url,
    })
  end, INSTALL_TIMEOUT_MS)
  if not started then
    creating = false
    problem = "Noctalia is busy. Try again."
  end
  render()
end

function onCreatedAction(_id, url)
  noctalia.runAsync({ LAUNCH, if url:find("^%a[%w+.-]*://") then url else `https://{url}` })
end

-- ===== Instalados =====

local function loadInstalled()
  local mine = session
  local started = noctalia.runAsync({ REMOVE, "--list" }, function(res)
    if mine ~= session then
      return
    end
    installed, listProblem = {}, ""
    if res.exitCode ~= 0 then
      listProblem = errorOf(res)
    end
    for line in res.stdout:gmatch("[^\n]+") do
      local id, name, icon, class = line:match("^([^\t]+)\t([^\t]*)\t([^\t]*)\t(.*)$")
      if id then
        table.insert(installed, { id = id, name = name, icon = icon, class = class })
      end
    end
    table.sort(installed, function(a, b)
      return a.name:lower() < b.name:lower()
    end)
    render()
  end)
  if not started then
    installed, listProblem = {}, "Noctalia is busy. Open the panel again."
  end
end

local function remove(app)
  if removing ~= "" then
    return
  end
  confirming, removing = "", app.id
  removeProblem = { id = "", text = "" }
  local mine = session
  local started = noctalia.runAsync({ REMOVE, app.id }, function(res)
    removing = ""
    if res.exitCode ~= 0 then
      local reason = errorOf(res)
      noctalia.log(`webapp-remove failed: {res.stderr}`)
      if mine == session then
        removeProblem = { id = app.id, text = reason }
      else
        noctalia.notifyError(`Could not remove {app.name}`, reason)
      end
    end
    loadInstalled()
    loadShortcuts()
    render()
  end, INSTALL_TIMEOUT_MS)
  if not started then
    removing = ""
    removeProblem = { id = app.id, text = "Noctalia is busy. Try again." }
  end
  render()
end

-- ===== Eventos dos campos =====

function onUrlChange(value)
  if value == draft.url then
    return
  end
  draft.url = value
  problem = ""
  createAfterFetch = false
  -- outro endereço: os ícones do anterior, e a busca dele em curso, não valem
  if trim(value) ~= fetched then
    generation += 1
    fetching, fetched, iconProblem = false, "", ""
    icons = if draft.iconTouched and draft.icon.source == "custom" then { draft.icon } else {}
    if #icons == 0 then
      draft.icon, draft.iconTouched = NO_ICON, false
    end
    -- e nem o nome que veio dele
    draft.title = ""
    suggestKey()
  end
  if hostOf(value) and trim(value) ~= fetched then
    dueAt = noctalia.nowMs() + DEBOUNCE_MS
    panel.setNeedsFrameTick(true)
  else
    dueAt = nil
  end
  render()
end

function onUrlSubmit(value)
  draft.url = value
  if hostOf(value) == nil then
    problem = missing() or ""
    render()
    return
  end
  fetch()
end

function onNameChange(value)
  if value == draft.name then
    return
  end
  draft.name = value
  problem = ""
  suggestKey()
  render()
end

function onNameSubmit(value)
  draft.name = value
  create()
end

function onRefSubmit(value)
  local ref = trim(value)
  if ref == "" or addingIcon then
    return
  end
  addingIcon, iconProblem = true, ""
  local mine = session
  local started = noctalia.runAsync({ ICONS, "--ref", ref }, function(res)
    if mine ~= session then
      return
    end
    addingIcon = false
    if res.exitCode ~= 0 then
      iconProblem = errorOf(res)
    else
      local _, list = parseIcons(res.stdout)
      if list[1] then
        list[1].source = "custom"
        table.insert(icons, 1, list[1])
        draft.icon, draft.iconTouched = list[1], true
        refRev += 1
      end
    end
    render()
  end, ICONS_TIMEOUT_MS)
  if not started then
    addingIcon, iconProblem = false, "Noctalia is busy. Try again."
  end
  render()
end

function onLayerChange(_index, value)
  draft.keyTouched = true
  draft.layer = value
  problem = ""
  if value == "" then
    draft.letter = ""
  elseif draft.letter == "" or ownerOf(value, draft.letter) then
    draft.letter = shortcuts.suggest(nameOf(), value, taken)[1] or ""
  end
  render()
end

function onViewChange(_index, value)
  view = value
  confirming = ""
  removeProblem = { id = "", text = "" }
  render()
end

function onKey(_chord, pressed)
  if pressed and view == "new" then
    create()
  end
end

-- ===== Desenho =====

local function label(text, style, color, extra)
  local props = { text = text, color = color, fontSize = style.fontSize, fontWeight = style.fontWeight }
  for k, v in pairs(extra or {}) do
    props[k] = v
  end
  return ui.label(props)
end

local function sectionHead(title, note, noteColor)
  return ui.row({ gap = S.sm, align = "center" }, {
    label(title, TYPE.section, "on_surface"),
    label(note, TYPE.meta, noteColor or "on_surface_variant", { flexGrow = 1, maxLines = 1, textAlign = "end" }),
  })
end

local function iconTile(icon, i)
  local selected = draft.icon == icon
  local content
  if icon.path == "" then
    local chrome = noctalia.appIconPath("google-chrome", ICON)
    content = if chrome
      then ui.image({ path = chrome, width = ICON, height = ICON, fit = "contain" })
      else ui.glyph({ name = "world", size = ICON - S.md, color = "on_surface_variant" })
  else
    content = ui.image({ path = icon.path, width = ICON, height = ICON, fit = "contain", radius = S.sm })
  end
  return ui.column({
    key = `icon-{i}-{icon.path}`,
    width = TILE,
    height = TILE,
    radius = RADIUS,
    align = "center",
    justify = "center",
    fill = if selected then "primary/0.2" else "surface_container",
    border = if selected then "primary" else "outline_variant",
    borderWidth = if selected then 2 else 1,
    tooltip = if icon.px > 0 then `{icon.source} · {icon.px} px` else icon.source,
    onClick = function()
      draft.icon, draft.iconTouched = icon, true
      render()
    end,
  }, { content })
end

-- Uma linha enquanto busca, a altura do caso comum: o painel (height =
-- "content") só cresce com mais de 7 ícones
local function iconGrid()
  local tiles = {}
  if fetching then
    for i = 1, ICONS_PER_ROW do
      table.insert(
        tiles,
        ui.box({ key = `loading-{i}`, width = TILE, height = TILE, radius = RADIUS, fill = "surface_container/0.5" })
      )
    end
  else
    for i, icon in ipairs(icons) do
      if #tiles < ICONS_PER_ROW * ICON_ROWS - 1 then
        table.insert(tiles, iconTile(icon, i))
      end
    end
    table.insert(tiles, iconTile(NO_ICON, 0))
  end
  local rows = {}
  for first = 1, #tiles, ICONS_PER_ROW do
    table.insert(
      rows,
      ui.row(
        { key = `icons-{first}`, gap = S.sm, align = "center" },
        table.move(tiles, first, math.min(first + ICONS_PER_ROW - 1, #tiles), 1, {})
      )
    )
  end
  return ui.column({ gap = S.sm }, rows)
end

local function keyCap(letter, layer, suggested)
  local owner = ownerOf(layer, letter)
  local selected = draft.layer == layer and draft.letter == letter
  local fill, color = "surface_container_highest", "on_surface"
  if selected then
    fill, color = "primary", "on_primary"
  elseif owner then
    fill, color = "surface_container/0.4", "on_surface_variant/0.4"
  elseif suggested then
    fill, color = "primary/0.2", "primary"
  end
  local props = {
    key = `key-{letter}`,
    width = KEY_W,
    height = KEY_H,
    radius = S.sm,
    align = "center",
    justify = "center",
    fill = fill,
    tooltip = owner or (if suggested then "Suggested" else "Free"),
  }
  if not owner then
    props.onClick = function()
      draft.layer, draft.letter, draft.keyTouched = layer, letter, true
      problem = ""
      render()
    end
  end
  return ui.row(props, { label(letter, TYPE.section, color) })
end

local function keyboard()
  -- em "None" o teclado mostra a camada de sempre: clicar numa tecla a escolhe
  local layer = if draft.layer == "" then shortcuts.LAYERS[1] else draft.layer
  local suggested = {}
  if nameOf() ~= "" then
    for _, letter in ipairs(shortcuts.suggest(nameOf(), layer, taken)) do
      suggested[letter] = true
    end
  end
  local rows = {}
  for i, letters in ipairs(shortcuts.ROWS) do
    local keys = {}
    for letter in letters:gmatch("%a") do
      table.insert(keys, keyCap(letter, layer, suggested[letter]))
    end
    table.insert(rows, ui.row({ key = `keys-{i}`, gap = S.sm, justify = "center" }, keys))
  end
  return ui.column({ gap = S.sm }, rows)
end

local function installedRow(app)
  local icon
  local path = if app.icon:sub(1, 1) == "/" then app.icon else noctalia.appIconPath(app.icon, ROW_ICON)
  if path then
    icon = ui.image({ path = path, width = ROW_ICON, height = ROW_ICON, fit = "contain", radius = S.xs })
  else
    icon = ui.glyph({ name = "world", size = ROW_ICON - S.sm, color = "on_surface_variant" })
  end

  local keys = keysOf[app.class]
  local note, noteColor = if keys then keys:gsub("%+", " + ") else "No shortcut", "on_surface_variant"
  local actions = {}
  if removing == app.id then
    note = "Removing…"
  elseif confirming == app.id then
    note = if keys then "Remove it and its shortcut?" else "Remove it?"
    noteColor = "on_surface"
    actions = {
      ui.button({
        key = "cancel",
        text = "Cancel",
        variant = "ghost",
        controlSize = "sm",
        onClick = function()
          confirming = ""
          render()
        end,
      }),
      ui.button({
        key = "remove",
        text = "Remove",
        variant = "destructive",
        controlSize = "sm",
        onClick = function()
          remove(app)
        end,
      }),
    }
  else
    if removeProblem.id == app.id then
      note, noteColor = removeProblem.text, "error"
    end
    actions = {
      ui.button({
        key = "ask",
        glyph = "trash",
        variant = "ghost",
        controlSize = "sm",
        tooltip = "Remove",
        -- uma remoção por vez: cada uma edita e aplica os mesmos arquivos
        enabled = removing == "" and not creating,
        onClick = function()
          confirming = app.id
          removeProblem = { id = "", text = "" }
          render()
        end,
      }),
    }
  end

  return ui.row({
    key = app.id,
    height = ROW_H,
    gap = S.md,
    paddingH = S.md,
    align = "center",
    radius = RADIUS,
    fill = "surface_container",
  }, {
    icon,
    ui.column({ flexGrow = 1, gap = 2 }, {
      label(app.name, TYPE.body, "on_surface", { maxLines = 1 }),
      label(note, TYPE.meta, noteColor, { maxLines = 1 }),
    }),
    ui.row({ gap = S.sm, align = "center" }, actions),
  })
end

local function installedView()
  local message
  if installed == nil then
    message = "Loading…"
  elseif listProblem ~= "" then
    message = listProblem
  elseif #installed == 0 then
    message = "No web apps yet"
  end
  if message then
    return ui.column(
      { key = "installed-empty", height = LIST_H, minHeight = LIST_H, align = "center", justify = "center", gap = S.md },
      {
        ui.glyph({ name = "world", size = 32, color = "on_surface_variant" }),
        label(message, TYPE.body, if listProblem ~= "" then "error" else "on_surface_variant"),
      }
    )
  end
  local rows = {}
  for _, app in ipairs(installed) do
    table.insert(rows, installedRow(app))
  end
  -- a altura vai na coluna: numa lista curta, a do ui.scroll não segura o painel
  return ui.column({ key = "installed", height = LIST_H, minHeight = LIST_H }, {
    ui.scroll({ flexGrow = 1, gap = S.sm }, rows),
  })
end

local function newView()
  local keysNote = if draft.letter == "" then "No shortcut" else shortcuts.spec(draft.layer, draft.letter)
  if existing() then
    -- sem --bind, o webapp-install não mexe no atalho que existe
    keysNote = if draft.letter == ""
      then "The current shortcut stays"
      else `{keysNote} · already set up, will be updated`
  end
  local iconNote, iconColor = "", "on_surface_variant"
  if fetching then
    iconNote = "Looking for icons…"
  elseif addingIcon then
    iconNote = "Getting that icon…"
  elseif iconProblem ~= "" then
    iconNote, iconColor = iconProblem, "error"
  elseif #icons > 0 then
    iconNote = if draft.icon.px > 0 then `{draft.icon.source} · {draft.icon.px} px` else draft.icon.source
  else
    iconNote = "Icons show up after the URL"
  end

  local layerIndex = 0
  for i, option in ipairs(LAYER_OPTIONS) do
    if option.value == draft.layer then
      layerIndex = i - 1
    end
  end

  return ui.column({ key = "new", gap = S.lg, align = "stretch" }, {
    ui.column({ gap = S.sm }, {
      ui.input({
        key = `url-{urlRev}`,
        value = draft.url,
        placeholder = "Site URL, like notion.so",
        controlSize = "lg",
        fontSize = 16,
        focus = true,
        selectAll = true,
        onChange = "onUrlChange",
        onSubmit = "onUrlSubmit",
      }),
      ui.input({
        key = `name-{nameRev}`,
        value = draft.name,
        placeholder = if draft.title ~= "" then `Name: {draft.title}` else "Name",
        onChange = "onNameChange",
        onSubmit = "onNameSubmit",
      }),
    }),

    ui.column({ gap = S.sm }, {
      sectionHead("Icon", iconNote, iconColor),
      iconGrid(),
      ui.input({
        key = `ref-{refRev}`,
        placeholder = "Other icon: image URL, file or dashboardicons.com name, then Enter",
        controlSize = "sm",
        fontSize = 12,
        onSubmit = "onRefSubmit",
      }),
    }),

    ui.column({ gap = S.sm }, {
      sectionHead("Shortcut", keysNote),
      -- numa linha centralizada, para ficar do tamanho das opções, sobre o teclado
      ui.row({ justify = "center" }, {
        ui.segmented({ options = LAYER_OPTIONS, selectedIndex = layerIndex, onChange = "onLayerChange" }),
      }),
      keyboard(),
    }),

    ui.row({ align = "center", gap = S.md }, {
      label(problem, TYPE.meta, "error", { flexGrow = 1, maxLines = 2 }),
      ui.button({
        text = if creating then "Creating…" elseif createAfterFetch then "Getting the icon…" else "Create",
        glyph = "plus",
        variant = "primary",
        enabled = not creating and not createAfterFetch,
        onClick = create,
      }),
    }),
  })
end

render = function()
  panel.render(ui.column({ gap = S.lg, align = "stretch" }, {
    ui.row({ align = "center", gap = S.sm }, {
      ui.glyph({ name = "world-plus", color = "primary" }),
      label("Web apps", TYPE.title, "on_surface", { flexGrow = 1 }),
      ui.segmented({
        options = VIEWS,
        selectedIndex = if view == "new" then 0 else 1,
        onChange = "onViewChange",
      }),
    }),
    if view == "new" then newView() else installedView(),
  }))
end

function onOpen(_context)
  render()
  loadShortcuts()
  loadInstalled()
end

-- Cada abertura começa do zero. Limpa ao fechar, e não ao abrir, para a busca
-- em curso ser descartada e o painel já nascer vazio, sem mostrar o de antes
function onClose()
  reset()
  render()
end

reset()
