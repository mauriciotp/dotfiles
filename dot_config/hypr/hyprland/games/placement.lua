-- Onde jogos e launchers ficam, e a volta ao launcher quando o jogo acaba. Os
-- launchers (o Big Picture, o ES-DE, a janela do gamescope; games/catalog.lua)
-- seguem o modelo do Big Picture (plano de 2026-12-18, "launchers e jogos num
-- modelo só", no vault):
--   launcher  fica onde abriu, em tela cheia; aberto ou movido para o 10 da
--             tela, vai para o 9 da mesma tela
--   jogo      vai sozinho para o 10 da tela do launcher usado por último; sem
--             launcher, para o 10 da tela onde se clicou para abri-lo
-- O 10 de cada tela (W.GAMES_SLOT, SUPER+0) é só dos jogos, e só cabe uma
-- janela em tela cheia por workspace: com o launcher no 10, o jogo que chega lá
-- tomava a tela cheia dele.
--
-- O gamescope é um compositor dentro do Hyprland: o Hyprland só enxerga a
-- janela dele, e a Steam, o ES-DE e os jogos lá dentro são assunto do
-- gamescope. A janela inteira é um launcher aqui, e um jogo para os efeitos
-- (tag game, games/rules.lua).
--
-- Este arquivo também é um módulo: apps/steam.lua (o Big Picture),
-- games/process.lua (os jogos nativos da Steam) e games/cursor.lua usam as
-- funções dele. (O modo "current" do Omarchy, o jogo flutuando no workspace em
-- foco, saiu em 2026-12-18: sem uso desde 2026-12-17, dobrava os caminhos de
-- cada evento.)
local F = require("utils.functions")
local W = require("utils.workspaces")
local R = require("hyprland.games.rules")

local M = {}

--- A tag dos launchers: pela regra (games/catalog.lua) ou pelo dispatcher (o
--- Big Picture, que só vira Big Picture depois de abrir; apps/steam.lua)
M.TAG = "launcher"

-- O workspace do launcher que abriu ou foi movido para o 10 (decisão de
-- 2026-12-02, do Big Picture)
local LAUNCHER_SLOT = 9

---@param w? HL.Window
---@return boolean
function M.is_launcher(w)
	return F.has_tag(w, M.TAG)
end

--- O workspace onde o launcher fica: o mesmo, ou o 9 se era o 10 da tela
---@param id integer
---@return integer
function M.outside_games_workspace(id)
	local ws = hl.get_workspace(id)
	local m = ws and ws.monitor
	if m and id == W.id(W.GAMES_SLOT, m) then
		return W.id(LAUNCHER_SLOT, m)
	end
	return id
end

--- Outra janela, que não é launcher, está em tela cheia no workspace? Um
--- launcher toma a tela cheia de outro (o ES-DE aberto pelo Big Picture fica
--- por cima dele), mas não a de um jogo ou de um vídeo
---@param workspace_id integer
---@param w HL.Window
---@return boolean
local function other_fullscreen_on(workspace_id, w)
	local ws = hl.get_workspace(workspace_id)
	local fullscreen = ws and ws.fullscreen_window
	return fullscreen ~= nil and fullscreen.address ~= w.address and not M.is_launcher(fullscreen)
end

--- Põe o launcher no workspace id (se já não está lá) e em tela cheia
---@param w HL.Window
---@param id? integer o destino; nil: fica onde está
---@param follow boolean o foco vai junto
function M.settle(w, id, follow)
	local sel = F.selector(w)
	if id and id ~= (w.workspace and w.workspace.id) then
		hl.dispatch(hl.dsp.window.move({ window = sel, workspace = tostring(id), follow = follow }))
	end
	if not F.is_fullscreen(w) and not other_fullscreen_on(id or (w.workspace and w.workspace.id) or 0, w) then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = sel }))
	end
end

-- Launcher da lista: na abertura, fica no workspace pedido por recado de
-- script ou onde abriu, fora do 10, em tela cheia. O recado tem o nome da
-- classe: o steam-bigpicture deixa o "gamescope" com o workspace que a tela
-- pedida mostra. Sem ele o gamescope nascia na tela em foco quando a janela
-- aparece: o script põe o foco na TV, mas até o gamescope abrir (segundos) o
-- foco pode ter voltado ao monitor (o mouse ainda está lá) e ele abria no
-- monitor com o tamanho da TV. O Big Picture tem caminho próprio
-- (apps/steam.lua): ele só ganha a tag depois de abrir.
hl.on("window.open", function(w)
	if not M.is_launcher(w) then
		return
	end
	local id = F.hint_take(w.class) or (w.workspace and w.workspace.id)
	M.settle(w, id and M.outside_games_workspace(id), true)
end)

-- Launcher movido para o 10 (SUPER+SHIFT+0 ou SUPER+CTRL+0, por exemplo):
-- volta para o 9 da mesma tela. Depois do evento (F.later): ele sai do meio
-- da mudança de workspace, antes de o dispatcher terminar (Window.cpp do
-- Hyprland 0.57, moveToWorkspace). O foco vai junto só se estava nele, isto é,
-- se você seguiu a janela; com o "(stay)" fica onde está.
-- Com o jogo já em tela cheia no 10, a chegada do launcher (que leva a tela
-- cheia junto; GlobalWindowController.cpp do Hyprland 0.57) tira a do jogo,
-- que não volta sozinha (testado num Hyprland aninhado, 2026-12-02). No
-- evento, o launcher ainda não tem a tela cheia no destino: quem está em tela
-- cheia ali é o jogo, que a recebe de volta depois da volta ao 9
hl.on("window.move_to_workspace", function(w, ws)
	if not M.is_launcher(w) then
		return
	end
	local sel = F.selector(w)
	local displaced = ws and ws.fullscreen_window
	local displaced_sel = displaced and displaced.address ~= w.address and F.selector(displaced) or nil
	F.later(function()
		local launcher = hl.get_window(sel) -- nil se ela fechou nesse meio-tempo
		local from = launcher and launcher.workspace and launcher.workspace.id
		if not (launcher and from) then
			return
		end
		local target = M.outside_games_workspace(from)
		if target == from then
			return
		end
		local active = hl.get_active_window()
		M.settle(launcher, target, active ~= nil and active.address == launcher.address)
		local game = displaced_sel and hl.get_window(displaced_sel)
		if game and game.workspace and game.workspace.id == from and not F.is_fullscreen(game) then
			hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = displaced_sel }))
		end
	end)
end)

-- ===== Onde o jogo abre =====

--- Tela da última janela em foco que não é jogo: onde se clicou para abrir o
--- jogo (o launcher do Vodka, a Steam, um terminal). É ela que decide o 10 do
--- jogo, e não a tela em foco quando a janela abre: o jogo do Wine pode puxar
--- o foco para outra tela antes disso (veja a regra game-workspace, mais
--- abaixo, onde ela é atualizada)
---@type HL.Monitor?
local last_non_game_monitor

--- O 10 da tela do launcher usado por último (quem abriu o jogo), se há um
--- aberto: com o foco ou o mouse na outra tela, o jogo iria para o 10 dela.
--- Senão, o 10 da tela da última janela que não é jogo (acima) e, sem ela, o
--- da tela da própria janela
---@param w HL.Window
---@return integer
local function game_workspace(w)
	local from = M.last_used()
	return W.id(W.GAMES_SLOT, from and from.monitor or last_non_game_monitor or w.monitor)
end

--- Manda a janela ao 10 do jogo (game_workspace), se ela ainda não está lá
---@param w HL.Window
---@param follow boolean o foco vai junto
function M.send_to_games(w, follow)
	local target = game_workspace(w)
	if w.workspace and w.workspace.id == target then
		return
	end
	hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(target), follow = follow }))
end

-- Regra game-workspace: onde o jogo abre (veja o topo), menos os launchers que
-- também são jogo (o gamescope): eles ficam onde abriram.
--
-- Por regra, para a janela já nascer no lugar: no 10 da tela onde se clicou
-- para abrir o jogo (last_non_game_monitor, no topo). Com o r~10, a regra
-- usava a tela em foco quando a janela abre, e o jogo do Wine puxa o foco: o
-- Vodka abre uma janela no QHD, o foco pula sozinho para o vertical e a janela
-- do jogo nasce lá, no 20 (socket de eventos, 2026-12-19). Suspeita, sem
-- prova: o Wine põe a janela a partir do (0,0) do X11, que é a tela mais à
-- esquerda (a janela nasceu em x=-1472 com 2552 de largura, colada à borda
-- direita do vertical); o xrandr --primary (hyprland/monitors.lua) não muda
-- isso.
--
-- A regra é estática, só vale na abertura, então o workspace é escrito por
-- extenso e a regra é registrada de novo quando a tela muda: o mesmo nome
-- substitui a anterior, e ela continua vendo a tag game das regras de antes
-- (testado num Hyprland aninhado, 2026-12-19). Sem tela conhecida (a partida
-- do Hyprland, antes do primeiro foco), vale o r~10.
local GAME_ELSEWHERE = { tag = "game", class = R.NOT_LAUNCHER }
local game_rule_workspace ---@type string? o workspace que a regra usa agora

--- Registra a regra de novo se o 10 da tela guardada mudou
local function update_game_rule()
	local m = last_non_game_monitor
	local workspace = m and tostring(W.id(W.GAMES_SLOT, m)) or ("r~" .. W.GAMES_SLOT)
	if workspace == game_rule_workspace then
		return
	end
	game_rule_workspace = workspace
	F.window("game-workspace", GAME_ELSEWHERE, { workspace = workspace })
end

hl.on("window.active", function(w)
	if w and w.monitor and not F.has_tag(w, "game") then
		last_non_game_monitor = w.monitor
		update_game_rule()
	end
end)

--- A tela está ligada? hl.get_monitors() lista só as ligadas; uma que saiu
--- devolve nil no name (LuaMonitor.cpp do Hyprland 0.57)
---@param m? HL.Monitor
---@return boolean
local function monitor_on(m)
	local name = m and m.name
	for _, on in ipairs(hl.get_monitors() or {}) do
		if on.name == name then
			return true
		end
	end
	return false
end

-- os blocos de workspaces mudam com as telas (utils/workspaces.lua): o 10 de
-- uma tela pode mudar de id. Depois do evento (F.later), com os blocos novos.
-- A tela guardada que desligou (a TV pelo SUPER+ALT+O) vira a tela em foco:
-- sem bloco, o W.id devolvia o 10 cru, o do QHD, e o foco que cai num
-- workspace vazio não dispara o window.active que a trocaria
for _, event in ipairs({ "monitor.added", "monitor.removed" }) do
	hl.on(event, function()
		F.later(function()
			if not monitor_on(last_non_game_monitor) then
				last_non_game_monitor = hl.get_active_monitor()
			end
			update_game_rule()
		end)
	end)
end

-- Na carga da config (a partida e todo reload, que zera o Lua): a tela da
-- janela em foco, se não é jogo; senão, a tela em foco
local active = hl.get_active_window()
if active and active.monitor and not F.has_tag(active, "game") then
	last_non_game_monitor = active.monitor
else
	last_non_game_monitor = hl.get_active_monitor()
end
update_game_rule()

-- Confere, na abertura, o workspace dos jogos que ganham a tag por regra
-- (Proton, .exe, content, Lichii), menos os launchers (o gamescope). A
-- regra não sabe se o Big Picture ou o ES-DE estão abertos: com eles, o jogo
-- vai para o 10 da tela deles (game_workspace), como os jogos nativos da Steam
-- (games/process.lua)
hl.on("window.open", function(w)
	if not F.has_tag(w, "game") or M.is_launcher(w) then
		return
	end
	M.send_to_games(w, true)
end)

-- ===== A volta ao launcher =====
-- Duas regras para todos os launchers, no lugar das voltas caso a caso:
--   1. o 10 à mostra ficou vazio: o foco volta ao launcher usado por último
--      naquela tela, em tela cheia (o jogo a tirou). Sem isto o foco fica no
--      10 vazio; só a Steam voltava sozinha, porque pede o foco
--      (misc.focus_on_activate). Vale para a última janela do 10, seja qual
--      for, e não só para o jogo: no fim do jogo o Lichii já devolveu o foco ao
--      ES-DE, mas uma janela dele que sobrou no 10 (a do "Close Lichii?") pede
--      o foco ao fechar, o Hyprland aceita, e ela e a principal fecham sem a
--      tag game (visto na sessão real, 2026-12-18)
--   2. um launcher fechou e há outro no mesmo workspace (o ES-DE aberto pelo
--      Big Picture, por cima dele): esse ganha o foco e a tela cheia. Sem olhar
--      se o que fechou estava em tela cheia: o ES-DE sai dela sozinho antes de
--      fechar, e o Big Picture ficava flutuando (visto na sessão real,
--      2026-12-18). Fechar o ES-DE aberto pelo menu não leva o foco ao Big
--      Picture de outro workspace
-- Testadas num Hyprland aninhado (2026-12-18).

--- Quanto menor, mais recente: o focus_history_id é a posição no histórico de
--- foco (0 é a janela em foco); quem nunca teve foco fica por último
---@param w HL.Window
---@return number
local function recency(w)
	local id = w.focus_history_id
	return (id and id >= 0) and id or math.huge
end

--- O launcher usado por último: na tela dada, ou em qualquer uma
---@param screen? string o nome da tela (monitor.name)
---@return HL.Window?
function M.last_used(screen)
	local best
	for _, w in ipairs(hl.get_windows() or {}) do
		local here = not screen or (w.monitor ~= nil and w.monitor.name == screen)
		if here and M.is_launcher(w) and (not best or recency(w) < recency(best)) then
			best = w
		end
	end
	return best
end

--- Foco no launcher, de novo em tela cheia
---@param w HL.Window
local function bring_back(w)
	local sel = F.selector(w)
	hl.dispatch(hl.dsp.focus({ window = sel }))
	if not F.is_fullscreen(w) then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = sel }))
	end
end

--- O jogo acabou na tela dada: o foco volta ao launcher usado por último nela,
--- se há um (regra 1)
---@param screen string
local function back_from_game(screen)
	local launcher = M.last_used(screen)
	if launcher then
		bring_back(launcher)
	end
end

--- Outra janela no workspace, que não a de endereço except (e que passa no
--- teste, se há um), a usada por último
---@param workspace integer
---@param except string
---@param pred? fun(w: HL.Window): boolean
---@return HL.Window?
local function other_on(workspace, except, pred)
	local best
	for _, w in ipairs(hl.get_workspace_windows(tostring(workspace)) or {}) do
		if w.address ~= except and (not pred or pred(w)) and (not best or recency(w) < recency(best)) then
			best = w
		end
	end
	return best
end

-- O destroy é o momento certo (a janela já saiu da tela), mas ali ela vem sem
-- workspace (visto num Hyprland aninhado, 2026-12-18); o close o tem. Então o
-- close guarda o que o destroy precisa, por endereço, e o destroy apaga. Dura
-- uma fração de segundo: um reload no meio, que zera o Lua, só perde aquela
-- volta (limite aceito).
---@class ClosingWindow
---@field workspace integer
---@field launcher boolean
---@field games_shown boolean estava no 10 da tela, com o 10 à mostra
---@field screen? string
local closing = {} ---@type table<string, ClosingWindow>

hl.on("window.close", function(w)
	if not (w and w.workspace) then
		return
	end
	local launcher = M.is_launcher(w)
	local m, id = w.monitor, w.workspace.id
	-- só com o 10 à mostra: o jogo que cai com você em outro workspace não
	-- puxa o foco para o launcher
	local shown = m ~= nil and m.active_workspace ~= nil and m.active_workspace.id == id
	local games_shown = not launcher and shown and id == W.id(W.GAMES_SLOT, m)
	if not (launcher or games_shown) then
		return
	end
	closing[w.address] = {
		workspace = id,
		launcher = launcher,
		games_shown = games_shown,
		screen = m and m.name,
	}
end)

hl.on("window.destroy", function(w)
	local c = w and closing[w.address]
	if not c then
		return
	end
	closing[w.address] = nil
	if c.launcher then
		local other = other_on(c.workspace, w.address, M.is_launcher)
		if other then
			bring_back(other)
		end
	elseif c.games_shown and c.screen and not other_on(c.workspace, w.address) then
		back_from_game(c.screen)
	end
end)

return M
