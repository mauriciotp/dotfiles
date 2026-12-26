-- Apps, telas e valores usados pelos outros arquivos (formato do Caelestia).
-- Só entra aqui o que difere do padrão do Hyprland (hyprctl descriptions).
-- As teclas NÃO ficam aqui: cada uma está escrita na própria bind (hyprland/keybinds.lua).

---@class AppSpec
---@field classes string[] as classes exatas da janela (hyprctl clients)
---@field command string como abrir
---@field move? boolean traz para o especial a janela que estiver em outro workspace

---@class Variables
local vars = {
	-- ===== Telas =====
	-- Nomes e modos: hyprctl monitors all
	screens = {
		-- QHD 240 Hz (ASUS), o principal, no meio. Fica no DP-3 porque é a porta
		-- que o firmware da placa acende no boot (o Limine aparece nela; testado
		-- nas três DisplayPorts em 2026-12-25). Ela vem depois do vertical na
		-- ordem do X11, e quem leva os jogos ao QHD é o xrandr --primary
		-- (hyprland/monitors.lua)
		qhd = "DP-3",
		-- Full HD 144 Hz com G-Sync (LG UltraGear), na vertical à esquerda do QHD.
		-- Se mudar de porta, troque o nome.
		-- A chave também vai para o arquivo de layouts (utils/layouts.lua,
		-- "vertical:3"): renomeou, migre as linhas de lá
		vertical = "DP-2",
		tv = "HDMI-A-1", -- LG OLED C4, ligada e desligada pelo SUPER+ALT+O (script tv-toggle)
		-- ordem dos blocos de 10 workspaces (utils/workspaces.lua): a primeira
		-- tela configurada fica com o 1–10, a segunda com o 11–20...
		order = { "qhd", "vertical", "tv" },
		-- nome na barra dos workspaces de uma tela desligada ("TV 3")
		labels = { qhd = "QHD", vertical = "Vertical", tv = "TV" },
	},

	-- ===== Apps =====
	-- Abrem sempre uma janela nova (run, hyprland/keybinds.lua)
	terminal = "ghostty",
	tmux_terminal = "ghostty -e tmux new-session -A -s main",
	browser = "google-chrome-stable",
	private_browser = "google-chrome-stable --incognito",
	file_explorer = "luciole", -- o yazi fica no terminal
	editor = "ghostty -e nvim",

	-- Apps de janela única: o atalho foca a janela que existe ou abre o app
	-- (launch-or-focus). As classes viram a regex do atalho e das regras
	-- (F.app_class, utils/functions.lua)
	---@type table<string, AppSpec>
	apps = {
		obsidian = { classes = { "md.obsidian.Obsidian" }, command = "obsidian" },
		discord = { classes = { "discord", "vesktop" }, command = "discord" },
		obs = { classes = { "com.obsproject.Studio" }, command = "obs" },
		heroic = { classes = { "heroic" }, command = "heroic" },
		k9s = { classes = { "com.mauricio.k9s" }, command = "ghostty --class=com.mauricio.k9s -e k9s" },
		-- webapp (webapp-launch, Chrome --app): a classe vem do webapp-install --class
		instagram = { classes = { "chrome-instagram.com__-Default" }, command = "webapp-launch https://instagram.com" },
		whatsapp = {
			classes = { "chrome-web.whatsapp.com__-Default" },
			command = "webapp-launch https://web.whatsapp.com",
		},
		x = { classes = { "chrome-x.com__-Default" }, command = "webapp-launch https://x.com" },
		telegram = {
			classes = { "chrome-web.telegram.org__a_-Default" },
			command = "webapp-launch https://web.telegram.org/a/",
		},
		youtube = { classes = { "chrome-youtube.com__-Default" }, command = "webapp-launch https://youtube.com" },
		tiktok = { classes = { "chrome-www.tiktok.com__-Default" }, command = "webapp-launch https://www.tiktok.com/" },
		fluxer = { classes = { "chrome-fluxer.com__app-Default" }, command = "webapp-launch https://fluxer.com/app" },
	},

	-- ===== Aparência =====
	-- conjunto de animações: um arquivo em hyprland/animations/ (smooth,
	-- caelestia, omarchy, spring, macos ou snappy; veja hyprland/animations.lua)
	animations = "smooth",
	-- margem das janelas (doc do Noctalia). A barra em ilhas usa o mesmo espaço
	-- (margin_edge e margin_ends no noctalia/config.toml): mudando aqui, mude lá
	window_gaps_out = 10,
	workspace_gaps = 20, -- espaço entre workspaces na animação de troca. O1
	window_rounding = 12,
	inactive_opacity = 0.95,
	-- Blur de vidro fosco, com base no glass.lua do Omarchy (o resto em
	-- hyprland/decoration.lua). Plano "visual: ilhas e blur", 2026-11-22.
	-- xray desligado: a janela flutuante borra também as janelas atrás dela,
	-- não só o papel de parede (era true, da doc do Noctalia: mais leve)
	blur_xray = false,
	-- força: mais que o Omarchy (4 × 2), para o papel de parede virar só manchas
	-- largas atrás do terminal, como na captura terminal_1. Mais passadas
	-- espalham bem mais que subir o size, mas custam GPU (wiki)
	blur_size = 8,
	blur_passes = 3,
	dim_special = 0.6, -- escurece o que está embaixo de um workspace especial aberto (Omarchy)

	-- ===== Diversos =====
	-- workspaces de cada tela que aparecem sempre na barra, mesmo vazios (1–5);
	-- os outros só com janela. 0 = só os com janela
	persistent_workspaces = 5,
	resize_percent = 10, -- % do tamanho da janela por toque ao redimensionar pelo teclado
	-- a tecla do scratchpad fecha o especial aberto, seja qual for, em vez de
	-- abrir o scratchpad por cima dele (Caelestia)
	special_ws_close_any = true,

	-- ===== Workspaces especiais (formato do Caelestia, sem o cli.json) =====
	-- categoria → apps (AppSpec). As classes viram a regra que manda a janela
	-- para o especial (hyprland/rules.lua); o command abre o app quando a tecla
	-- do especial é apertada e ele não está rodando.
	-- O scratchpad ("scratch") não está aqui: começa vazio e você manda as janelas.
	-- Especial novo: uma entrada aqui e uma tecla em hyprland/keybinds.lua.
	-- Só o que é de olhar e fechar (Omarchy): app de trabalhar junto com outras
	-- janelas (Discord, Obsidian) fica num workspace normal, com uma tecla de
	-- launch-or-focus (hyprland/keybinds.lua, Apps).
	---@type table<string, table<string, AppSpec>>
	toggles = {
		music = {
			spotify = { classes = { "Spotify", "spotify" }, command = "spotify-launcher", move = true },
		},
		sysmon = {
			btop = { classes = { "com.mauricio.btop" }, command = "ghostty --class=com.mauricio.btop -e btop" },
		},
		-- console do Claude, no ~/SecondBrain: perguntas rápidas e notas de estudo
		-- (o CLAUDE.md e os hooks do vault valem). Painel em hyprland/apps/console.lua
		console = {
			claude = {
				classes = { "com.mauricio.console" },
				command = "ghostty --class=com.mauricio.console --working-directory="
					.. os.getenv("HOME")
					.. "/SecondBrain -e claude",
			},
		},
	},
}

return vars
