--!nonstrict
-- Serviço dos indicadores: junta os três estados em indicators.state
-- ({ dnd, nightlight, caffeine }, booleanos), que o widget observa.
--   night light: pelo watch do noctalia.nightlight, na hora;
--   não perturbe e caffeine: não têm watch na API. Releem logo depois do
--   atalho (IPC refresh, keybinds.lua) e do clique no glifo (indicators.refresh,
--   que o widget publica) e, para o que muda por fora (o control center), a
--   cada 10 s.

local state = { dnd = false, nightlight = false, nightlightForced = false, caffeine = false }

local function publish()
  noctalia.state.set("indicators.state", {
    dnd = state.dnd,
    nightlight = state.nightlight,
    nightlightForced = state.nightlightForced,
    caffeine = state.caffeine,
  })
end

local function refresh()
  noctalia.runAsync({ "noctalia", "msg", "notification-dnd-status" }, function(res)
    local on = res.exitCode == 0 and res.stdout:match("^%s*on") ~= nil
    if on ~= state.dnd then
      state.dnd = on
      publish()
    end
  end)
  -- a linha do noctalia: "noctalia <uid> <usuário> <pid> noctalia idle Caffeine block"
  noctalia.runAsync({ "systemd-inhibit", "--list", "--no-pager", "--no-legend" }, function(res)
    local on = false
    if res.exitCode == 0 then
      for line in res.stdout:gmatch("[^\n]+") do
        if line:match("^noctalia%s") and line:match("%sidle%s+Caffeine") then
          on = true
          break
        end
      end
    end
    if on ~= state.caffeine then
      state.caffeine = on
      publish()
    end
  end)
end

noctalia.nightlight.watch(function(s)
  local active = s.active == true
  local forced = s.force == true
  if active ~= state.nightlight or forced ~= state.nightlightForced then
    state.nightlight = active
    state.nightlightForced = forced
    publish()
  end
end)

noctalia.state.watch("indicators.refresh", function(_stamp)
  refresh()
end)

function onIpc(event, _payload)
  if event == "refresh" then
    refresh()
  else
    noctalia.log(`unknown IPC event: {event}`)
  end
end

noctalia.setUpdateInterval(10000)
function update()
  refresh()
end

publish()
refresh()
