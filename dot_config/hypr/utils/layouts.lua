-- Layout por workspace: o SUPER+\ (hyprland/keybinds.lua) alterna o workspace
-- em foco entre o dwindle (o padrão, que divide o espaço ao meio a cada
-- janela) e o scrolling (colunas lado a lado com largura própria; as que não
-- cabem ficam fora da tela e o foco desliza até elas). Para estudo: PDF,
-- notas e navegador lado a lado, sem espremer nenhum.
--
-- A escolha fica salva em $XDG_STATE_HOME/hypr/workspace-layouts e volta a
-- cada carga da config, inclusive depois de reiniciar. A chave é a tela e o
-- slot ("qhd:3"), e não o id: o id muda se o bloco da tela mudar
-- (utils/workspaces.lua). Só os workspaces em scrolling são gravados.
--
-- Adaptado do Omarchy (bin/omarchy-hyprland-workspace-layout-toggle e
-- default/hypr/workspace-modes.lua), sem o modo flutuante.
local F = require("utils.functions")
local W = require("utils.workspaces")

local L = {}

local STATE_DIR = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/hypr"
local STATE_FILE = STATE_DIR .. "/workspace-layouts"

--- "qhd:3" de um id de workspace normal, ou nil se o bloco não é conhecido
---@param id integer
---@return string?
local function key_of(id)
	local slot = W.slot_of(id)
	local base = id - slot
	for _, block in ipairs(W.blocks()) do
		if block.base == base then
			return block.key .. ":" .. slot
		end
	end
	return nil
end

--- Id de uma chave "qhd:3", ou nil se a tela saiu do variables.lua
---@param key string
---@return integer?
local function id_of(key)
	local screen, slot = key:match("^(.+):(%d+)$")
	if not screen then
		return nil
	end
	for _, block in ipairs(W.blocks()) do
		if block.key == screen then
			return block.base + tonumber(slot)
		end
	end
	return nil
end

---@return table<string, string> chave → layout
local function load()
	local saved = {}
	local file = io.open(STATE_FILE, "r")
	if file then
		for line in file:lines() do
			local key, layout = line:match("^(%S+) (%S+)$")
			if key then
				saved[key] = layout
			end
		end
		file:close()
	end
	return saved
end

---@param saved table<string, string>
local function save(saved)
	-- a pasta só falta na primeira vez: o mkdir (que abre um shell, dentro do
	-- atalho) fica para quando o arquivo não abre
	local file = io.open(STATE_FILE, "w")
	if not file then
		os.execute("mkdir -p '" .. STATE_DIR .. "'")
		file = io.open(STATE_FILE, "w")
	end
	if not file then
		return
	end
	for key, layout in pairs(saved) do
		file:write(key .. " " .. layout .. "\n")
	end
	file:close()
end

-- Largura das colunas no scrolling: 0.49 (column_width, no general.lua) deixa à
-- mostra uma faixa da próxima, mas com só duas colunas essa sobra vira margem
-- dos dois lados. Com duas, elas passam para 0.5 e enchem a tela; com três ou
-- mais, voltam a 0.49 (ideia do alexhulbert/SeaGlass).
local PAIR_WIDTH = 0.5

---@param a number
---@param b number
---@return boolean
local function same_width(a, b)
	return math.abs(a - b) < 0.001
end

--- Acerta a largura das colunas do workspace em foco. As mensagens do layout só
--- agem nele, e só com uma janela lado a lado em foco.
--- Uma coluna com outra largura foi ajustada à mão (SUPER+Y, SUPER+; e
--- SUPER+'): aí nenhuma muda.
local function fit_columns()
	local ws = F.focused_workspace()
	local active = hl.get_active_window()
	if not ws or ws.tiled_layout ~= "scrolling" or not active or active.floating then
		return
	end
	local default = hl.get_config("scrolling.column_width")
	local widths, count = {}, 0
	for _, w in ipairs(hl.get_workspace_windows(ws) or {}) do
		-- o index falta numa coluna sendo desmontada (LuaWindow.cpp do 0.57)
		local column = not w.floating and w.layout and w.layout.column
		if column and column.index and not widths[column.index] then
			widths[column.index] = column.width
			count = count + 1
		end
	end
	if count < 2 then
		return
	end
	local target = count == 2 and PAIR_WIDTH or default
	local changed = false
	for _, width in pairs(widths) do
		if not same_width(width, default) and not same_width(width, PAIR_WIDTH) then
			return
		end
		changed = changed or not same_width(width, target)
	end
	if not changed then
		return
	end
	-- o fit all divide a tela por igual (0.5 cada, com duas) e leva a fita ao
	-- começo. O colresize sozinho não acerta a posição da fita, e as janelas
	-- ficavam deslocadas
	hl.dispatch(hl.dsp.layout("fit all"))
	if count > 2 then
		hl.dispatch(hl.dsp.layout("colresize all " .. target))
		hl.dispatch(hl.dsp.layout("fit_into_view")) -- a coluna em foco
	end
end

--- Alterna o workspace em foco entre dwindle e scrolling e grava a escolha.
--- Especiais e nomeados ficam de fora (o id deles é negativo): com um especial
--- aberto, nada acontece, em vez de alternar o workspace de baixo.
function L.toggle()
	local ws = F.focused_workspace()
	if not ws or not ws.id or ws.id <= 0 or ws.special then
		return
	end
	local key = key_of(ws.id)
	if not key then
		return
	end
	local layout = ws.tiled_layout == "scrolling" and "dwindle" or "scrolling"
	hl.workspace_rule({ workspace = tostring(ws.id), layout = layout })
	F.later(fit_columns)

	local saved = load()
	saved[key] = layout == "scrolling" and layout or nil
	save(saved)

	hl.exec_cmd("notify-send -a Hyprland -i view-grid-symbolic -t 1500 'Workspace layout: " .. layout .. "'")
end

--- Ação de um atalho de divisão que entende o layout do workspace em foco:
---   scrolling                  manda scrolling_msg (largura da coluna)
---   dwindle com 2+ lado a lado manda dwindle_msg (como antes)
---   dwindle com 1 janela, ou   nada: o Hyprland avisaria com erro ("cannot
---   janela em foco flutuante   alter split ratio on no / single node")
---@param dwindle_msg string
---@param scrolling_msg string
---@return function
function L.split(dwindle_msg, scrolling_msg)
	return function()
		local ws = F.focused_workspace()
		if not ws then
			return
		end
		if ws.tiled_layout == "scrolling" then
			hl.dispatch(hl.dsp.layout(scrolling_msg))
			return
		end
		local active = hl.get_active_window()
		if not active or active.floating then
			return
		end
		if F.tiled_count(ws) >= 2 then
			hl.dispatch(hl.dsp.layout(dwindle_msg))
		end
	end
end

-- Posição de cada janela no eixo da fita (x, ou y na tela em pé) antes de ir
-- para tela cheia ou maximizada no scrolling, pelo endereço
local before_fullscreen = {} ---@type table<string, number>

--- Posição da janela no eixo em que a fita anda: o y no vertical, onde ela rola
--- para baixo (W.scrolls_down), o x nas outras telas
---@param w HL.Window
---@param down boolean
---@return number
local function tape_pos(w, down)
	return down and w.at.y or w.at.x
end

--- Tela cheia ou maximizar (SUPER+F, SUPER+ALT+F) que devolve a fita do
--- scrolling ao lugar. Ao maximizar a coluna da direita, a fita anda até ela;
--- ao voltar, ficava ali: a coluna em foco na borda esquerda e a da esquerda
--- fora da tela. Por isso guarda a posição da janela ao entrar e, ao sair, move
--- a fita (layoutmsg move) até a janela voltar ao mesmo lugar. No vertical, a
--- fita rola para baixo e a conta é no y. No dwindle, só alterna.
---@param mode string "fullscreen" ou "maximized"
---@return function
function L.fullscreen(mode)
	return function()
		local w = hl.get_active_window()
		local ws = F.focused_workspace()
		local scrolling = w and not w.floating and ws and ws.tiled_layout == "scrolling"
		local entering = w and (w.fullscreen or 0) == 0
		local down = scrolling and ws and W.scrolls_down(ws.id) or false
		if w and scrolling and entering then
			before_fullscreen[w.address] = tape_pos(w, down)
		end
		hl.dispatch(hl.dsp.window.fullscreen({ mode = mode, action = "toggle" }))
		local pos = w and before_fullscreen[w.address]
		if not w or not scrolling or entering or not pos then
			return
		end
		local address = w.address
		before_fullscreen[address] = nil
		-- depois do dispatch (F.later): antes, a janela ainda está na tela toda.
		-- O at já é o destino, mesmo com a animação em curso
		F.later(function()
			local now = hl.get_active_window()
			if not now or now.address ~= address or (now.fullscreen or 0) ~= 0 then
				return
			end
			-- o move anda no eixo da fita: com ela para baixo, é o y
			local delta = math.floor(pos - tape_pos(now, down) + 0.5)
			if delta ~= 0 then
				-- o move também passa o foco para outra coluna (na última, para a
				-- penúltima): o foco volta à janela, que já está toda à vista, e
				-- a fita não anda de novo
				hl.dispatch(hl.dsp.layout("move " .. (delta > 0 and "+" or "") .. delta))
				hl.dispatch(hl.dsp.focus({ window = F.selector(now) }))
			end
		end)
	end
end

-- O número de colunas muda quando uma janela abre, fecha, flutua ou troca de
-- workspace. O window.active pega o que mudou enquanto o foco estava em outro
-- workspace ou numa flutuante. Depois do evento (F.later): dentro dele, o
-- layout ainda não mudou
for _, event in ipairs({
	"window.open",
	"window.destroy",
	"window.update_state",
	"window.move_to_workspace",
	"window.active",
}) do
	hl.on(event, function()
		F.later(fit_columns)
	end)
end

-- na carga da config, devolve o scrolling aos workspaces salvos
for key, layout in pairs(load()) do
	local id = id_of(key)
	if id and layout == "scrolling" then
		hl.workspace_rule({ workspace = tostring(id), layout = layout })
	end
end

return L
