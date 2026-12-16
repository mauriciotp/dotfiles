--!nonstrict
-- Indicador da barra (como o do Omarchy, shell/plugins/bar/indicators): o
-- glifo e o tempo até o próximo lembrete. Some quando não há nenhum; o clique
-- abre o painel.

local isVertical = barWidget.isVertical()
local list = noctalia.state.get("reminders.list") or {}

function onClick()
  noctalia.togglePanel("mauriciotp/reminders:panel")
end

-- "12m", "1:05" (horas), ou "45s" no último minuto
local function left(seconds)
  if seconds < 60 then
    return `{seconds}s`
  end
  local minutes = math.ceil(seconds / 60)
  if minutes < 60 then
    return `{minutes}m`
  end
  return string.format("%d:%02d", minutes // 60, minutes % 60)
end

local function render()
  local now = math.floor(noctalia.nowMs() / 1000)
  local nextAt = nil
  for _, r in ipairs(list) do
    if r.at > now then
      nextAt = r.at
      break
    end
  end
  if nextAt == nil then
    barWidget.setVisible(false)
    return
  end
  barWidget.setVisible(true)
  local container = if isVertical then ui.column else ui.row
  barWidget.render(container({ gap = 4, align = "center", justify = "center" }, {
    ui.glyph({ name = "alarm", color = "on_surface" }),
    ui.label({ text = left(nextAt - now), color = "on_surface", textAlign = "center" }),
  }))
end

noctalia.state.watch("reminders.list", function(value)
  list = value or {}
  render()
end)

noctalia.setUpdateInterval(1000)
function update()
  render()
end

render()
