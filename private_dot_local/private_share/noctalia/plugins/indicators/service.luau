--!nonstrict
-- Serviço dos indicadores: junta os três estados em indicators.state
-- ({ dnd, nightlight, caffeine }, booleanos), que o widget observa.
--   night light: pelo watch do noctalia.nightlight, na hora;
--   não perturbe e caffeine: não têm watch na API, então a cada 2 s (e logo
--   depois de um clique, pelo IPC refresh que o widget manda).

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
    local on = res ~= nil and res.exitCode == 0 and res.stdout:match("^%s*on") ~= nil
    if on ~= state.dnd then
      state.dnd = on
      publish()
    end
  end)
  -- a linha do noctalia: "noctalia <uid> <usuário> <pid> noctalia idle Caffeine block"
  noctalia.runAsync({ "systemd-inhibit", "--list", "--no-pager", "--no-legend" }, function(res)
    local on = false
    if res ~= nil and res.exitCode == 0 then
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

function onIpc(event, _payload)
  if event == "refresh" then
    refresh()
  else
    noctalia.log(`unknown IPC event: {event}`)
  end
end

noctalia.setUpdateInterval(2000)
function update()
  refresh()
end

publish()
refresh()
