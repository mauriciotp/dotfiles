-- Todos os atalhos, um bloco por contexto. A tecla fica escrita na própria bind.
-- Convenção (Omarchy), com os especiais no formato do Caelestia. As direções
-- são hjkl ou setas, sempre as duas (ver "Foco, mover..." mais abaixo):
--   SUPER + tecla                janelas, workspaces e workspaces especiais (a tecla
--                                abre o app do especial: SUPER+M = Spotify)
--   SUPER + SHIFT + letra        abre um app que não vive num especial (letra em
--                                inglês: B = Browser, F = Files, O = Obsidian...)
--   SUPER + SHIFT + ALT + letra  variante do mesmo app, ou um app vizinho (G: Heroic);
--                                com uma direção, leva o workspace para outra tela
--   SUPER + CTRL + tecla         sistema, shell, capturas e mídia; e a versão "mais forte"
--                                de uma ação de janela (fechar todas, trocar de
--                                lugar, mover sem seguir)
--   SUPER + ALT + tecla          variante da ação de SUPER + tecla
-- Descrição no formato "Categoria: ação" (dots-hyprland): a cola do SUPER+F1
-- agrupa pela categoria.
-- Atalho novo: uma linha no bloco certo, bind(tecla, descrição, ação).
-- Como rodar um comando:
--   run(cmd)           app ou script que abre app: vira unidade do uwsm (cgroup
--                      próprio, sai no journal, sobrevive a um reinício do shell)
--   open_app(nome)     app de janela única (variables.lua, apps): foca a que
--                      existe ou abre
--   "texto"            comando rápido, que faz algo e sai (pkill, hyprctl,
--                      mangohudctl): roda direto, pelo sh, sem criar unidade
local F = require("utils.functions")
local W = require("utils.workspaces")
local layouts = require("utils.layouts")
local vars = require("variables")

local bind, run, open_app, ipc, toggle = F.bind, F.run, F.open_app, F.ipc, F.toggle
local on_active_window = F.on_active_window

-- Não perturbe e caffeine não avisam quando mudam: o plugin de indicadores
-- (mauriciotp/indicators) os relê a cada 10 s. Depois do atalho, pede a
-- releitura na hora, como o clique no glifo, para o ícone não atrasar
local function ipc_indicator(cmd)
	return ipc(cmd .. " && noctalia msg plugin mauriciotp/indicators:state all refresh")
end

local LOCKED = { locked = true }
local REPEATING = { repeating = true }
local LOCKED_REPEATING = { locked = true, repeating = true }
local MOUSE = { mouse = true }

-- As quatro direções: o nome no Hyprland, a letra de direção do Hyprland
-- (hl.get_monitor), a tecla do Vim e a seta. Foco, mover, grupos e telas usam
-- a mesma tabela.
local DIRECTIONS = {
	{ name = "left", short = "l", vim = "h", arrow = "left" },
	{ name = "down", short = "d", vim = "j", arrow = "down" },
	{ name = "up", short = "u", vim = "k", arrow = "up" },
	{ name = "right", short = "r", vim = "l", arrow = "right" },
}

-- ===== Apps =====
-- Terminal, navegador, arquivos e editor abrem sempre uma janela nova; os apps
-- de janela única focam a que já existe (launch-or-focus). G6
bind("SUPER + Return", "Apps: terminal", run(vars.terminal))
bind("SUPER + ALT + Return", "Apps: terminal with tmux (session main)", run(vars.tmux_terminal))
bind("SUPER + SHIFT + B", "Apps: browser", run(vars.browser))
bind("SUPER + SHIFT + ALT + B", "Apps: browser, private window", run(vars.private_browser))
bind("SUPER + SHIFT + F", "Apps: files (Luciole)", run(vars.file_explorer))
bind("SUPER + SHIFT + N", "Apps: Neovim", run(vars.editor))
if F.cmd_present("obs") then
	bind("SUPER + SHIFT + R", "Apps: OBS (record)", open_app("obs"))
end
if F.cmd_present("k9s") then
	bind("SUPER + SHIFT + P", "Apps: k9s (pods)", open_app("k9s"))
end
-- Discord e Obsidian: eram especiais (communication e notes) e viraram janelas
-- normais (Omarchy): abrem o app ou vão até a janela dele
bind("SUPER + SHIFT + D", "Apps: Discord", open_app("discord"))
bind("SUPER + SHIFT + O", "Apps: Obsidian (notes)", open_app("obsidian"))
-- webapps (Omarchy, WA3): abrem o site no Chrome --app ou vão até a janela dele
if F.cmd_present("google-chrome-stable") then
	bind("SUPER + SHIFT + I", "Apps: Instagram (web app)", open_app("instagram"))
	-- M de mensagem: o W ficaria a um SHIFT do SUPER+W, que fecha a janela
	bind("SUPER + SHIFT + M", "Apps: WhatsApp (web app)", open_app("whatsapp"))
	bind("SUPER + SHIFT + X", "Apps: X (web app)", open_app("x"))
	bind("SUPER + SHIFT + T", "Apps: Telegram (web app)", open_app("telegram"))
	bind("SUPER + SHIFT + Y", "Apps: YouTube (web app)", open_app("youtube"))
	bind("SUPER + SHIFT + ALT + T", "Apps: TikTok (web app)", open_app("tiktok"))
	bind("SUPER + SHIFT + ALT + F", "Apps: Fluxer (web app)", open_app("fluxer"))
end
-- painel do plugin mauriciotp/webapps, com U de URL: cria um webapp, com o ícone
-- e o atalho, e edita ou remove os que existem. Os atalhos que ele cria entram no bloco acima (webapp-bind)
bind("SUPER + CTRL + U", "Apps: web apps (create, edit, remove)", ipc("panel-toggle mauriciotp/webapps:create"))
-- painel do plugin mauriciotp/keybinds (~/.local/share/noctalia/plugins/keybinds):
-- abre na hora e segue o tema. A versão no terminal continua: keybinds
bind({ "SUPER + F1", "SUPER + slash" }, "Apps: keybinds cheatsheet", ipc("panel-toggle mauriciotp/keybinds:cheatsheet"))

-- ===== Workspaces especiais =====
-- Abrem por cima de tudo; a mesma tecla esconde. Se o app não está rodando, abre;
-- se está em outro workspace, traz (utils/functions.lua, toggle). Apps em variables.lua.
bind("SUPER + M", "Special: music (Spotify)", toggle("music"))
bind("CTRL + SHIFT + escape", "Special: system monitor (btop)", toggle("sysmon"))
-- console do Claude: meia tela logo abaixo da barra (hyprland/apps/console.lua).
-- code:49 é a tecla da crase pela posição, sem depender do layout (Omarchy)
bind("SUPER + code:49", "Special: Claude console", toggle("console"))
bind(
	"SUPER + SHIFT + code:49",
	"Special: move window to the Claude console",
	hl.dsp.window.move({ workspace = "special:console", follow = false })
)

-- Scratchpad: especial vazio por cima de tudo; você manda as janelas.
-- Com outro especial aberto, a tecla fecha esse especial (special_ws_close_any).
bind({ "SUPER + S", "SUPER + mouse:275" }, "Special: scratchpad (or close the open one)", F.toggle_scratch)
bind(
	"SUPER + ALT + S",
	"Special: move window to scratchpad",
	hl.dsp.window.move({ workspace = "special:scratch", follow = false })
)
-- tira a janela do especial e a põe no workspace normal em foco (Caelestia).
-- Era SUPER+CTRL+SHIFT+↓, que agora leva a janela para a tela de baixo (Omarchy)
bind("SUPER + SHIFT + S", "Special: move window out to the workspace", hl.dsp.window.move({ workspace = "e+0" }))

-- ===== Jogos =====
---@param args string
local function bigpicture(args)
	return run(F.bin .. "steam-bigpicture " .. args)
end

-- Steam normal; no gamescope, sai dele para a janela da Steam
bind("SUPER + SHIFT + G", "Games: Steam", bigpicture("--desktop"))
if F.cmd_present("heroic") then
	bind("SUPER + SHIFT + ALT + G", "Games: Heroic", open_app("heroic"))
end
-- Big Picture na tela pedida (~/.local/bin/steam-bigpicture); de novo, fecha.
-- G: o Big Picture na Steam normal, no workspace atual; B (de "box"): a
-- Steam inteira dentro do gamescope, que na TV oferece HDR aos jogos. Com
-- ALT, na TV (liga se estiver desligada). Os jogos abrem no 10 da tela
-- (games/placement.lua), então não tiram a tela cheia do Big Picture
bind("SUPER + CTRL + SHIFT + G", "Games: Big Picture on the monitor", bigpicture("--monitor"))
bind("SUPER + CTRL + SHIFT + ALT + G", "Games: Big Picture on the TV", bigpicture("--tv"))
bind("SUPER + CTRL + SHIFT + B", "Games: Big Picture in gamescope on the monitor", bigpicture("--monitor --gamescope"))
bind(
	"SUPER + CTRL + SHIFT + ALT + B",
	"Games: Big Picture in gamescope on the TV (HDR)",
	bigpicture("--tv --gamescope")
)
-- HUD do modo console (mangoapp): começa oculto, e o Shift_R+F12 só funciona
-- com ele visível; no desktop, o HUD do jogo usa o Shift_R+F12. Só com o
-- gamescope aberto: o recado fica na fila do mangoapp até alguém ler, e um
-- toque no desktop mudaria o HUD do próximo modo console
bind(
	"SUPER + F12",
	"Games: show/hide the gamescope HUD",
	"pgrep -f '^gamescope .*--mangoapp' >/dev/null && mangohudctl toggle no_display"
)

-- ===== Shell (Noctalia): launcher, painéis, notificações =====
bind("SUPER + space", "Shell: launcher", ipc("panel-toggle launcher"))
bind("SUPER + N", "Shell: control center", ipc("panel-toggle control-center"))
bind("SUPER + CTRL + A", "Shell: audio panel", ipc("panel-toggle control-center audio"))
bind("SUPER + CTRL + B", "Shell: bluetooth panel", ipc("panel-toggle control-center bluetooth"))
bind("SUPER + comma", "Shell: Noctalia settings", ipc("settings-toggle"))
bind("SUPER + SHIFT + space", "Shell: show/hide the bar", ipc("bar-toggle"))
bind("ALT + Tab", "Shell: window switcher", ipc("window-switcher hold"))
bind("ALT + SHIFT + Tab", "Shell: window switcher (reverse)", ipc("window-switcher hold reverse"))
bind("SUPER + V", "Shell: clipboard history", ipc("panel-toggle clipboard"))
bind("SUPER + period", "Shell: emoji picker", ipc('panel-toggle launcher "/emo"'))
-- Papel de parede: W troca entre os do tema atual (carrossel do meu plugin
-- mauriciotp/themes); com ALT, o seletor do Noctalia (grade de miniaturas)
bind("SUPER + CTRL + W", "Shell: wallpaper carousel (current theme)", ipc("panel-toggle mauriciotp/themes:wallpapers"))
bind("SUPER + CTRL + ALT + W", "Shell: wallpaper picker (Noctalia grid)", ipc("panel-toggle wallpaper"))
-- tema (paleta + papel de parede da pasta dele): ~/.local/bin/theme-set. O
-- seletor é o painel do meu plugin mauriciotp/themes (lista com a prévia do
-- papel de parede); no launcher, "/theme" continua dando a lista simples
bind("SUPER + CTRL + T", "Shell: theme picker", ipc("panel-toggle mauriciotp/themes:picker"))
bind("SUPER + CTRL + SHIFT + D", "Shell: dark/light theme", ipc("theme-mode-toggle"))
bind("SUPER + CTRL + N", "Shell: night light", ipc("nightlight-toggle"))
bind("SUPER + CTRL + I", "Shell: keep awake (caffeine)", ipc_indicator("caffeine-toggle"))

-- Notificações: SUPER + vírgula e variantes
bind("SUPER + SHIFT + comma", "Notifications: clear", ipc("notification-clear-active"))
bind("SUPER + CTRL + comma", "Notifications: do not disturb", ipc_indicator("notification-dnd-toggle"))
bind("SUPER + ALT + comma", "Notifications: open the latest", ipc("notification-invoke-latest"))
bind("SUPER + SHIFT + ALT + comma", "Notifications: history", ipc("panel-toggle control-center notifications"))

-- ===== Sessão =====
-- Para sair do Hyprland, use o menu (pede confirmação)
bind("SUPER + escape", "Session: lock screen", ipc("session lock"))
bind({ "SUPER + SHIFT + escape", "CTRL + ALT + Delete" }, "Session: menu", ipc("panel-toggle session"))
-- O shell caiu com a tela bloqueada: abre o Noctalia de novo e bloqueia (Caelestia).
-- Complementa o allow_session_lock_restore (hyprland/misc.lua). O Noctalia
-- leva um tempo para subir: o pedido de bloqueio é repetido a cada 0,5 s, por
-- até 10 s, em vez de uma espera fixa que podia ser curta.
bind(
	"SUPER + ALT + escape",
	"Session: restore the lock screen",
	"pgrep -x noctalia >/dev/null || uwsm app -- noctalia & "
		.. "for i in $(seq 20); do noctalia msg session lock && break; sleep 0.5; done",
	LOCKED
)

-- ===== Captura: telas (Noctalia) e seletor de cor =====
-- Em SUPER+CTRL, sem a tecla Print: o teclado (Skyloong GK75) não tem.
-- S de screenshot, com SHIFT a tela inteira e com ALT a janela; E de editar
bind("SUPER + CTRL + S", "Capture: screenshot of a region", ipc("screenshot-region"))
bind("SUPER + CTRL + SHIFT + S", "Capture: screenshot of the screen", ipc("screenshot-fullscreen"))
bind("SUPER + CTRL + ALT + S", "Capture: screenshot of a window", ipc("screenshot-window"))
bind("SUPER + CTRL + E", "Capture: screenshot with annotations", ipc("screenshot-annotate"))
-- a segunda vez cancela o seletor aberto (Omarchy)
bind("SUPER + CTRL + C", "Capture: color picker", "pkill hyprpicker || hyprpicker -a")
-- X de eXtrair: o seletor de região do Noctalia entrega a imagem ao
-- capture-text, sem salvar arquivo nem pôr a imagem no clipboard; só o texto
-- (ou o QR) vai para o clipboard (Omarchy, capture-text e capture-qr)
---@param args string opções do capture-text
local function extract(args)
	return ipc(
		"screenshot-region --no-save-to-file --no-copy-to-clipboard --no-annotate --pipe-to-command --pipe-command '"
			.. F.bin
			.. "capture-text"
			.. args
			.. "'"
	)
end
bind("SUPER + CTRL + X", "Capture: copy the text of a region (OCR)", extract(""))
bind("SUPER + CTRL + SHIFT + X", "Capture: copy a QR code from a region", extract(" --qr"))

-- V de vídeo: plugin Screen Recorder do Noctalia (gpu-screen-recorder; config
-- em noctalia/config.toml). A mesma tecla começa e para; o replay grava em
-- memória e o SHIFT salva os últimos 30 s, para jogos
---@param event string comando do serviço do plugin
local function recorder(event)
	return ipc("plugin noctalia/screen_recorder:service all " .. event)
end
bind("SUPER + CTRL + V", "Capture: record the screen (again to stop)", recorder("toggle focused"))
bind("SUPER + CTRL + ALT + V", "Capture: record a region (again to stop)", recorder("toggle region"))
bind("SUPER + CTRL + SHIFT + V", "Capture: save the replay (last seconds)", recorder("replay-save"))
bind("SUPER + CTRL + SHIFT + ALT + V", "Capture: replay buffer on/off", recorder("replay-toggle focused"))

-- ===== Lembretes e pomodoro =====
-- R de reminder, como no Omarchy: painel do plugin mauriciotp/reminders
-- (minutos, Enter, mensagem, Enter), que também lista e cancela os
-- pendentes. Quem agenda é o script timer
bind("SUPER + CTRL + R", "Reminders: set a reminder", ipc("panel-toggle mauriciotp/reminders:panel"))
-- P de pomodoro: plugin thepunkoff/pomodoro, da comunidade.
-- SHIFT inicia ou pausa sem abrir o painel; ALT volta à primeira sessão
---@param event string comando do serviço do plugin
local function pomodoro(event)
	return ipc("plugin thepunkoff/pomodoro:pomodoro all " .. event)
end
bind("SUPER + CTRL + P", "Pomodoro: open", ipc("panel-toggle thepunkoff/pomodoro:panel"))
bind("SUPER + CTRL + SHIFT + P", "Pomodoro: start/pause", pomodoro("toggle"))
bind("SUPER + CTRL + ALT + P", "Pomodoro: reset the cycle", pomodoro("reset-all"))

-- ===== Janelas =====
bind({ "SUPER + Q", "SUPER + W" }, "Window: close", hl.dsp.window.close())
-- mata o processo da janela que você clicar, para app travado (dots-hyprland)
bind("SUPER + CTRL + ALT + Q", "Window: kill the clicked window (frozen app)", "hyprctl kill")
-- fecha as janelas do workspace em foco (Omarchy fecha as de todos). P3
-- Com um especial aberto, fecha as dele, que são as que estão na tela, e não
-- as do workspace escondido embaixo (F.focused_workspace).
-- A janela fixada (pop-out do SUPER+P) fica: ela passa para cada workspace que
-- ganha o foco (Monitor.cpp do Hyprland 0.57), mas não é dele.
bind("SUPER + CTRL + Q", "Window: close all on this workspace", function()
	local ws = F.focused_workspace()
	if not ws then
		return
	end
	for _, w in ipairs(hl.get_workspace_windows(ws) or {}) do
		if not w.pinned then
			hl.dispatch(hl.dsp.window.close({ window = F.selector(w) }))
		end
	end
end)
-- no scrolling, a fita volta ao lugar ao sair (utils/layouts.lua)
bind("SUPER + F", "Window: fullscreen", layouts.fullscreen("fullscreen"))
bind("SUPER + ALT + F", "Window: maximize", layouts.fullscreen("maximized"))
-- o app acha que está em tela cheia e a janela continua no tiling: vídeo do
-- navegador sem barras, dentro da janela (Omarchy)
bind(
	"SUPER + CTRL + F",
	"Window: fullscreen inside the tile",
	on_active_window(function(w)
		local client = (w.fullscreen_client or 0) == 2 and 0 or 2
		hl.dispatch(hl.dsp.window.fullscreen_state({ internal = w.fullscreen or 0, client = client, action = "set" }))
	end)
)
-- Voltar ao tiling solta o pin sozinho, mas sem reavaliar as regras: a borda de
-- janela fixada e a tag do pop-out (SUPER+P) ficavam. Por isso o pin e a tag
-- saem antes, pelos dispatchers, que reavaliam as regras.
bind(
	"SUPER + T",
	"Window: float/tile",
	on_active_window(function(w, sel)
		if w.floating then
			if w.pinned then
				hl.dispatch(hl.dsp.window.pin({ window = sel, action = "disable" }))
			end
			if F.has_tag(w, "pop") then
				hl.dispatch(hl.dsp.window.tag({ window = sel, tag = "-pop" }))
			end
		end
		hl.dispatch(hl.dsp.window.float({ window = sel, action = "toggle" }))
	end)
)
-- layout do workspace em foco: dwindle ↔ scrolling, salvo entre reboots
-- (utils/layouts.lua, do Omarchy)
bind("SUPER + backslash", "Workspace: layout dwindle/scrolling", layouts.toggle)
-- Divisão e largura, conforme o layout (layouts.split): no dwindle, direção e
-- proporção da divisão em passos de 10% (dots-hyprland), só com 2+ janelas lado
-- a lado; no scrolling, a largura da coluna: o Y alterna 1/3, 1/2, 2/3 e quase
-- a tela inteira (explicit_column_widths, no general.lua)
bind("SUPER + Y", "Window: split direction / column width presets", layouts.split("togglesplit", "colresize +conf"))
bind(
	"SUPER + semicolon",
	"Window: split ratio / column width smaller",
	layouts.split("splitratio -0.1", "colresize -0.1"),
	REPEATING
)
bind(
	"SUPER + apostrophe",
	"Window: split ratio / column width larger",
	layouts.split("splitratio +0.1", "colresize +0.1"),
	REPEATING
)

-- Pop-out que vai e volta (Omarchy): flutua, centraliza, fixa em todos os
-- workspaces e ganha a tag "pop"; de novo, volta ao tiling. Também desfaz o
-- pop-out pequeno (SUPER+ALT+P), que fixa sem a tag. A recentralização ao
-- trocar de monitor fica em hyprland/rules.lua.
bind(
	"SUPER + P",
	"Window: pop out / back in",
	on_active_window(function(w, sel)
		if F.has_tag(w, "pop") or (w.floating and w.pinned) then
			hl.dispatch(hl.dsp.window.pin({ window = sel, action = "disable" }))
			hl.dispatch(hl.dsp.window.float({ window = sel, action = "disable" }))
			hl.dispatch(hl.dsp.window.tag({ window = sel, tag = "-pop" }))
		else
			hl.dispatch(hl.dsp.window.float({ window = sel, action = "enable" }))
			hl.dispatch(hl.dsp.window.center({ window = sel }))
			hl.dispatch(hl.dsp.window.pin({ window = sel, action = "enable" }))
			hl.dispatch(hl.dsp.window.tag({ window = sel, tag = "+pop" }))
		end
	end)
)
-- Pop-out pequeno no canto inferior direito, com ¼ da altura da tela (Caelestia)
local SMALL_POP = { height_share = 1 / 4, min_width = 200, min_height = 150, margin_share = 0.03 }
bind(
	"SUPER + ALT + P",
	"Window: small pop-out in the corner",
	on_active_window(function(w, sel)
		local m = hl.get_active_monitor()
		if not (w.size and m) then
			return
		end
		local mw, mh = F.screen_size(m)
		local scale = mh * SMALL_POP.height_share / w.size.y
		local width = math.floor(math.max(SMALL_POP.min_width, w.size.x * scale))
		local height = math.floor(math.max(SMALL_POP.min_height, w.size.y * scale))
		local margin = math.min(mw, mh) * SMALL_POP.margin_share
		hl.dispatch(hl.dsp.window.float({ window = sel, action = "enable" }))
		hl.dispatch(hl.dsp.window.resize({ window = sel, x = width, y = height }))
		hl.dispatch(hl.dsp.window.move({
			window = sel,
			x = math.floor(m.x + mw - width - margin),
			y = math.floor(m.y + mh - height - margin),
			relative = false,
		}))
		hl.dispatch(hl.dsp.window.pin({ window = sel, action = "enable" }))
	end)
)
bind("SUPER + CTRL + backslash", "Window: center", hl.dsp.window.center())
-- "normalizar": flutua em 55% × 70% da tela, centralizada (Caelestia)
bind(
	"SUPER + CTRL + ALT + backslash",
	"Window: float at a normal size",
	on_active_window(function(_, sel)
		local size = F.resize_by_screen(55, 70)
		if not size then
			return
		end
		size.window = sel
		hl.dispatch(hl.dsp.window.float({ action = "enable", window = sel }))
		hl.dispatch(hl.dsp.window.resize(size))
		hl.dispatch(hl.dsp.window.center({ window = sel }))
	end)
)

-- Transparência da janela em foco: liga e desliga o opaque (Omarchy). Vale até
-- a janela fechar. O "toggle" inverte o valor que a janela tem agora, inclusive
-- o de uma regra (ConfigActions.cpp do Hyprland 0.57): o jogo, que já nasce
-- opaco (tag game, games/rules.lua), fica transparente no primeiro toque. O
-- valor fica na janela, então sobrevive ao reload e morre com ela.
bind(
	"SUPER + BackSpace",
	"Window: transparency on/off",
	on_active_window(function(_, sel)
		hl.dispatch(hl.dsp.window.set_prop({ window = sel, prop = "opaque", value = "toggle" }))
	end)
)

-- Alterna o foco entre tiling e flutuantes: numa janela em tiling, vai a uma
-- flutuante; numa flutuante, volta ao tiling (snippet da doc do Hyprland, i3
-- "focus mode_toggle").
-- SUPER+Space é o launcher, por isso o ALT.
bind(
	"SUPER + ALT + space",
	"Window: focus tiled/floating",
	on_active_window(function(w)
		hl.dispatch(hl.dsp.window.cycle_next({ floating = not w.floating, tiled = w.floating }))
	end)
)

-- Foco, mover, grupos e telas: hjkl e setas fazem o mesmo, com os mesmos
-- modificadores, na convenção do Omarchy (default/hypr/bindings/tiling.lua),
-- menos o SHIFT: lá ele troca de lugar com a vizinha; aqui move a janela, como
-- no Caelestia e no end4 (e como era antes). Mover cobre a troca e ainda leva a
-- janela para outro canto do layout:
--   SUPER + dir                foca a janela vizinha
--   SUPER + SHIFT + dir        move a janela naquela direção
--   SUPER + ALT + dir          entra no grupo vizinho
--   SUPER + CTRL + h/l         aba anterior/próxima do grupo
--   SUPER + CTRL + SHIFT + dir leva a janela para a tela daquele lado
--   SUPER + SHIFT + ALT + dir  leva o workspace para a tela daquele lado
-- Redimensionar fica no SUPER+menos/igual (abaixo), como no Omarchy.
for _, dir in ipairs(DIRECTIONS) do
	---@param mods string
	local function keys(mods)
		return { mods .. dir.vim, mods .. dir.arrow }
	end
	bind(keys("SUPER + "), "Window: focus " .. dir.name, hl.dsp.focus({ direction = dir.name }))
	bind(keys("SUPER + SHIFT + "), "Window: move " .. dir.name, hl.dsp.window.move({ direction = dir.name }))
	bind(
		keys("SUPER + ALT + "),
		"Group: move window into the group " .. dir.name,
		hl.dsp.window.move({ into_group = dir.name })
	)
	bind(keys("SUPER + CTRL + SHIFT + "), "Monitor: move window to the screen " .. dir.name, function()
		W.move_window_to_direction(dir.short)
	end)
	bind(keys("SUPER + SHIFT + ALT + "), "Monitor: move workspace to the screen " .. dir.name, function()
		W.move_to_direction(dir.short)
	end)
end

-- SUPER+menos/igual na largura, SUPER+SHIFT+menos/igual na altura (Omarchy),
-- em % do tamanho da janela (Caelestia)
local step = vars.resize_percent
bind("SUPER + minus", "Window: narrower", F.resize_active_window(-step, 0), REPEATING)
bind("SUPER + equal", "Window: wider", F.resize_active_window(step, 0), REPEATING)
bind("SUPER + SHIFT + minus", "Window: shorter", F.resize_active_window(0, -step), REPEATING)
bind("SUPER + SHIFT + equal", "Window: taller", F.resize_active_window(0, step), REPEATING)

-- Mouse: SUPER + arrastar move (esquerdo) ou redimensiona (direito). Segurando
-- SUPER+Z ou SUPER+X, o mouse move ou redimensiona sem botão (Caelestia).
bind({ "SUPER + mouse:272", "SUPER + Z" }, "Window: drag with the mouse", hl.dsp.window.drag(), MOUSE)
bind({ "SUPER + mouse:273", "SUPER + X" }, "Window: resize with the mouse", hl.dsp.window.resize(), MOUSE)

-- ===== Grupos (abas dentro de uma mesma área) =====
bind("SUPER + G", "Group: on/off", hl.dsp.group.toggle())
bind("SUPER + ALT + G", "Group: take window out", hl.dsp.window.move({ out_of_group = true }))
-- travado, nenhuma janela entra ou sai do grupo (Caelestia)
bind("SUPER + CTRL + G", "Group: lock/unlock", hl.dsp.group.lock({ action = "toggle" }))
-- aba anterior/próxima pelo Tab ou, por direção, pelo SUPER+CTRL+h/l (o
-- quadro antes do laço das direções); entrar no grupo vizinho fica no laço
-- (SUPER+ALT+hjkl)
bind(
	{ "SUPER + CTRL + h", "SUPER + CTRL + left", "SUPER + SHIFT + ALT + Tab" },
	"Group: previous tab",
	hl.dsp.group.prev()
)
bind({ "SUPER + CTRL + l", "SUPER + CTRL + right", "SUPER + ALT + Tab" }, "Group: next tab", hl.dsp.group.next())

-- ===== Workspaces e monitores (veja utils/workspaces.lua) =====
-- SUPER + 1…0: workspace da tela em foco (a tecla 0 é o 10);
-- com ALT, na próxima tela, em ciclo
for slot = 1, 10 do
	local key = slot % 10
	bind("SUPER + " .. key, "Workspace: go to " .. slot, function()
		W.focus(slot)
	end)
	bind("SUPER + ALT + " .. key, "Workspace: go to " .. slot .. " on the next screen", function()
		W.focus(slot, true)
	end)
	bind("SUPER + SHIFT + " .. key, "Workspace: move window to " .. slot, function()
		W.move(slot, true)
	end)
	bind("SUPER + CTRL + " .. key, "Workspace: move window to " .. slot .. " (stay)", function()
		W.move(slot, false)
	end)
end

-- m+1: só os workspaces do monitor em foco (Omarchy)
bind(
	{ "SUPER + Tab", "SUPER + mouse_down", "SUPER + Page_Down" },
	"Workspace: next",
	hl.dsp.focus({ workspace = "m+1" })
)
bind(
	{ "SUPER + SHIFT + Tab", "SUPER + mouse_up", "SUPER + Page_Up" },
	"Workspace: previous",
	hl.dsp.focus({ workspace = "m-1" })
)
bind("SUPER + CTRL + Tab", "Workspace: last used", hl.dsp.focus({ workspace = "previous" }))
-- mover: o vizinho dentro dos 10 da tela, em ciclo (utils/workspaces.lua)
bind({ "SUPER + SHIFT + Page_Down", "SUPER + ALT + mouse_down" }, "Workspace: move window to the next", function()
	W.move_by(1, true)
end)
bind({ "SUPER + SHIFT + Page_Up", "SUPER + ALT + mouse_up" }, "Workspace: move window to the previous", function()
	W.move_by(-1, true)
end)

-- Monitores (O = output; CTRL+ALT+Tab do Omarchy também foca a próxima). Por
-- direção, no laço das direções (SUPER+CTRL+SHIFT e SUPER+SHIFT+ALT + hjkl).
-- "A outra" é a próxima na ordem das telas do
-- variables.lua (screens.order), a mesma do SUPER+ALT+número e do SUPER+CTRL+O
-- (W.next_screen); o "+1" do Hyprland seguiria a ordem de conexão
bind({ "SUPER + O", "CTRL + ALT + Tab" }, "Monitor: focus the other", function()
	local m = W.next_screen()
	if m then
		hl.dispatch(hl.dsp.focus({ monitor = m.name }))
	end
end)
bind("SUPER + CTRL + SHIFT + O", "Monitor: move window to the other", function()
	local m = W.next_screen()
	if m then
		hl.dispatch(hl.dsp.window.move({ monitor = m.name }))
	end
end)
-- mesmo número na outra tela, trocando as janelas se ele estiver ocupado
-- (utils/workspaces.lua, W.move_to_other)
bind("SUPER + CTRL + O", "Monitor: move workspace to the same number on the other", function()
	W.move_to_other()
end)
bind("SUPER + ALT + O", "Monitor: TV on/off", F.bin .. "tv-toggle")

-- ===== Tela: zoom e modo sem distração =====
-- Zoom em passos de 0,3, entre 1 e 3 (dots-hyprland; teclas do Omarchy)
local ZOOM = { step = 0.3, min = 1, max = 3 }

---@param delta number
local function zoom(delta)
	return function()
		local factor = (hl.get_config("cursor.zoom_factor") or ZOOM.min) + delta
		hl.config({ cursor = { zoom_factor = math.max(ZOOM.min, math.min(ZOOM.max, factor)) } })
	end
end
bind("SUPER + CTRL + Z", "Screen: zoom in", zoom(ZOOM.step), REPEATING)
bind("SUPER + CTRL + SHIFT + Z", "Screen: zoom out", zoom(-ZOOM.step), REPEATING)
bind("SUPER + CTRL + ALT + Z", "Screen: reset zoom", function()
	hl.config({ cursor = { zoom_factor = ZOOM.min } })
end)

-- Sem margens e sem bordas (Omarchy, sem arquivo de estado: vale até o
-- próximo reload). Guarda os valores de agora para voltar a eles.
local saved_gaps ---@type table?
bind("SUPER + SHIFT + BackSpace", "Screen: no gaps or borders on/off", function()
	if saved_gaps then
		hl.config({ general = saved_gaps })
		saved_gaps = nil
	else
		saved_gaps = {
			gaps_in = hl.get_config("general.gaps_in"),
			gaps_out = hl.get_config("general.gaps_out"),
			border_size = hl.get_config("general.border_size"),
		}
		hl.config({ general = { gaps_in = 0, gaps_out = 0, border_size = 0 } })
	end
end)

-- ===== Mídia e volume pelo Noctalia (funcionam com a tela bloqueada) =====
bind("XF86AudioRaiseVolume", "Media: volume up", ipc("volume-up"), LOCKED_REPEATING)
bind("XF86AudioLowerVolume", "Media: volume down", ipc("volume-down"), LOCKED_REPEATING)
-- de 1 em 1 (Omarchy)
bind("ALT + XF86AudioRaiseVolume", "Media: volume up by 1", ipc("volume-up 1"), LOCKED_REPEATING)
bind("ALT + XF86AudioLowerVolume", "Media: volume down by 1", ipc("volume-down 1"), LOCKED_REPEATING)
-- sem teclas multimídia: SUPER+CTRL + M (mudo; com SHIFT, o microfone),
-- espaço, igual, menos, BackSpace (Caelestia)
bind({ "XF86AudioMute", "SUPER + CTRL + M" }, "Media: mute", ipc("volume-mute"), LOCKED)
bind({ "XF86AudioMicMute", "SUPER + CTRL + SHIFT + M" }, "Media: microphone mute", ipc("mic-mute"), LOCKED)
-- YouTube: o SUPER+CTRL+space (play/pause) e o voltar/avançar 5 s vão como
-- tecla à janela dele (k e as setas), sem focá-la, para acompanhar um tutorial no outro monitor
-- sem tirar o foco do editor. Pelo MPRIS, o Chrome ignora o seek e informa um
-- estado desatualizado ("Playing" com o vídeo parado), e o play/pause se perdia
-- (testado em 2026-12-19, com o Noctalia, o playerctl e direto pelo D-Bus).
-- Vale o webapp do YouTube ou uma janela de navegador com a aba do YouTube na
-- frente, só numa página de vídeo: o título tem "- YouTube" ("Vídeo -
-- YouTube"; a home é "YouTube", e o webapp parado nela não rouba a tecla do
-- Spotify). Com mais de uma, a usada por último. Sem YouTube (Spotify, mpv),
-- vai pelo Noctalia ou, no seek, pelo playerctl (script media-seek), que
-- nesses players funcionam
-- O navegador pela tag browser (hyprland/rules.lua), que já lista os
-- Chromium e os Firefox; o webapp, que fica fora dela, pelas classes do
-- variables.lua (apps.youtube)
local YOUTUBE_APP_CLASSES = {} ---@type table<string, boolean>
for _, class in ipairs(vars.apps.youtube.classes) do
	YOUTUBE_APP_CLASSES[class] = true
end
local YOUTUBE_VIDEO_TITLE = "- YouTube"

--- A janela com um vídeo do YouTube usada por último (F.most_recent)
---@return HL.Window?
local function youtube_window()
	return F.most_recent(hl.get_windows() or {}, function(w)
		local youtube_capable = F.has_tag(w, "browser") or YOUTUBE_APP_CLASSES[w.class or ""] == true
		return youtube_capable and (w.title or ""):find(YOUTUBE_VIDEO_TITLE, 1, true) ~= nil
	end)
end
--- Manda a tecla ao YouTube, se houver; senão, roda o comando
---@param key string tecla do YouTube ("k", "Left", "Right")
---@param fallback string comando para os outros players
local function youtube_or(key, fallback)
	return function()
		local w = youtube_window()
		if w then
			hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = key, window = F.selector(w) }))
		else
			hl.exec_cmd(fallback)
		end
	end
end
-- As teclas de mídia do teclado vão sempre pelo Noctalia, ao player da barra:
-- com um vídeo do YouTube aberto, o SUPER+CTRL+space escolhia o YouTube mesmo
-- com o Spotify tocando, e não dá para saber quem toca (o Chrome informa o
-- estado errado). Uma tecla para cada um
bind({ "XF86AudioPlay", "XF86AudioPause" }, "Media: play/pause", ipc("media toggle"), LOCKED)
-- Qual player as teclas de mídia controlam: o que a barra do Noctalia mostra.
-- Com o Spotify e o Chrome abertos, ele escolhe o que está tocando; o SHIFT
-- passa para o próximo player e o fixa (Omarchy, SHIFT+XF86AudioPlay = "Switch
-- media source"; no Noctalia, media next-player)
bind(
	{ "SHIFT + XF86AudioPlay", "SHIFT + XF86AudioPause", "SUPER + CTRL + SHIFT + space" },
	"Media: switch player",
	ipc("media next-player"),
	LOCKED
)
bind("SUPER + CTRL + space", "Media: play/pause (YouTube first)", youtube_or("k", "noctalia msg media toggle"), LOCKED)
bind({ "XF86AudioNext", "SUPER + CTRL + equal" }, "Media: next", ipc("media next"), LOCKED)
bind({ "XF86AudioPrev", "SUPER + CTRL + minus" }, "Media: previous", ipc("media previous"), LOCKED)
bind({ "XF86AudioStop", "SUPER + CTRL + BackSpace" }, "Media: stop", ipc("media stop"), LOCKED)
bind("SUPER + CTRL + bracketleft", "Media: back 5 seconds", youtube_or("Left", F.bin .. "media-seek -5"), REPEATING)
bind(
	"SUPER + CTRL + bracketright",
	"Media: forward 5 seconds",
	youtube_or("Right", F.bin .. "media-seek +5"),
	REPEATING
)

-- Desliga todos os atalhos até apertar SUPER+ALT+F1 de novo: para VM, área de
-- trabalho remota e jogo que usa a tecla SUPER (dots-hyprland)
local PASSTHROUGH = "passthrough"

local function toggle_passthrough()
	if hl.get_current_submap() == PASSTHROUGH then
		hl.dispatch(ipc("notification-show 'Keybinds on' 'Hyprland shortcuts are back'"))
		hl.dispatch(hl.dsp.submap("reset"))
	else
		hl.dispatch(ipc("notification-show 'Keybinds off' 'Press SUPER+ALT+F1 to turn them back on'"))
		hl.dispatch(hl.dsp.submap(PASSTHROUGH))
	end
end
hl.define_submap(PASSTHROUGH, function()
	bind(
		"SUPER + ALT + F1",
		"System: all keybinds off/on (VM, remote desktop)",
		toggle_passthrough,
		{ submap_universal = true }
	)
end)
