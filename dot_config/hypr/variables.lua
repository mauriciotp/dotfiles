-- Apps, telas e valores usados pelos outros arquivos (formato do Caelestia).
-- Só entra aqui o que difere do padrão do Hyprland (hyprctl descriptions).
-- As teclas NÃO ficam aqui: cada uma está escrita na própria bind (hyprland/keybinds.lua).
return {
	-- ===== Telas =====
	-- Nomes e modos: hyprctl monitors all
	screens = {
		current = "DP-2", -- Full HD 144 Hz com G-Sync
		tv = "HDMI-A-1", -- LG OLED C4, ligada e desligada pelo SUPER+ALT+O (script tv-toggle)
		qhd = nil, -- monitor QHD, quando chegar: ponha aqui o nome da conexão (ex.: "DP-1")
		-- ordem dos blocos de 10 workspaces (utils/workspaces.lua): a primeira
		-- tela configurada fica com o 1–10, a segunda com o 11–20...
		order = { "qhd", "current", "tv" },
		-- nome na barra dos workspaces de uma tela desligada ("TV 3")
		labels = { qhd = "QHD", current = "Monitor", tv = "TV" },
	},

	-- ===== Apps =====
	-- Abrem sempre uma janela nova (run, hyprland/keybinds.lua)
	terminal = "ghostty",
	tmuxTerminal = "ghostty -e tmux new-session -A -s main",
	browser = "firefox",
	privateBrowser = "firefox --private-window",
	fileExplorer = "ghostty -e yazi",
	editor = "ghostty -e nvim",

	-- Apps de janela única: o atalho foca a janela que existe ou abre o app
	-- (launch-or-focus). Formato dos especiais (toggles, abaixo):
	--   classes  as classes exatas da janela (hyprctl clients); viram a regex do
	--            atalho e das regras (F.app_class, utils/functions.lua)
	--   command  como abrir
	apps = {
		obsidian = { classes = { "md.obsidian.Obsidian" }, command = "obsidian" },
		discord = { classes = { "discord", "vesktop" }, command = "discord" },
		obs = { classes = { "com.obsproject.Studio" }, command = "obs" },
		heroic = { classes = { "heroic" }, command = "heroic" },
		k9s = { classes = { "com.mauricio.k9s" }, command = "ghostty --class=com.mauricio.k9s -e k9s" },
	},

	-- ===== Aparência =====
	-- conjunto de animações: um arquivo em hyprland/animations/ (smooth,
	-- caelestia, omarchy, spring, macos ou snappy; veja hyprland/animations.lua)
	animations = "smooth",
	-- margem das janelas (doc do Noctalia). A barra em ilhas usa o mesmo espaço
	-- (margin_edge e margin_ends no noctalia/config.toml): mudando aqui, mude lá
	windowGapsOut = 10,
	workspaceGaps = 20, -- espaço entre workspaces na animação de troca. O1
	windowRounding = 12,
	inactiveOpacity = 0.95,
	-- Blur de vidro fosco, com base no glass.lua do Omarchy (o resto em
	-- hyprland/decoration.lua). Plano "visual: ilhas e blur", 2026-11-22.
	-- xray desligado: a janela flutuante borra também as janelas atrás dela,
	-- não só o papel de parede (era true, da doc do Noctalia: mais leve)
	blurXray = false,
	-- força: mais que o Omarchy (4 × 2), para o papel de parede virar só manchas
	-- largas atrás do terminal, como na captura terminal_1. Mais passadas
	-- espalham bem mais que subir o size, mas custam GPU (wiki)
	blurSize = 8,
	blurPasses = 3,
	dimSpecial = 0.6, -- escurece o que está embaixo de um workspace especial aberto (Omarchy)

	-- ===== Diversos =====
	-- workspaces de cada tela que aparecem sempre na barra, mesmo vazios (1–5);
	-- os outros só com janela. 0 = só os com janela
	persistentWorkspaces = 5,
	resizePercent = 10, -- % do tamanho da janela por toque ao redimensionar pelo teclado
	-- a tecla do scratchpad fecha o especial aberto, seja qual for, em vez de
	-- abrir o scratchpad por cima dele (Caelestia)
	specialWsCloseAny = true,

	-- ===== Workspaces especiais (formato do Caelestia, sem o cli.json) =====
	-- categoria → apps. Cada app:
	--   classes  as classes exatas da janela (hyprctl clients); viram a regra
	--            que manda a janela para o especial (hyprland/rules.lua)
	--   command  abre o app quando a tecla do especial é apertada e ele não está rodando
	--   move     traz para o especial a janela que estiver em outro workspace
	-- O scratchpad ("scratch") não está aqui: começa vazio e você manda as janelas.
	-- Especial novo: uma entrada aqui e uma tecla em hyprland/keybinds.lua.
	-- Só o que é de olhar e fechar (Omarchy): app de trabalhar junto com outras
	-- janelas (Discord, Obsidian) fica num workspace normal, com uma tecla de
	-- launch-or-focus (hyprland/keybinds.lua, Apps).
	toggles = {
		music = {
			spotify = { classes = { "Spotify", "spotify" }, command = "spotify-launcher", move = true },
		},
		sysmon = {
			btop = { classes = { "com.mauricio.btop" }, command = "ghostty --class=com.mauricio.btop -e btop" },
		},
	},
}
