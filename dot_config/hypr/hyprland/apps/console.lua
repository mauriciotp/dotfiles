-- Console do Claude (SUPER+crase, hyprland/keybinds.lua): o especial "console"
-- vira um painel logo abaixo da barra, com metade da altura da tela, por cima do
-- workspace em que você está. O app (Ghostty com o claude no ~/SecondBrain) e a
-- regra que o manda para cá vêm da tabela toggles do variables.lua, como o btop
-- e o Spotify; o escurecido de fundo é o dim_special de sempre. A animação é a
-- de especial do preset ativo (o Omarchy troca a de todos os especiais para
-- descer do topo; aqui não).
--
-- Adaptado do Omarchy (default/hypr/qconsole.lua).

local F = require("utils.functions")
local vars = require("variables")

local CONSOLE = "special:console"

-- espaço entre a barra do Noctalia e o painel: o mesmo das janelas normais.
-- O Omarchy encosta o painel na barra (0), que lá é uma faixa inteira; com as
-- ilhas flutuantes do Noctalia, ele parecia colado
local TOP = vars.window_gaps_out

-- fração da altura útil da tela que o painel ocupa, logo abaixo da barra
local SHARE = 0.5
-- com uma janela só, o painel é uma faixa centralizada BOX vezes mais larga que
-- alta, e não a largura inteira; uma segunda janela devolve a largura toda,
-- menos a margem das janelas (duas janelas dividindo meia largura ficam
-- estreitas demais)
local BOX = 2

-- O tamanho vem das margens (gaps_out) do workspace, e não de uma regra de
-- janela: a regra de janela é calculada uma vez, quando a janela abre, e o
-- painel ficaria errado depois de trocar de tela (monitor ↔ TV). As margens são
-- refeitas sempre que a tela do console muda. Esta regra vem depois da de
-- todos os especiais (gaps_out = 30, hyprland/rules.lua) e vale por cima dela.
local beside, below = nil, nil

--- Grava a regra só quando as margens mudam: cada regra nova agenda uma
--- atualização geral, e o monitor.focused dispara a cada troca de tela.
---@param side integer margem de cada lado (a de cima é TOP)
---@param bottom integer margem de baixo
---@return boolean mudou
local function cover(side, bottom)
	if beside == side and below == bottom then
		return false
	end
	beside, below = side, bottom
	hl.workspace_rule({
		workspace = CONSOLE,
		-- sem gaps_in: entre as janelas vale o de todas (general.gaps_in). O
		-- Omarchy zera, mas lá o console costuma ter uma janela só
		gaps_out = { top = TOP, right = side, bottom = bottom, left = side },
		-- só tem foco quando está aberto, e o escurecido já o separa do resto
		no_border = true,
	})
	return true
end

--- Uma janela lado a lado só (as flutuantes não contam: as margens não as
--- posicionam).
---@return boolean
local function alone()
	return F.tiled_count(CONSOLE) <= 1
end

--- Calcula as margens para a tela dada.
---@param monitor? HL.Monitor
---@return boolean mudou
local function fit(monitor)
	-- tela que acabou de sair responde nil a tudo (a TV desligada, por exemplo)
	if not monitor or not monitor.scale or monitor.scale <= 0 then
		return false
	end
	-- tamanho lógico (as margens são lógicas), já com a tela girada, menos a
	-- área reservada (a barra do Noctalia), que já vem em lógicos. O stub diz
	-- number|table, mas o LuaMonitor.cpp do 0.57 sempre entrega a tabela
	local width, height = F.screen_size(monitor)
	local reserved = monitor.reserved --[[@as { top?: number, right?: number, bottom?: number, left?: number }]]
	height = height - (reserved.top or 0) - (reserved.bottom or 0)
	width = width - (reserved.left or 0) - (reserved.right or 0)

	local tall = math.floor(height * SHARE)
	local wide = width
	if alone() then
		wide = math.min(width, tall * BOX)
	end
	-- a altura do painel continua sendo SHARE da área útil; o TOP sai de baixo.
	-- Dos lados, pelo menos o TOP: com duas janelas, o painel não encosta nas
	-- bordas da tela, como as janelas normais
	local side = math.max(TOP, math.floor((width - wide) / 2))
	return cover(side, math.max(0, math.floor(height - tall - TOP)))
end

--- A tela em que o console está aberto; fechado, a que vai mostrá-lo.
---@return HL.Monitor?
local function console_monitor()
	local ws = hl.get_workspace(CONSOLE)
	local mon = ws and ws.visible and ws.monitor
	if mon and mon.scale and mon.scale > 0 then
		return mon
	end
	return hl.get_active_monitor()
end

---@param monitor? HL.Monitor
local function refit(monitor)
	if fit(monitor or console_monitor()) then
		-- aplica as margens já, para o painel não mudar de tamanho depois de
		-- aparecer
		hl.exec_scheduled_prop_refresh_immediately()
	end
end

-- Até ler uma tela, cobre a área toda, para o console nunca abrir sem regra.
-- No reload, começa pela tela em que ele já está.
cover(0, 0)
fit(console_monitor())

-- Eventos de tela: a conta roda logo depois do evento (F.later), como as
-- passadas do utils/workspaces.lua. Dentro dele, a tela que liga ou desliga
-- pode estar pela metade, e mexer ali pode travar o Hyprland. Telas que entram
-- e saem pelo monitor.added/removed, e não pelo layout_changed, que sai duas ou
-- três vezes por troca de tela.
local function refit_later()
	F.later(function()
		refit()
	end)
end
hl.on("monitor.added", refit_later)
hl.on("monitor.removed", refit_later)
-- com o console fechado, ele abre na tela em foco (console_monitor): a regra
-- acompanha o foco para já ter as margens dessa tela quando ele aparecer
hl.on("monitor.focused", refit_later)
-- depois do evento, o console já está na tela nova (console_monitor)
hl.on("workspace.move_to_monitor", function(ws)
	if ws and ws.name == CONSOLE then
		refit_later()
	end
end)

-- o especial abre na tela em que a tecla foi apertada: usa a tela recebida, e
-- já, para o painel não mudar de tamanho depois de aparecer
hl.on("workspace.special_active", function(ws, mon)
	if ws and ws.name == CONSOLE then
		refit(mon)
	end
end)

-- A faixa centralizada depende de quantas janelas há no console, então a conta
-- é refeita quando janelas abrem, fecham, entram, saem ou flutuam. Só com o
-- console visível: fechado, ele é ajustado ao abrir (special_active), e cada
-- janela aberta em qualquer lugar regravaria a regra à toa.
local function recount()
	local ws = hl.get_workspace(CONSOLE)
	if ws and ws.visible then
		refit()
	end
end

hl.on("window.open", recount)
hl.on("window.destroy", recount)
hl.on("window.move_to_workspace", recount)
hl.on("window.update_rules", recount)
