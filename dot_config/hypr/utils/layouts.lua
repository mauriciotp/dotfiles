-- Layout por workspace: o SUPER+\ (hyprland/keybinds.lua) alterna o workspace
-- em foco entre o dwindle (o padrão, que divide o espaço ao meio a cada
-- janela) e o scrolling (colunas lado a lado com largura própria; as que não
-- cabem ficam fora da tela e o foco desliza até elas). Para estudo: PDF,
-- notas e navegador lado a lado, sem espremer nenhum.
--
-- A escolha fica salva em $XDG_STATE_HOME/hypr/workspace-layouts e volta a
-- cada carga da config, inclusive depois de reiniciar. A chave é a tela e o
-- slot ("monitor:3"), e não o id: o id muda se o bloco da tela mudar
-- (utils/workspaces.lua). Só os workspaces em scrolling são gravados.
--
-- Adaptado do Omarchy (bin/omarchy-hyprland-workspace-layout-toggle e
-- default/hypr/workspace-modes.lua), sem o modo flutuante.
local F = require("utils.functions")
local W = require("utils.workspaces")

local L = {}

local SLOTS = 10
local STATE_DIR = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/hypr"
local STATE_FILE = STATE_DIR .. "/workspace-layouts"

--- "monitor:3" de um id de workspace normal, ou nil se o bloco não é conhecido
---@param id integer
---@return string?
local function key_of(id)
	local slot = (id - 1) % SLOTS + 1
	local base = id - slot
	for _, block in ipairs(W.blocks()) do
		if block.base == base then
			return block.key .. ":" .. slot
		end
	end
	return nil
end

--- Id de uma chave "monitor:3", ou nil se a tela saiu do variables.lua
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

--- O workspace em foco: o especial aberto na tela em foco (ele fica por cima e
--- tem o foco), senão o normal. O hl.get_active_workspace devolve sempre o
--- normal, mesmo com um especial aberto (LuaBindingsQuery.cpp do 0.57)
---@return HL.Workspace?
local function focused_workspace()
	return hl.get_active_special_workspace() or hl.get_active_workspace()
end

--- Alterna o workspace em foco entre dwindle e scrolling e grava a escolha.
--- Especiais e nomeados ficam de fora (o id deles é negativo): com um especial
--- aberto, nada acontece, em vez de alternar o workspace de baixo.
function L.toggle()
	local ws = focused_workspace()
	if not ws or not ws.id or ws.id <= 0 or ws.special then
		return
	end
	local key = key_of(ws.id)
	if not key then
		return
	end
	local layout = ws.tiled_layout == "scrolling" and "dwindle" or "scrolling"
	hl.workspace_rule({ workspace = tostring(ws.id), layout = layout })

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
		local ws = focused_workspace()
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

-- na carga da config, devolve o scrolling aos workspaces salvos
for key, layout in pairs(load()) do
	local id = id_of(key)
	if id and layout == "scrolling" then
		hl.workspace_rule({ workspace = tostring(id), layout = layout })
	end
end

return L
