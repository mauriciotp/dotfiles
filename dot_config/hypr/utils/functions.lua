-- Funções comuns aos atalhos (hyprland/keybinds.lua), às regras
-- (hyprland/rules.lua e hyprland/apps/) e aos workspaces (utils/workspaces.lua).
local vars = require("variables")

local F = {}

-- Caminho absoluto dos scripts: o ~/.local/bin só entra no PATH do Hyprland
-- pelo dot_config/uwsm/env, e o Hyprland aberto fora do uwsm não os acharia
F.bin = os.getenv("HOME") .. "/.local/bin/"

--- Arquivo em $XDG_RUNTIME_DIR (estado da sessão, recados para os scripts)
---@param name string
---@return string
function F.runtime_file(name)
	return (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/" .. name
end

---@generic T
---@param list T[]
---@param value T
---@return boolean
local function contains(list, value)
	for _, item in ipairs(list) do
		if item == value then
			return true
		end
	end
	return false
end

-- ===== Janelas e eventos =====

--- Seletor de uma janela para os dispatchers: "address:0x..."
---@param w HL.Window
---@return string
function F.selector(w)
	return "address:" .. w.address
end

--- Ação de atalho que só roda com uma janela em foco
---@param fn fun(w: HL.Window, sel: string)
---@return function
function F.on_active_window(fn)
	return function()
		local w = hl.get_active_window()
		if w then
			fn(w, F.selector(w))
		end
	end
end

--- A janela usada por último entre as da lista que passam no teste. O
--- focus_history_id é a posição no histórico de foco (0 é a janela em foco);
--- quem nunca teve foco fica por último. Usada pela volta ao launcher
--- (hyprland/games/placement.lua) e pelas teclas de mídia do YouTube
--- (hyprland/keybinds.lua)
---@param windows HL.Window[]
---@param pred? fun(w: HL.Window): boolean
---@return HL.Window?
function F.most_recent(windows, pred)
	local best, best_rank
	for _, w in ipairs(windows) do
		if not pred or pred(w) then
			local id = w.focus_history_id
			local rank = (id and id >= 0) and id or math.huge
			if not best or rank < best_rank then
				best, best_rank = w, rank
			end
		end
	end
	return best
end

--- Conteúdo de /proc/<pid>/<arquivo> (comm, environ), ou nil se o processo
--- já saiu. Só para callbacks de abertura de janela de um app (a leitura é
--- rápida, mas fica dentro do limite de tempo do evento)
---@param pid? integer
---@param name string
---@return string?
function F.proc_read(pid, name)
	if not pid or pid <= 0 then
		return nil
	end
	local file = io.open("/proc/" .. pid .. "/" .. name, "rb")
	if not file then
		return nil
	end
	local content = file:read("a")
	file:close()
	return content
end

--- O workspace em foco: o especial aberto na tela em foco (ele fica por cima e
--- tem o foco), senão o normal. O hl.get_active_workspace devolve sempre o
--- normal, mesmo com um especial aberto (LuaBindingsQuery.cpp do 0.57)
---@return HL.Workspace?
function F.focused_workspace()
	return hl.get_active_special_workspace() or hl.get_active_workspace()
end

--- Quantas janelas lado a lado há no workspace. As flutuantes não contam: o
--- layout não as divide nem as margens as posicionam (utils/layouts.lua e
--- hyprland/apps/console.lua)
---@param workspace HL.WorkspaceSelector o workspace, ou um seletor ("3", "special:console")
---@return integer
function F.tiled_count(workspace)
	local tiled = 0
	for _, w in ipairs(hl.get_workspace_windows(workspace) or {}) do
		if not w.floating then
			tiled = tiled + 1
		end
	end
	return tiled
end

--- Roda logo depois do evento atual: dentro dele, o Hyprland ainda não aplicou
--- a mudança, e mexer em monitores ali pode travá-lo
---@param fn function
function F.later(fn)
	hl.timer(fn, { type = "oneshot", timeout = 1 })
end

-- Recados dos scripts: um script avisa em que workspace a próxima janela de um
-- tipo deve ficar, e o evento da janela lê o recado uma vez. O hyprctl eval roda
-- no mesmo Lua da config, e o require devolve este mesmo módulo:
--   hyprctl eval "require('utils.functions').hint_set('gamescope', 12, 30)"
-- Recado vencido (o script morreu antes de a janela abrir) não vale. Um reload
-- da config zera os recados.
local hints = {} ---@type table<string, { ws: integer, expires: integer }>

---@param name string o tipo de janela ("bigpicture", "gamescope")
---@param ws integer o workspace
---@param ttl integer prazo em segundos
function F.hint_set(name, ws, ttl)
	hints[name] = { ws = ws, expires = os.time() + ttl }
end

--- O workspace do recado, se ainda no prazo. O recado vale uma vez
---@param name string
---@return integer?
function F.hint_take(name)
	local hint = hints[name]
	hints[name] = nil
	if hint and os.time() <= hint.expires then
		return hint.ws
	end
	return nil
end

-- ===== Atalhos =====

---@alias BindAction HL.Dispatcher|function|string

--- bind(teclas, descrição, ação, flags opcionais)
---@param keys string|string[] um texto ("SUPER + Q") ou uma lista, para a mesma ação em várias teclas
---@param desc string|false obrigatória: a cola do SUPER+F1 (plugin mauriciotp/keybinds) lista todas. false para uma bind interna, fora da cola
---@param action BindAction um dispatcher (hl.dsp...), uma função, ou um texto, que vira comando
---@param flags? table as flags do hl.bind (os stubs da 0.57 não listam o `mouse`, que a wiki documenta)
function F.bind(keys, desc, action, flags)
	if desc == nil then
		error("bind without description: " .. tostring(keys), 2)
	end
	if type(action) == "string" then
		action = hl.dsp.exec_cmd(action)
	end
	local key_list = type(keys) == "table" and keys or { keys } ---@type string[]
	for _, key in ipairs(key_list) do
		-- uma cópia das flags por tecla, para a descrição não vazar entre binds
		local opts = {}
		for k, v in pairs(flags or {}) do
			opts[k] = v
		end
		opts.description = desc or nil
		hl.bind(key, action, opts)
	end
end

--- Abre sempre uma janela nova (dentro do uwsm vira unidade do systemd)
---@param cmd string
---@return HL.Dispatcher
function F.run(cmd)
	return hl.dsp.exec_cmd("uwsm app -- " .. cmd)
end

--- Abre ou foca um app de janela única (~/.local/bin/launch-or-focus)
---@param class string regex da classe
---@param cmd string
---@return HL.Dispatcher
function F.app(class, cmd)
	return hl.dsp.exec_cmd(string.format("%slaunch-or-focus '%s' %s", F.bin, class, cmd))
end

---@param name string
---@return AppSpec
local function app_spec(name)
	local app = vars.apps[name]
	if not app then
		error("unknown app in variables.lua (apps): " .. tostring(name), 3)
	end
	return app
end

--- Regex exata das classes de um app de janela única (variables.lua, apps), para
--- atalhos e regras: app_class("obsidian") → "^(md\.obsidian\.Obsidian)$"
---@param name string
---@return string
function F.app_class(name)
	return F.exact_regex(app_spec(name).classes)
end

--- Atalho de um app de janela única de variables.lua (apps): foca ou abre
---@param name string
---@return HL.Dispatcher
function F.open_app(name)
	local app = app_spec(name)
	return F.app(F.exact_regex(app.classes), app.command)
end

--- Comando do IPC do Noctalia (docs.noctalia.dev → IPC)
---@param cmd string
---@return HL.Dispatcher
function F.ipc(cmd)
	return hl.dsp.exec_cmd("noctalia msg " .. cmd)
end

--- O programa existe? Para criar o atalho de um app opcional só se ele estiver
--- instalado (Omarchy): a cola do SUPER+F1 nunca lista atalho morto.
--- Procura no PATH e em ~/.local/bin, sem abrir um shell.
---@param name string
---@return boolean
function F.cmd_present(name)
	local path = (os.getenv("PATH") or "") .. ":" .. F.bin
	for dir in path:gmatch("[^:]+") do
		local file = io.open(dir .. "/" .. name, "r")
		if file then
			file:close()
			return true
		end
	end
	return false
end

-- ===== Regras de janela =====

--- window(nome, match, propriedades): regra de um app só.
--- O match pode ser só a classe, como texto. Toda regra tem nome: aparece no
--- hyprctl e dá para ligar e desligar por código.
---@param name string
---@param match string|table
---@param props table
---@return HL.WindowRule
function F.window(name, match, props)
	local rule = { name = name, match = type(match) == "string" and { class = match } or match }
	for k, v in pairs(props) do
		rule[k] = v
	end
	return hl.window_rule(rule)
end

-- Tags (Caelestia): a lista diz quem recebe a tag; a definição diz o que a tag faz.
--   tagged_rule("float_60_70", { "^xdg-desktop-portal-gtk$" }, "class")  (hyprland/rules.lua)
--   create_tag("float_60_70", float_at(0.6, 0.7))                         (hyprland/tags.lua)
-- A definição vem depois de todas as listas da mesma tag.
local tag_count = {} ---@type table<string, integer>

--- Com "field", matches é uma lista de textos (o valor daquele campo);
--- sem, uma lista de tabelas de match.
---@param tag string
---@param matches (string|table)[]
---@param field? string
function F.tagged_rule(tag, matches, field)
	for _, value in ipairs(matches) do
		local match = field and { [field] = value } or value --[[@as table]]
		tag_count[tag] = (tag_count[tag] or 0) + 1
		hl.window_rule({ name = "tag-" .. tag .. "-" .. tag_count[tag], match = match, tag = "+" .. tag })
	end
end

---@param tag string
---@param props table
---@return HL.WindowRule
function F.create_tag(tag, props)
	return F.window(tag, { tag = tag }, props)
end

--- A janela tem a tag? (as tags dinâmicas vêm com * no fim). O w.tags é
--- sempre uma lista (LuaWindow.cpp do Hyprland 0.57); o string|table é dos stubs
---@param w? HL.Window
---@param tag string
---@return boolean
function F.has_tag(w, tag)
	local tags = w and w.tags or {} --[[@as string[] ]]
	return contains(tags, tag) or contains(tags, tag .. "*")
end

-- O bit da tela cheia no w.fullscreen, que é a máscara do modo: 1 maximizada,
-- 2 tela cheia, 3 as duas (LuaWindow.cpp do Hyprland 0.57, fullscreen)
local FULLSCREEN_BIT = 2

--- A janela está em tela cheia? Maximizada não conta
---@param w HL.Window
---@return boolean
function F.is_fullscreen(w)
	return ((w.fullscreen or 0) & FULLSCREEN_BIT) ~= 0
end

-- ===== Tamanhos =====

--- Tamanho lógico da tela, o das coordenadas das janelas: width e height do
--- monitor são os pixels do modo (LuaMonitor.cpp do Hyprland 0.57), e a TV em
--- 4K com escala 2 mede 1920 × 1080. São da tela física: girada 90° (transform
--- ímpar), largura e altura trocam (Monitor.cpp)
---@param m HL.Monitor
---@return number width
---@return number height
function F.screen_size(m)
	local width, height = m.width, m.height
	if m.transform % 2 == 1 then
		width, height = height, width
	end
	return width / m.scale, height / m.scale
end

--- Tamanho em % de uma tela, para window.resize (Caelestia)
---@param x_percent number
---@param y_percent number
---@param monitor? HL.Monitor a tela; sem ela, a em foco
---@return { x: integer, y: integer, relative: boolean, window?: string }?
function F.resize_by_screen(x_percent, y_percent, monitor)
	local m = monitor or hl.get_active_monitor()
	if not m then
		return nil
	end
	local width, height = F.screen_size(m)
	return {
		x = math.floor(width * x_percent / 100),
		y = math.floor(height * y_percent / 100),
		relative = false,
	}
end

--- Redimensiona a janela ativa em % do tamanho dela (Caelestia): o passo
--- acompanha o tamanho da janela, em vez de um número fixo de pixels.
---@param x_percent number
---@param y_percent number
---@return function
function F.resize_active_window(x_percent, y_percent)
	return F.on_active_window(function(w)
		if not w.size then
			return
		end
		hl.dispatch(hl.dsp.window.resize({
			x = math.floor(w.size.x * x_percent / 100),
			y = math.floor(w.size.y * y_percent / 100),
			relative = true,
		}))
	end)
end

-- ===== Regex =====

-- Título da janela de picture-in-picture: o pip.lua a faz flutuar e o
-- rules.lua a tira do tiling dos Chromium. A classe é a do navegador, então o
-- título é o único jeito de achá-la. As regras casam o título inteiro
-- (RE2::FullMatch, RegexMatchEngine.cpp do Hyprland 0.57)
-- O PiP do Google Meet (Document Picture-in-Picture do Chrome) tem o título
-- da reunião, "Meet: rqm-gety-zmg" (visto no hyprctl clients em 2026-12-21;
-- ideia do Omarchy, que usa "Meet - ", e aqui não casava). Só o código da
-- reunião, sem nada depois: a janela principal na aba do Meet termina em
-- " - Google Chrome" e não casa
F.PIP_TITLE = "^(Picture.?in.?[Pp]icture|Meet: [a-z]{3}-[a-z]{4}-[a-z]{3})$"

--- Texto literal dentro de uma regex: "(Bitwarden)" → "\(Bitwarden\)"
---@param text string
---@return string
function F.escape_regex(text)
	return (text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?%{%}|\\]", "\\%0"))
end

--- Texto vira regex exata: "md.obsidian.Obsidian" → "^(md\.obsidian\.Obsidian)$"
---@param names string[]
---@return string
function F.exact_regex(names)
	local escaped = {}
	for i, name in ipairs(names) do
		escaped[i] = F.escape_regex(name)
	end
	return "^(" .. table.concat(escaped, "|") .. ")$"
end

-- ===== Workspaces especiais =====

--- toggle(nome): ação da tecla de um especial (do utils/functions.lua do Caelestia).
---   fechado, ou outro especial aberto  mostra este; abre os apps que não estão
---                                      rodando e traz os que estão em outro lugar
---   este já aberto                     esconde
--- Os apps de cada especial ficam em variables.lua (toggles).
---@param name string
---@return function
function F.toggle(name)
	local apps = vars.toggles[name]
	if not apps then
		error("unknown special in variables.lua (toggles): " .. tostring(name), 2)
	end
	local target = "special:" .. name
	return function()
		local open = hl.get_active_special_workspace()
		if open and open.name == target then
			hl.dispatch(hl.dsp.workspace.toggle_special(name))
			return
		end
		hl.dispatch(hl.dsp.focus({ workspace = target }))
		local windows = hl.get_windows() or {}
		local brought -- a última janela trazida de outro workspace
		for _, app in pairs(apps) do
			local running = false
			for _, w in ipairs(windows) do
				if contains(app.classes or {}, w.class) then
					running = true
					local here = w.workspace and w.workspace.name == target
					if app.move and not here then
						hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = target, follow = false }))
						brought = F.selector(w)
					end
				end
			end
			if not running and app.command then
				hl.dispatch(F.run(app.command))
			end
		end
		-- o especial abriu antes de a janela chegar (vazio, sem nada para focar):
		-- foca a janela trazida, senão o teclado não vai para ela
		if brought then
			hl.dispatch(hl.dsp.focus({ window = brought }))
		end
	end
end

--- Tecla do scratchpad: com special_ws_close_any, fecha o especial aberto
--- (qualquer um); sem especial aberto, mostra o scratchpad.
function F.toggle_scratch()
	local open = hl.get_active_special_workspace()
	if vars.special_ws_close_any and open then
		hl.dispatch(hl.dsp.workspace.toggle_special((open.name:gsub("^special:", ""))))
	else
		hl.dispatch(hl.dsp.workspace.toggle_special("scratch"))
	end
end

return F
