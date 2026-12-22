--!nonstrict
-- Painel dos lembretes (SUPER+CTRL+R, ou clique no indicador da barra).
--
-- O fluxo é o do Omarchy (shell/plugins/reminders/ReminderFlow.qml): um campo
-- só, primeiro os minutos, Enter, depois a mensagem, Enter, e o painel fecha.
-- Minutos inválidos mostram o erro embaixo e o campo continua. Mensagem vazia
-- fica com a padrão do timer ("N min are up"). Esc fecha (o host).
--
-- O visual segue o dos painéis do Noctalia (como o thepunkoff/pomodoro):
-- cabeçalho com glifo e título, o campo, e os pendentes embaixo, cada um com
-- um X para cancelar, e "Clear all". Quem agenda e cancela é o timer; a lista
-- vem do serviço (reminders.list).

local TIMER = noctalia.expandPath("~/.local/bin/timer")

local SPACE = 16
local ROW_H = 48
local RADIUS = 12

local list = noctalia.state.get("reminders.list") or {}
local step = "minutes" -- "minutes" → "message"
local minutes = 0
local text = ""
local problem = ""
-- O ui.input é "não controlado" (o value só vale quando o campo é criado):
-- chave nova a cada abertura e a cada passo, para o campo nascer vazio e com
-- o foco (como no seletor de temas)
local opened = 0

local render

local function now()
  return math.floor(noctalia.nowMs() / 1000)
end

-- "in 12 min", "in 1 h 05", "in 45 s"
local function left(seconds)
  if seconds < 60 then
    return `in {math.max(seconds, 0)} s`
  end
  local m = math.ceil(seconds / 60)
  if m < 60 then
    return `in {m} min`
  end
  return string.format("in %d h %02d", m // 60, m % 60)
end

local function pending()
  local out, t = {}, now()
  for _, r in ipairs(list) do
    if r.at > t then
      table.insert(out, r)
    end
  end
  return out
end

function onInputChange(value)
  text = value
  if problem ~= "" then
    problem = ""
    render()
  end
end

function onInputSubmit(value)
  local input = (if type(value) == "string" then value else text):match("^%s*(.-)%s*$")
  if step == "minutes" then
    if input == "" then
      panel.close()
      return
    end
    local n = if input:match("^%d+$") then tonumber(input) else nil
    if n == nil or n <= 0 then
      problem = "Minutes must be a whole number above 0."
      render()
      return
    end
    minutes = n
    step = "message"
    text = ""
    render()
    return
  end
  local argv = { TIMER, tostring(minutes) }
  if input ~= "" then
    table.insert(argv, input)
  end
  noctalia.runAsync(argv, function(_res) end)
  panel.close()
end

local function cancel(unit)
  noctalia.runAsync({ TIMER, "cancel", unit }, function(_res) end)
end

function onClearAll()
  noctalia.runAsync({ TIMER, "clear" }, function(_res) end)
end

local function row(r, t)
  return ui.row({
    key = r.unit,
    height = ROW_H,
    gap = SPACE / 2 + 4,
    paddingH = SPACE / 2,
    align = "center",
    radius = RADIUS,
    fill = "surface_container",
  }, {
    ui.glyph({ name = "alarm", size = 18, color = "primary" }),
    ui.column({ flexGrow = 1, gap = 2 }, {
      ui.label({ text = r.message, fontSize = 13, fontWeight = "medium", color = "on_surface" }),
      ui.label({ text = `{left(r.at - t)} · at {r.clock}`, fontSize = 12, color = "on_surface_variant" }),
    }),
    ui.button({
      glyph = "x",
      variant = "ghost",
      onClick = function()
        cancel(r.unit)
      end,
    }),
  })
end

render = function()
  local items = pending()
  local t = now()

  local hint
  if problem ~= "" then
    hint = ui.label({ text = problem, fontSize = 12, color = "error" })
  elseif step == "message" then
    hint = ui.label({
      text = `In {minutes} min. Leave it empty for "{minutes} min are up".`,
      fontSize = 12,
      color = "on_surface_variant",
    })
  else
    hint = ui.label({ text = "Enter the minutes, then the message.", fontSize = 12, color = "on_surface_variant" })
  end

  local rows = {}
  if #items == 0 then
    table.insert(rows, ui.label({ text = "No pending reminders", fontSize = 13, color = "on_surface_variant" }))
  else
    for _, r in ipairs(items) do
      table.insert(rows, row(r, t))
    end
  end

  panel.render(ui.column({ flexGrow = 1, gap = SPACE, align = "stretch" }, {
    -- cabeçalho
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "alarm", color = "primary" }),
      ui.label({ text = "Reminders", fontSize = 18, fontWeight = "bold", color = "on_surface", flexGrow = 1 }),
      ui.label({
        text = if #items == 0 then "" else `{#items} pending`,
        fontSize = 12,
        color = "on_surface_variant",
      }),
    }),

    -- o campo do fluxo do Omarchy
    ui.column({ gap = 6 }, {
      ui.input({
        key = `input-{opened}-{step}`,
        placeholder = if step == "minutes" then "Remind in minutes..." else "Reminder message...",
        controlSize = "lg",
        fontSize = 16,
        submitOnEnter = true,
        focus = true,
        onChange = "onInputChange",
        onSubmit = "onInputSubmit",
      }),
      hint,
    }),

    ui.separator({}),

    -- pendentes
    ui.scroll({ flexGrow = 1, gap = 6 }, rows),

    ui.button({
      text = "Clear all",
      glyph = "trash",
      onClick = "onClearAll",
      enabled = #items > 0,
      height = 35,
    }),
  }))
end

function onOpen(_context)
  opened += 1
  step = "minutes"
  minutes = 0
  text = ""
  problem = ""
  -- "in 12 min" anda enquanto o painel está aberto: update() a cada segundo,
  -- só com ele aberto (o host para o tique ao fechar). A chave do campo não
  -- muda, então o que está sendo digitado continua lá
  panel.setWantsSecondTicks(true)
  render()
end

function update()
  render()
end

noctalia.state.watch("reminders.list", function(value)
  list = value or {}
  render()
end)

render()
