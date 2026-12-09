--!nonstrict
-- Serviço dos lembretes: lê o "timer show --tsv" e publica a lista em
-- reminders.list, que o painel e o indicador observam. Relê no início, quando
-- o timer avisa (noctalia msg plugin mauriciotp/reminders:reminders all
-- refresh, a cada lembrete criado, disparado ou cancelado) e, por garantia, a
-- cada minuto.

local TIMER = noctalia.expandPath("~/.local/bin/timer")

local function refresh()
  noctalia.runAsync({ TIMER, "show", "--tsv" }, function(res)
    local list = {}
    if res ~= nil and res.exitCode == 0 then
      -- unidade, epoch do disparo, HH:MM, mensagem
      for line in res.stdout:gmatch("[^\n]+") do
        local unit, at, clock, message = line:match("^([^\t]*)\t(%d+)\t([^\t]*)\t(.*)$")
        if unit then
          table.insert(list, { unit = unit, at = tonumber(at), clock = clock, message = message })
        end
      end
    end
    table.sort(list, function(a, b)
      return a.at < b.at
    end)
    noctalia.state.set("reminders.list", list)
  end)
end

function onIpc(event, _payload)
  if event == "refresh" then
    refresh()
  else
    noctalia.log(`unknown IPC event: {event}`)
  end
end

noctalia.setUpdateInterval(60000)
function update()
  refresh()
end

refresh()
