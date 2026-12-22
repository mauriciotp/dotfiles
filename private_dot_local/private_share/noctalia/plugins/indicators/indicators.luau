--!nonstrict
-- Widget dos indicadores: um glifo para cada estado ligado, na cor do texto
-- da barra, como os outros indicadores da barra (gravação, lembretes). Sem nenhum
-- ligado, some. Clique no glifo desliga aquele estado:
--   não perturbe  notification-dnd-toggle
--   night light   forçado: tira o forçado; pelo horário: desliga o horário
--                 (volta pelo SUPER+CTRL+N ou pelo control center)
--   caffeine      caffeine-toggle

local isVertical = barWidget.isVertical()
local current = noctalia.state.get("indicators.state") or {}

-- depois do clique, pede ao serviço que releia na hora, sem esperar a
-- próxima leitura. O pedido vai pelo canal de estado do plugin (o valor é só
-- um carimbo de hora, para a chave mudar), sem abrir outro processo
local function msg(command)
  noctalia.runAsync({ "noctalia", "msg", command }, function(_res)
    noctalia.state.set("indicators.refresh", noctalia.nowMs())
  end)
end

local function item(key, glyph, tooltip, onClick)
  return ui.row({ key = key, align = "center", justify = "center", tooltip = tooltip, onClick = onClick }, {
    ui.glyph({ name = glyph, color = "on_surface" }),
  })
end

local function render()
  local items = {}
  if current.dnd then
    table.insert(
      items,
      item("dnd", "bell-off", "Do not disturb (click to turn off)", function()
        msg("notification-dnd-toggle")
      end)
    )
  end
  if current.nightlight then
    table.insert(
      items,
      item("nightlight", "moon", "Night light (click to turn off)", function()
        if current.nightlightForced then
          noctalia.nightlight.toggleForce()
        else
          noctalia.nightlight.toggle()
        end
      end)
    )
  end
  if current.caffeine then
    table.insert(
      items,
      item("caffeine", "coffee", "Stay awake (click to turn off)", function()
        msg("caffeine-toggle")
      end)
    )
  end
  if #items == 0 then
    barWidget.setVisible(false)
    return
  end
  barWidget.setVisible(true)
  local container = if isVertical then ui.column else ui.row
  barWidget.render(container({ gap = 8, align = "center", justify = "center" }, items))
end

noctalia.state.watch("indicators.state", function(value)
  current = value or {}
  render()
end)

render()
