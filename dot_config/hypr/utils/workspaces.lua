-- Dez workspaces por tela (ideia do Omarchy, monitor-workspaces.lua, simplificada
-- para as telas fixas deste PC).
--
-- Cada tela configurada em variables.lua (screens) ganha um bloco de 10, na
-- ordem de screens.order. O bloco não muda quando a tela desliga:
--   sem o QHD no variables.lua   vertical 1–10, TV 11–20
--   com o QHD no variables.lua   QHD 1–10, vertical 11–20, TV 21–30
-- A barra mostra 1–10 em todas (o nome do workspace é o número da tecla); os
-- primeiros (persistent_workspaces no variables.lua, 1–5) aparecem sempre,
-- mesmo vazios.
-- O SUPER+número vai ao número da tela em foco. As janelas abrem no workspace
-- atual; só os jogos têm número, o 10 da tela (hyprland/games/placement.lua).
--
-- Quando uma tela desliga (a TV pelo SUPER+ALT+O), o Hyprland passa os
-- workspaces dela para outra tela. Os que têm janelas ganham os próximos
-- números livres dessa tela, depois dos que ela já usa (o 3 da TV vira o 6 do
-- QHD), e voltam ao número antigo quando ela religa (Omarchy, merge e restore).
-- Sem número livre, ficam como "TV 3" e voltam do mesmo jeito. Quando o bloco de uma
-- tela muda (o QHD chegou e o vertical passou de 1–10 a 11–20), os workspaces
-- dela mudam de número junto, com as janelas.
-- Fixo pela configuração, e não pelas telas ligadas: o vertical pisca ao sair
-- do repouso, e um bloco que dependesse disso trocaria a TV de lugar no meio.
local F = require("utils.functions")
local vars = require("variables")
local screens = vars.screens

local W = {}

local SLOTS = 10

-- O slot de cada tela que é só dos jogos (hyprland/games/placement.lua, SUPER+0).
-- Os launchers (Big Picture, ES-DE, gamescope) não ficam nele
-- (hyprland/games/placement.lua)
W.GAMES_SLOT = 10

-- A tela em pé: no scrolling, a fita dela rola para baixo, com cada janela na
-- largura toda e duas empilhadas (como o niri-stack-to-n faz no niri). O
-- Hyprland 0.57 só aceita a direção por workspace (layout_opts), não o
-- column_width, que continua o mesmo do general.lua, agora na altura
W.SCROLL_DOWN_SCREEN = "vertical"

---@class WorkspaceBlock
---@field key string a chave da tela em variables.lua (screens), ou o nome da conexão
---@field base integer o id antes do primeiro (0, 10, 20...)
---@field monitor HL.Monitor|nil nil se a tela está desligada

--- Posição de um id no bloco dele (o 13 é o slot 3). Também para a chave dos
--- layouts salvos (utils/layouts.lua)
---@param id integer
---@return integer
function W.slot_of(id)
	return (id - 1) % SLOTS + 1
end
local slot_of = W.slot_of

--- Workspace normal: nem especial, nem com id negativo (os nomeados)
---@param ws? HL.Workspace
---@return boolean
local function is_regular(ws)
	return ws ~= nil and ws.id ~= nil and ws.id > 0 and not ws.special
end

-- Telas configuradas em variables.lua, na ordem de screens.order: { key, name }.
-- screens também guarda tabelas (order, labels): só o nome da conexão conta.
-- A lista é da configuração e só muda num reload.
local configured = {} ---@type { key: string, name: string }[]
for _, key in ipairs(screens.order) do
	local name = screens[key]
	if type(name) == "string" then
		table.insert(configured, { key = key, name = name })
	end
end

-- O nome é o número da tecla em qualquer bloco (o 13 se chama "3"). Cada id
-- fica ligado à tela do bloco, e o primeiro é o que ela mostra ao ligar (sem
-- isto, a TV ligava num número livre qualquer, como o 3)
for i, screen in ipairs(configured) do
	local base = (i - 1) * SLOTS
	for slot = 1, SLOTS do
		hl.workspace_rule({
			workspace = tostring(base + slot),
			default_name = tostring(slot),
			monitor = screen.name,
			default = slot == 1 or nil,
			-- os primeiros existem sempre, mesmo vazios, e por isso aparecem
			-- na barra (Omarchy, ml4w, KoolDots: 1–5; jinra, por regra)
			persistent = slot <= vars.persistent_workspaces or nil,
			-- só vale quando o workspace está em scrolling (utils/layouts.lua)
			layout_opts = screen.key == W.SCROLL_DOWN_SCREEN and { direction = "down" } or nil,
		})
	end
end
-- blocos de uma tela extra (um projetor) com as configuradas ligadas: só o
-- nome. Na VM, sem nenhuma configurada ligada, a tela de fora usa o 1–10
for id = #configured * SLOTS + 1, (#configured + 2) * SLOTS do
	hl.workspace_rule({ workspace = tostring(id), default_name = tostring(slot_of(id)) })
end

-- ===== Blocos =====

--- Um bloco por tela configurada, ligada ou não. Uma tela fora da lista (a VM,
--- um projetor) ganha o bloco seguinte, na ordem em que o Hyprland lista as
--- telas; se nenhuma configurada estiver ligada (a VM), começa do 1.
---@return WorkspaceBlock[]
function W.blocks()
	local monitors = hl.get_monitors() or {}
	local on = {} ---@type table<string, HL.Monitor>
	for _, m in ipairs(monitors) do
		on[m.name] = m
	end

	local list, known, any_on = {}, {}, false
	for _, screen in ipairs(configured) do
		known[screen.name] = true
		table.insert(list, { key = screen.key, base = #list * SLOTS, monitor = on[screen.name] })
		any_on = any_on or on[screen.name] ~= nil
	end
	local next_base = any_on and #list * SLOTS or 0
	for _, m in ipairs(monitors) do
		if not known[m.name] then
			table.insert(list, { key = m.name, base = next_base, monitor = m })
			next_base = next_base + SLOTS
		end
	end
	return list
end

--- Telas ligadas, na ordem dos blocos
---@param list WorkspaceBlock[]
---@return WorkspaceBlock[]
local function active_blocks(list)
	local out = {}
	for _, block in ipairs(list) do
		if block.monitor then
			table.insert(out, block)
		end
	end
	return out
end

--- Id do slot (1–10) na tela m. list: os blocos já calculados (W.blocks), para
--- quem já os tem não calcular de novo
---@param slot integer
---@param m? HL.Monitor
---@param list? WorkspaceBlock[]
---@return integer
function W.id(slot, m, list)
	if not m then
		return slot
	end
	for _, block in ipairs(list or W.blocks()) do
		if block.monitor and block.monitor.name == m.name then
			return block.base + slot
		end
	end
	return slot
end

--- Bloco de um id (o 13 é do bloco que começa no 10), ou nil se é de sobra.
--- Sem nenhuma tela configurada ligada (a VM), a tela de fora divide a base 0
--- com o monitor desligado: vale a ligada, senão o 3 dela viraria "Vertical 3"
---@param id integer
---@param list WorkspaceBlock[]
---@return WorkspaceBlock?
local function block_of(id, list)
	local base = id - slot_of(id)
	local found
	for _, block in ipairs(list) do
		if block.base == base then
			if block.monitor then
				return block
			end
			found = found or block
		end
	end
	return found
end

--- Se o scrolling do id rola para baixo (o bloco da tela em pé). Usado pelo
--- utils/layouts.lua para medir a fita no eixo certo
---@param id integer
---@return boolean
function W.scrolls_down(id)
	local block = block_of(id, W.blocks())
	return block ~= nil and block.key == W.SCROLL_DOWN_SCREEN
end

--- Tela dona de um id, ou nil se o bloco é de uma tela desligada
---@param id integer
---@param list WorkspaceBlock[]
---@return HL.Monitor?
local function owner(id, list)
	local block = block_of(id, list)
	return block and block.monitor
end

-- ===== Estado: bloco de cada tela na última passada =====
-- Num arquivo, porque o reload da config zera o Lua. Uma linha por tela
-- configurada: "<chave> <primeiro id>". Serve para saber quando o bloco de uma
-- tela mudou (o QHD entrou no variables.lua).
local STATE_FILE = F.runtime_file("hypr-workspace-blocks")

---@return table<string, integer>
local function load_state()
	local state = {}
	local file = io.open(STATE_FILE, "r")
	if file then
		for line in file:lines() do
			local key, base = line:match("^(%S+) (%d+)$")
			if key then
				state[key] = tonumber(base)
			end
		end
		file:close()
	end
	return state
end

---@param state table<string, integer>
local function save_state(state)
	local file = io.open(STATE_FILE, "w")
	if not file then
		return
	end
	for key, base in pairs(state) do
		file:write(key .. " " .. base .. "\n")
	end
	file:close()
end

-- ===== Estado: workspaces de uma tela desligada que ganharam outro número =====
-- Também num arquivo. Uma linha por workspace: "<id atual> <id antigo> <chave
-- da tela de origem>". Uma sessão nova começa sem nenhum (hyprland.start)
local MERGED_FILE = F.runtime_file("hypr-workspace-merged")

---@alias MergedOrigin { id: integer, key: string }

---@return table<integer, MergedOrigin>
local function load_merged()
	local merged = {}
	local file = io.open(MERGED_FILE, "r")
	if file then
		for line in file:lines() do
			local id, old, key = line:match("^(%d+) (%d+) (%S+)$")
			if id then
				merged[tonumber(id)] = { id = tonumber(old), key = key }
			end
		end
		file:close()
	end
	return merged
end

---@param merged table<integer, MergedOrigin>
local function save_merged(merged)
	local file = io.open(MERGED_FILE, "w")
	if not file then
		return
	end
	for id, origin in pairs(merged) do
		file:write(id .. " " .. origin.id .. " " .. origin.key .. "\n")
	end
	file:close()
end

--- Esquece o workspace de um id: ele não é mais o que veio da outra tela (um
--- novo foi criado ali, ou as janelas trocaram de lugar)
---@param ids integer[]
local function forget_merged(ids)
	local merged = load_merged()
	local changed = false
	for _, id in ipairs(ids) do
		if merged[id] then
			merged[id] = nil
			changed = true
		end
	end
	if changed then
		save_merged(merged)
	end
end

--- Rótulo da tela dona de um id ("TV"), para o nome na barra
---@param id integer
---@param list WorkspaceBlock[]
---@return string?
local function origin_label(id, list)
	local block = block_of(id, list)
	return block and ((screens.labels and screens.labels[block.key]) or block.key)
end

-- ===== Ações =====

--- Quantos workspaces normais estão na tela
---@param monitor_name string
---@return integer
local function count_on(monitor_name)
	local n = 0
	for _, ws in ipairs(hl.get_workspaces() or {}) do
		if is_regular(ws) and ws.monitor and ws.monitor.name == monitor_name then
			n = n + 1
		end
	end
	return n
end

--- Muda o número de um workspace, com as janelas (do 3 para o 13)
---@param from integer
---@param to integer
local function renumber(from, to)
	if from == to or not hl.get_workspace(from) then
		return
	end
	if not hl.get_workspace(to) then
		hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(from), id = to }))
		return
	end
	-- o destino já existe: move janela por janela
	for _, w in ipairs(hl.get_workspace_windows(tostring(from)) or {}) do
		hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(to), follow = false }))
	end
end

--- Bloco da tela ligada m
---@param m HL.Monitor
---@param list WorkspaceBlock[]
---@return WorkspaceBlock?
local function block_on(m, list)
	for _, block in ipairs(list) do
		if block.monitor and block.monitor.name == m.name then
			return block
		end
	end
	return nil
end

--- Número livre no bloco para um workspace que chega de uma tela desligada: o
--- seguinte ao maior em uso (Omarchy, append_slot), ou o primeiro livre, se o
--- último já está em uso. O slot dos jogos (o 10) fica de fora, a não ser para o
--- 10 da outra tela, se estiver livre. nil se não há vaga
---@param base integer o id antes do primeiro do bloco
---@param slot integer o slot do workspace na tela de origem
---@return integer?
local function free_slot(base, slot)
	local last = base + W.GAMES_SLOT
	if slot == W.GAMES_SLOT then
		return not hl.get_workspace(last) and last or nil
	end
	local highest = base
	for _, ws in ipairs(hl.get_workspaces() or {}) do
		if is_regular(ws) and ws.id > highest and ws.id < last then
			highest = ws.id
		end
	end
	if highest < last - 1 then
		return highest + 1
	end
	for id = base + 1, last - 1 do
		if not hl.get_workspace(id) then
			return id
		end
	end
	return nil
end

--- Workspaces com janelas de uma tela desligada passam para o bloco da tela em
--- que o Hyprland os pôs, guardando de onde vieram (Omarchy, merge). Vazio não:
--- some sozinho
---@param list WorkspaceBlock[]
local function merge(list)
	local merged = load_merged()
	local guests = {} ---@type HL.Workspace[]
	for _, ws in ipairs(hl.get_workspaces() or {}) do
		local from = is_regular(ws) and ws.windows > 0 and block_of(ws.id, list)
		if from and not from.monitor and ws.monitor then
			table.insert(guests, ws)
		end
	end
	table.sort(guests, function(a, b)
		return a.id < b.id
	end)
	local changed = false
	for _, ws in ipairs(guests) do
		local here = block_on(ws.monitor, list)
		local to = here and free_slot(here.base, slot_of(ws.id))
		if to then
			-- o is_regular e o from da lista garantem o id e o bloco de origem
			local old = ws.id --[[@as integer]]
			local origin = block_of(old, list) --[[@as WorkspaceBlock]]
			-- um que já veio de outra tela antes continua lembrando a primeira
			merged[to] = merged[old] or { id = old, key = origin.key }
			merged[old] = nil
			renumber(old, to)
			changed = true
		end
	end
	if changed then
		save_merged(merged)
	end
end

--- Vazio conta como livre: ao religar, a tela já recriou os primeiros
--- (persistent_workspaces), e o renumber leva as janelas até ele
---@param id integer
---@return boolean
local function is_free(id)
	local there = hl.get_workspace(id)
	return not there or there.windows == 0
end

--- Workspaces cuja tela de origem religou voltam ao número antigo, se estiver
--- livre (ou vazio), ou ao primeiro livre do bloco dela fora o slot dos jogos,
--- como no free_slot (Omarchy, restore). A passada que vem depois (place) os
--- leva até ela
---@param list WorkspaceBlock[]
local function restore(list)
	local merged = load_merged()
	local ids = {}
	for id in pairs(merged) do
		table.insert(ids, id)
	end
	table.sort(ids)
	local changed = false
	for _, id in ipairs(ids) do
		local origin = merged[id]
		local home
		for _, block in ipairs(list) do
			if block.key == origin.key then
				home = block
			end
		end
		local ws = hl.get_workspace(id)
		if not is_regular(ws) then
			merged[id] = nil -- fechou enquanto estava fora
			changed = true
		elseif home and home.monitor then
			merged[id] = nil
			changed = true
			local to = origin.id ---@type integer?
			if not is_free(origin.id) then
				to = nil
				for slot = 1, W.GAMES_SLOT - 1 do
					if is_free(home.base + slot) then
						to = home.base + slot
						break
					end
				end
			end
			if to then
				renumber(id, to)
			end
		end
	end
	if changed then
		save_merged(merged)
	end
end

--- Mostra na tela o primeiro workspace do bloco dela, criando-o se preciso, sem
--- tirar o foco de outra tela (HL.Monitor.set_workspace; LuaMonitor.cpp do
--- Hyprland 0.57). false se a tela não tem bloco
---@param m HL.Monitor
---@param list WorkspaceBlock[]
---@return boolean
local function show_home(m, list)
	for _, block in ipairs(list) do
		if block.monitor and block.monitor.name == m.name then
			m:set_workspace(tostring(block.base + 1))
			return true
		end
	end
	return false
end

--- Leva o workspace à tela dona e acerta o nome na barra
---@param id integer
---@param list WorkspaceBlock[]
local function place(id, list)
	local ws = hl.get_workspace(id)
	if not ws then
		return
	end
	local m = owner(id, list)
	local name = tostring(slot_of(id))
	if not m then
		local from = origin_label(id, list)
		if from then
			-- tela desligada: fica onde o Hyprland o pôs, com o nome da tela de origem
			name = from .. " " .. name
		end
	end
	if ws.name ~= name then
		hl.dispatch(hl.dsp.workspace.rename({ workspace = tostring(id), name = name }))
	end
	if not (m and ws.monitor) or ws.monitor.name == m.name then
		return
	end
	-- o único workspace de uma tela: antes de levá-lo, ela passa a mostrar o
	-- primeiro dela (Omarchy, own_views). Levado direto, o Hyprland criaria
	-- outro nela, com um número livre qualquer, que seria movido de novo, em loop
	-- (a tela pisca). Antes ele ficava preso ali, e o r~10 daquela tela dava 21
	if count_on(ws.monitor.name) <= 1 and not show_home(ws.monitor, list) then
		return
	end
	hl.dispatch(hl.dsp.workspace.move({ workspace = tostring(id), monitor = m.name }))
end

function W.reconcile()
	local list = W.blocks()
	if #active_blocks(list) == 0 then
		return
	end
	local old = load_state()
	-- só as telas configuradas (os primeiros blocos, na mesma ordem): o bloco de
	-- uma tela de fora muda quando outra sai ou quando as configuradas desligam
	-- (o vertical pisca), e renumerar os workspaces dela juntaria as janelas com as
	-- do workspace que já ocupa o número novo
	local new = {}
	for i, screen in ipairs(configured) do
		new[screen.key] = list[i].base
	end

	-- telas cujo bloco mudou (o QHD entrou no variables.lua): os workspaces delas
	-- mudam de número. Primeiro quem sobe, do bloco mais alto para o mais baixo;
	-- depois quem desce, do mais baixo para o mais alto. Assim ninguém cai num
	-- id ainda ocupado.
	local shifts = {}
	for key, base in pairs(new) do
		if old[key] and old[key] ~= base then
			table.insert(shifts, { from = old[key], to = base, up = base > old[key] })
		end
	end
	table.sort(shifts, function(a, b)
		if a.up ~= b.up then
			return a.up
		end
		if a.up then
			return a.from > b.from
		end
		return a.from < b.from
	end)
	for _, shift in ipairs(shifts) do
		for i = 1, SLOTS do
			local slot = shift.up and (SLOTS + 1 - i) or i
			renumber(shift.from + slot, shift.to + slot)
		end
	end
	save_state(new)
	-- os números lembrados eram dos blocos antigos
	if #shifts > 0 then
		os.remove(MERGED_FILE)
	end

	-- antes do place: ele leva quem voltou para a tela dele e acerta os nomes
	restore(list)
	merge(list)

	for _, ws in ipairs(hl.get_workspaces() or {}) do
		if is_regular(ws) then
			place(ws.id, list)
		end
	end
end

-- ===== Ações dos atalhos (hyprland/keybinds.lua) =====

--- Próxima tela ligada, em ciclo (SUPER+ALT+número)
---@param m? HL.Monitor
---@param list WorkspaceBlock[]
---@return HL.Monitor?
local function next_screen(m, list)
	local on = active_blocks(list)
	for i, block in ipairs(on) do
		if m and block.monitor.name == m.name then
			return on[i % #on + 1].monitor
		end
	end
	return on[1] and on[1].monitor
end

--- A tela depois da em foco, na mesma ordem do SUPER+ALT+número e do
--- SUPER+CTRL+O (SUPER+O, SUPER+CTRL+SHIFT+O). O "+1" do Hyprland segue a ordem
--- de conexão (MonitorQueryCore.cpp do Hyprland 0.57), que muda quando a TV
--- religa; com três telas, os atalhos iriam para telas diferentes
---@return HL.Monitor?
function W.next_screen()
	return next_screen(hl.get_active_monitor(), W.blocks())
end

--- Vai ao slot na tela em foco, ou na próxima tela (on_other = true)
---@param slot integer
---@param on_other? boolean
function W.focus(slot, on_other)
	local list = W.blocks()
	local m = hl.get_active_monitor()
	if on_other then
		m = next_screen(m, list)
	end
	local id = W.id(slot, m, list)
	if not hl.get_workspace(id) and m and not m.focused then
		hl.dispatch(hl.dsp.focus({ monitor = m.name }))
	end
	hl.dispatch(hl.dsp.focus({ workspace = tostring(id) }))
	place(id, list)
end

--- Move a janela ativa para o slot na tela em foco
---@param slot integer
---@param follow boolean
function W.move(slot, follow)
	local list = W.blocks()
	local id = W.id(slot, hl.get_active_monitor(), list)
	hl.dispatch(hl.dsp.window.move({ workspace = tostring(id), follow = follow }))
	place(id, list)
end

--- Move a janela ativa para o slot vizinho (delta = 1 ou -1) da tela em foco,
--- em ciclo (do 10 vai ao 1). O "+1" do Hyprland é o número absoluto: do 10 do
--- monitor iria ao 11, que é da TV.
---@param delta integer
---@param follow boolean
function W.move_by(delta, follow)
	local ws = hl.get_active_workspace()
	local slot = ws and is_regular(ws) and slot_of(ws.id) or 1
	W.move((slot - 1 + delta) % SLOTS + 1, follow)
end

--- Leva o workspace em foco para o mesmo número na próxima tela (SUPER+CTRL+O)
--- ou na tela de uma direção (SUPER+SHIFT+ALT+hjkl, W.move_to_direction), e
--- você vai junto: o 3 do monitor vira o 3 da TV (id 13). Se o 3 da TV
--- já tem janelas, as dos dois trocam de lugar. O workspace.move do Hyprland
--- levaria o id 3 para a TV: lá ficariam dois "3", o SUPER+3 iria ao outro, e
--- a próxima passada (place) o traria de volta ao monitor, que é o dono.
--- Com um especial aberto, nada acontece: o hl.get_active_workspace devolve o
--- normal escondido embaixo dele (LuaBindingsQuery.cpp do 0.57), e seria ele
--- que mudaria de tela, como no SUPER+\ (utils/layouts.lua)
---@param target? HL.Monitor a tela de destino; sem ela, a próxima na ordem
function W.move_to_other(target)
	if hl.get_active_special_workspace() then
		return
	end
	local ws = hl.get_active_workspace()
	local from = ws and ws.id
	if not (from and is_regular(ws)) then
		return
	end
	local list = W.blocks()
	target = target or next_screen(hl.get_active_monitor(), list)
	if not target then
		return
	end
	local to = W.id(slot_of(from), target, list)
	if from ~= to then
		-- as janelas trocam de lugar: nenhum dos dois é mais o que veio de outra tela
		forget_merged({ from, to })
		-- as duas listas antes de mover qualquer janela
		local going, coming = {}, {}
		for _, w in ipairs(hl.get_windows() or {}) do
			local id = w.workspace and w.workspace.id
			if id == from then
				table.insert(going, F.selector(w))
			elseif id == to then
				table.insert(coming, F.selector(w))
			end
		end
		for _, sel in ipairs(going) do
			hl.dispatch(hl.dsp.window.move({ window = sel, workspace = tostring(to), follow = false }))
		end
		for _, sel in ipairs(coming) do
			hl.dispatch(hl.dsp.window.move({ window = sel, workspace = tostring(from), follow = false }))
		end
	end
	-- from == to: o id já era da outra tela (um workspace fora do lugar), e
	-- o place só o devolve a ela
	hl.dispatch(hl.dsp.focus({ workspace = tostring(to) }))
	place(to, list)
	place(from, list)
end

--- A tela na direção ("l", "r", "u", "d") da tela em foco, como o
--- hl.get_monitor do Omarchy (monitor-workspaces.lua). nil se não há tela lá:
--- o Hyprland mostraria um erro na tela ao mover para o nada
---@param dir string
---@return HL.Monitor?
local function screen_at(dir)
	local m = hl.get_monitor(dir)
	local active = hl.get_active_monitor()
	if m and not (active and m.name == active.name) then
		return m
	end
	return nil
end

--- Workspace em foco para a tela da direção, no mesmo número
--- (SUPER+SHIFT+ALT+hjkl; Omarchy, o.workspaces.move_to_monitor)
---@param dir string
function W.move_to_direction(dir)
	local m = screen_at(dir)
	if m then
		W.move_to_other(m)
	end
end

--- Janela em foco para o workspace que a tela da direção mostra, e o foco vai
--- junto (SUPER+CTRL+SHIFT+hjkl; Omarchy, o.workspaces.move_window_to_monitor)
---@param dir string
function W.move_window_to_direction(dir)
	local m = screen_at(dir)
	if m then
		hl.dispatch(hl.dsp.window.move({ monitor = m.name }))
	end
end

---@alias ScreenRole "tv"|"monitor"|"here"

--- A tela é a TV (screens.tv no variables.lua)?
---@param m HL.Monitor
---@return boolean
local function is_tv(m)
	return m.name == screens.tv
end

--- Tela de um papel, para os scripts (steam-bigpicture):
---   "tv"       a TV (precisa estar ligada)
---   "monitor"  a tela em foco, se não for a TV; senão a primeira ligada que
---              não é a TV; com só a TV ligada, a TV
---   "here"     a tela em foco
---@param role ScreenRole
---@return HL.Monitor?
function W.target(role)
	local active = hl.get_active_monitor()
	if role == "here" then
		return active
	end
	if role == "tv" then
		for _, block in ipairs(active_blocks(W.blocks())) do
			if is_tv(block.monitor) then
				return block.monitor
			end
		end
		return nil
	end
	if active and not is_tv(active) then
		return active
	end
	for _, block in ipairs(active_blocks(W.blocks())) do
		if not is_tv(block.monitor) then
			return block.monitor
		end
	end
	return active
end

--- Foco na tela de um papel, no workspace que ela mostra; com slot, nesse
--- número dela: hyprctl eval 'require("utils.workspaces").go("tv")'
---@param role ScreenRole
---@param slot? integer
function W.go(role, slot)
	local m = W.target(role)
	if not m then
		return
	end
	if not m.focused then
		hl.dispatch(hl.dsp.focus({ monitor = m.name }))
	end
	if slot then
		local list = W.blocks()
		local id = W.id(slot, m, list)
		hl.dispatch(hl.dsp.focus({ workspace = tostring(id) }))
		place(id, list)
	end
end

-- ===== Eventos =====
-- Mexer em monitores dentro do evento pode travar o Hyprland: as passadas dos
-- eventos de tela e de workspace rodam logo depois dele (F.later). O reload é a
-- exceção (abaixo)

hl.on("hyprland.start", function()
	-- sessão nova: o estado de uma sessão anterior não vale
	os.remove(STATE_FILE)
	os.remove(MERGED_FILE)
	F.later(W.reconcile)
end)
-- direto, como no Omarchy: o timer aqui derruba o "Hyprland --verify-config"
hl.on("config.reloaded", function()
	W.reconcile()
end)
-- Uma passada quando uma tela chega ou sai: ligar ou desligar a TV pela regra
-- (SUPER+ALT+O, hyprland/monitors.lua) também emite os dois (onConnect e
-- onDisconnect, MonitorRuleManager.cpp do Hyprland 0.57). O monitor.added só
-- vem com o monitor pronto (doc de eventos Lua). Sem o layout_changed (Omarchy):
-- ele sai duas ou três vezes por troca de tela (visto num Hyprland aninhado,
-- 2026-12-02), e quando o vertical pisca ao sair do repouso, a passada dele
-- podia rodar antes de ele voltar, com os workspaces todos na TV.
for _, event in ipairs({ "monitor.added", "monitor.removed" }) do
	hl.on(event, function()
		F.later(W.reconcile)
	end)
end
-- workspace novo (aberto por regra de app ou atalho) vai para a tela dona
hl.on("workspace.created", function(ws)
	if is_regular(ws) then
		local id = ws.id
		-- um workspace novo num número lembrado: o que veio de outra tela já fechou
		forget_merged({ id })
		F.later(function()
			place(id, W.blocks())
		end)
	end
end)

return W
