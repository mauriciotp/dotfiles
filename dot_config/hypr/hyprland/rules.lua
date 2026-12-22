-- Regras de janela que valem para mais de um app: regras gerais, tags e
-- workspaces. Um app entra numa categoria (flutuar, tiling, especial) pelas
-- listas de tag daqui; o que só ele tem (tamanho exato, evento) fica em
-- hyprland/apps/<app>.lua.
local F = require("utils.functions")
local vars = require("variables")
local window, tagged_rule = F.window, F.tagged_rule

-- ===== Regras gerais =====

-- Ignora pedidos de "maximizar" dos apps (atrapalham o tiling)
window("suppress-maximize", ".*", { suppress_event = "maximize" })

-- Vídeo ou jogo em tela cheia impede o bloqueio e o desligamento das telas
window("idle-fullscreen", ".*", { idle_inhibit = "fullscreen" })

-- Popups vazios do XWayland (menus da Steam etc.) não roubam o foco (Omarchy)
window(
	"xwayland-empty-popups",
	{ class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
	{ no_focus = true }
)

-- ===== Janelas do sistema =====
-- O Hyprland já flutua sozinho janelas com janela-pai ou de tamanho fixo
-- (e diálogos X11). Aqui ficam só as que deveriam flutuar mas não avisam.
-- Para saber se uma regra sobra: comente, recarregue (hyprctl reload), abra a janela.

-- senha do GPG/SSH (pinentry-gtk): flutua, não perde o foco e sai preta em
-- gravações e compartilhamentos de tela (no_screen_share, Omarchy). Q1
window("pinentry", "^pinentry-.*$", {
	float = true,
	center = true,
	size = { 520, 220 },
	stay_focused = true,
	no_screen_share = true,
})
-- escolher a tela ao compartilhar (xdg-desktop-portal-hyprland)
window("share-picker", "^hyprland-share-picker$", { float = true, center = true, size = { 640, 480 } })

-- Aviso "está compartilhando a tela" do navegador: vai para um especial que
-- nunca é aberto (Omarchy); o Firefox já mostra o controle na barra dele. Q5
-- Só o texto exato do aviso do Chromium ("<site> is sharing your screen."), e
-- não qualquer "is sharing" (dots-hyprland): o efeito vale na abertura, e uma
-- janela comum aberta com essas palavras no título sumiria no especial.
window(
	"sharing-indicator",
	{ title = ".*is sharing (a window|your screen).*" },
	{ workspace = "special:sharing silent" }
)

-- Janelas que o Hyprland faz flutuar sozinho (diálogos) nascem centralizadas,
-- menos as do XWayland: no XWayland, menus e popups também são janelas
-- (Caelestia). R7. As que flutuam por tag não casam aqui (o float da regra
-- entra depois deste match): as de tamanho (float_*) se centralizam pela
-- definição da tag; as da tag "float" ficam onde o app as põe.
window("center-floating", { float = true, xwayland = false }, { center = true })

-- Janela fixada em todos os workspaces (pin) com a borda em outra cor
-- (dots-hyprland), para saber qual está fixada. A cor vem do Noctalia. R15
-- Duas cores no texto: a da janela em foco e a da sem foco. Com uma só, o
-- Hyprland muda só a borda em foco, e a fixada sem foco parece uma janela
-- qualquer (WindowRule.cpp, parseBorderColorRule, na 0.57.2).
local ok, noctalia = pcall(require, "noctalia")
if ok and noctalia.colors then
	local color = noctalia.colors.secondary
	window("pinned-border", { pin = true }, { border_color = color .. " " .. color })
end

-- Margem maior no workspace especial: deixa claro que é uma camada por cima
-- (dots-hyprland). R16
hl.workspace_rule({ workspace = "s[true]", gaps_out = 30 })

-- Layers sem animação: o seletor de cor e a seleção de região (Caelestia,
-- dots-hyprland). R17
hl.layer_rule({
	name = "no-anim-pickers",
	match = { namespace = "^(hyprpicker|selection)$" },
	no_anim = true,
})

-- ===== Listas por tag =====
-- Para um app ganhar o comportamento de uma tag, acrescente a classe dele na
-- lista (como o hyprctl clients mostra, em regex). O que a tag faz está em
-- hyprland/tags.lua; listas de um app só ficam em hyprland/apps/<app>.lua.

-- Navegadores Chromium (Chrome, Brave, Edge, Vivaldi). A regra casa a classe
-- inteira, então os web apps (chrome-<site>-<perfil>) ficam de fora (Omarchy)
local CHROMIUM = "^((google-)?[cC]hrom(e|ium)|[bB]rave-browser|[mM]icrosoft-edge|Vivaldi-stable|helium)$"

-- Tags só de marcação, sem definição em hyprland/tags.lua (as dos jogos,
-- launcher e wine, ficam em hyprland/games/rules.lua): dizem o que a
-- janela é, para outras regras e eventos consultarem (F.has_tag), em vez de
-- cada um repetir a lista de classes (Omarchy, terminal e *-based-browser).
-- Hoje: o jogo nativo da Steam pula as duas (games/process.lua), porque elas
-- herdam o SteamGameId quando abertas de dentro do jogo; e as teclas de mídia
-- do YouTube procuram a aba de vídeo nos navegadores (hyprland/keybinds.lua).
tagged_rule("browser", { CHROMIUM, "^([fF]irefox.*|zen|librewolf)$" }, "class")
-- o Ghostty e os programas abertos nele com classe própria (com.mauricio.*:
-- variables.lua e o terminal flutuante, abaixo)
tagged_rule("terminal", { "^(com\\.mitchellh\\.ghostty|com\\.mauricio\\..+)$" }, "class")

-- Tags de tamanho (Caelestia): flutua, centraliza e ocupa uma % da tela.
-- float_60_70 em uso; float_50_60, float_70_80 e "float_small" (tamanho fixo,
-- para visualizadores; Omarchy, floating-window) estão comentadas em
-- hyprland/tags.lua: descomente lá ao criar a lista. "float" só flutua. R3, Q3

-- 60% × 70%
tagged_rule("float_60_70", {
	"^xdg-desktop-portal-gtk$", -- seletor de arquivos do portal, para apps que não informam a janela-pai
	-- programa de terminal flutuante (Omarchy, TUI.float): qualquer
	-- "ghostty --class=com.mauricio.float -e <programa>" abre assim; usam esta
	-- classe o "tui-install <nome> <comando> float" e o "keybinds --window" (a
	-- cola no terminal; a do SUPER+F1 é o painel do Noctalia). Q4
	"^com\\.mauricio\\.float$",
}, "class")
-- diálogos de arquivo pelo título, para os apps que não usam o portal
-- (Caelestia, dots-hyprland). Os títulos estão em inglês: um app em português
-- não casa. R4
tagged_rule("float_60_70", {
	"(Select|Open)( a)? (File|Folder)(s)?",
	"Save As",
}, "title")

-- só flutua
tagged_rule("float", { "^zenity$" }, "class") -- diálogos de scripts. R6
tagged_rule("float", {
	"File (Operation|Upload)( Progress)?", -- progresso de cópia e envio
	".* Properties", -- propriedades de um arquivo
	'Rename ".*"', -- renomear
}, "title") -- R5
-- diálogos modais ("tem certeza?", "salvar alterações?") de qualquer app, em
-- qualquer idioma: a janela se declara modal, sem depender do título (HyDE)
tagged_rule("float", { { modal = true } })

-- Apps que abrem janelas extras sem janela-pai (configurações, propriedades,
-- chat), como a Steam e o Obsidian: todas as janelas flutuam, e a tag "tile"
-- devolve a principal ao tiling pelo título inicial. Por regra, e não por
-- evento: nada se move depois de abrir (Caelestia, dots-hyprland; comparativo
-- "janelas que deveriam flutuar" no vault de inspirações, 2026-11-17). As duas
-- listas ficam no arquivo do app (hyprland/apps/obsidian.lua). Exceção: a
-- principal da Steam vai ao tiling por evento, porque o popup de inicialização
-- tem o mesmo título inicial (hyprland/apps/steam.lua).

-- tamanho fixo (875 × 600): mpv, imv e outros visualizadores, quando instalados
-- (descomente também a definição em hyprland/tags.lua)
-- tagged_rule("float_small", { "^(mpv|imv)$" }, "class")

-- popups do XWayland (menus da Steam e de jogos): sem blur, sem sombra, sem
-- escurecer, opacos e com cantos pequenos (Caelestia). R9
tagged_rule("xwl_popup", {
	{ xwayland = true, title = "win[0-9]+" },
	{ xwayland = true, title = "^$", class = "^$", initial_title = "^$", initial_class = "^$" },
	{ class = "^steam$", title = "^$" },
})

-- Tiling, mesmo que outra tag ou o próprio app peça para flutuar (a definição
-- vem depois das de flutuar, e a última regra vence):
-- navegadores Chromium (Chrome, Brave, Edge, Vivaldi), cujos web apps nascem
-- flutuando (Omarchy). Q10
-- Menos o picture-in-picture, que tem a classe do navegador e flutua fixado
-- (hyprland/apps/pip.lua, F.PIP_TITLE): com a tag, ia para o tiling e perdia o pin.
tagged_rule("tile", { { class = CHROMIUM, title = "negative:" .. F.PIP_TITLE } })

-- workspaces especiais: as classes vêm da tabela toggles do variables.lua.
-- Tag <especial>_app, uma por especial (music_app, sysmon_app, console_app).
for special, apps in pairs(vars.toggles) do
	for _, app in pairs(apps) do
		tagged_rule(special .. "_app", { F.exact_regex(app.classes) }, "class")
	end
end

-- ===== Pop-out (SUPER+P, hyprland/keybinds.lua) =====
-- O Hyprland leva a janela flutuante a outro monitor na mesma distância da
-- origem, e ela cairia fora do centro ou fora da tela menor. A janela com a tag
-- "pop" é recentralizada depois de chegar (Omarchy, pop.lua): o evento vem antes
-- da mudança, por isso o timer.
---@param w? HL.Window
---@param ws? HL.Workspace
---@return boolean
local function popped_to_other_monitor(w, ws)
	return w ~= nil
		and ws ~= nil
		and w.monitor ~= nil
		and ws.monitor ~= nil
		and w.monitor.id ~= ws.monitor.id
		and F.has_tag(w, "pop")
end

hl.on("window.move_to_workspace", function(w, ws)
	if not popped_to_other_monitor(w, ws) then
		return
	end
	local sel = F.selector(w)
	F.later(function()
		hl.dispatch(hl.dsp.window.center({ window = sel }))
	end)
end)
