-- Monitores. Os nomes das conexões ficam em variables.lua (screens); o
-- utils/workspaces.lua usa a mesma tabela para a ordem dos blocos de
-- workspaces. Os scripts tiram daqui o nome da TV e ligam e desligam a TV
-- pelo tv_on e pelo tv_off (veja o fim).
local F = require("utils.functions")
local screens = require("variables").screens

local M = {}

-- Layout (posições lógicas, em pixels depois da escala e da rotação):
--
--                   [ TV 1920x1080 ]          TV 4K com escala 2, centrada em cima do QHD
--   [ Full HD  ]
--   [ vertical ] [   QHD 2560x1440    ]       1080x1920, com a base alinhada à do QHD
--   [          ] [                    ]       (assim estão na mesa)
--
-- A posição usa o tamanho já com escala e rotação (wiki, positioning): o
-- vertical ocupa 1080 de largura. Mudou um tamanho, refaça as contas daqui.
--
-- O QHD fica na origem (0x0), e as outras telas em volta, com coordenadas
-- negativas (wiki, positioning). Janela que acabou de abrir ainda está no
-- (0,0) do layout, e o jogo do Wine pede o ponteiro no canto dela, em (1,1);
-- o Hyprland leva o ponteiro ao ponto válido mais próximo (closestValid, em
-- PointerManager.cpp do 0.57). Com o vertical em 0x600, o mais próximo era o
-- canto dele, e o cursor e o foco iam para lá (captura de 2026-12-22: cursor
-- em 1,601 com o QHD já sendo o (0,0) do X11). Com o QHD na origem, o (1,1)
-- é dentro dele.
local QHD_POSITION = "0x0" -- a origem: embaixo da TV, à direita do vertical
local VERTICAL_POSITION = "-1080x-480" -- 1440 - 1920: base alinhada à do QHD
local TV_POSITION = "320x-1080" -- (2560 - 1920) / 2: centrada sobre o QHD
-- O modo da TV (4K de maior taxa) quem escolhe é o tv-toggle, pela lista do driver.
local TV_SCALE = 2

--- A TV, se estiver ligada agora
---@return HL.Monitor?
local function active_tv()
	for _, m in ipairs(hl.get_monitors() or {}) do
		if m.name == screens.tv then
			return m
		end
	end
end

-- TV em cima. Em espera ela continua "conectada" pelo HDMI, então começa
-- desativada e o tv-toggle a liga. Num reload da config, se ela já estiver
-- ligada, continua ligada no modo de agora (sem isto, o reload a desligava).
-- Posição e escala vêm das constantes, como no tv_on: mudou uma delas, o
-- reload já aplica. width e height são o tamanho em pixels do modo (o campo
-- mode do objeto traz o tamanho lógico, já dividido pela escala).
local tv = active_tv()
if tv then
	hl.monitor({
		output = screens.tv,
		mode = string.format("%dx%d@%.3f", tv.width, tv.height, tv.refresh_rate),
		position = TV_POSITION,
		scale = TV_SCALE,
	})
else
	hl.monitor({
		output = screens.tv,
		disabled = true,
		-- bitdepth = 10, -- só se precisar: algumas capturas não aceitam 10 bits
	})
end

-- QHD, o principal. 240 Hz é a maior taxa que ele anuncia no EDID (hyprctl
-- monitors all); sem modo, o Hyprland escolhia o preferido, de 60 Hz
hl.monitor({
	output = screens.qhd,
	mode = "2560x1440@240",
	position = QHD_POSITION,
	scale = 1,
	-- HDR só na TV, como no Full HD abaixo: o HDR de monitor é ruim perto do da
	-- OLED. Com -1, o Hyprland nunca liga HDR aqui, nem para um jogo pedindo
	supports_hdr = -1,
})

-- Full HD na vertical, à esquerda do QHD. transform 1 = girado 90° (wiki):
-- se a imagem ficar de cabeça para baixo, troque por 3 (270°)
hl.monitor({
	output = screens.vertical,
	mode = "1920x1080@144",
	position = VERTICAL_POSITION,
	scale = 1,
	transform = 1,
	-- HDR só na TV: este monitor anuncia HDR, mas é da classe DisplayHDR 400
	-- (400 nits pelo EDID), e a ArchWiki avisa que telas assim dão HDR ruim.
	-- Com -1, o Hyprland nunca liga HDR aqui, nem para um jogo pedindo
	supports_hdr = -1,
})

-- Tela principal do X11: o QHD. O X11 põe as telas lado a lado na ordem dos
-- conectores, sem olhar as posições daqui (MonitorPositionController.cpp do
-- Hyprland 0.57): o (0,0) é a primeira tela ligada. O QHD fica no DP-2, antes
-- do vertical (DP-3), para ser ele o (0,0) (variables.lua); com a TV ligada,
-- o HDMI-A-1 vem antes de todos, e o (0,0) passa a ser a TV. A marca de
-- principal não move o (0,0), mas é por ela que jogos e apps X11 em tela
-- cheia escolhem a tela e a resolução. Receita do FAQ do Hyprland
-- ("Fullscreen applications open with secondary monitor's resolution"). O
-- jogo que se posiciona pelo (0,0), como o do Vodka, segue a primeira tela
-- (hyprland/games/placement.lua, regra game-workspace).
-- A janela inicial da Steam também se centraliza pela tela principal: sem ela,
-- abria fora do centro do QHD (visto em 2026-12-20).
-- Na partida, o XWayland pode ainda não ter subido ou não listar o QHD. O
-- código de saída do xrandr não serve de prova: com uma tela que ele não
-- conhece, avisa "not found", sai com 0 e ainda desmarca a principal. Por isso
-- o laço confere a marca (*) no --listmonitors e tenta por até 30 s; não
-- conseguindo, deixa um aviso no journal (journalctl --user -t hypr-x11-primary).
-- Roda pelo monitor.added, que cobre a partida e a TV: a config carrega antes
-- de as telas conectarem, e cada tela emite o evento ao conectar
-- (output/Monitor.cpp, onConnect). Uma tela que entra (a TV) pode trocar a
-- ordem; espera 2 s porque o XWayland recria as telas dele no tempo dele, e
-- logo no evento o laço veria a marca de antes e sairia cedo. Pacote: xorg-xrandr
local X11_PRIMARY_CMD = string.format(
	"for i in $(seq 30); do xrandr --output %s --primary 2>/dev/null;"
		.. " xrandr --listmonitors 2>/dev/null | grep -q '[*]%s ' && exit 0; sleep 1; done;"
		.. " logger -t hypr-x11-primary '%s não virou a tela principal do X11'",
	screens.qhd,
	screens.qhd,
	screens.qhd
)
hl.on("monitor.added", function()
	hl.exec_cmd("sleep 2; " .. X11_PRIMARY_CMD)
end)

-- Áudio HDMI de acordo com as telas: com a TV ligada, a saída dela aparece no
-- Noctalia e vira a padrão; desligada, some e o som volta ao Monitor
-- (~/.local/bin/audio-screens-sync, que lê o estado pelo hyprctl). Os dois
-- eventos saem ao ligar e desligar a TV pela regra (MonitorRuleManager.cpp do
-- Hyprland 0.57), e o added também na partida. Espera 1 s porque, no removed, a
-- TV pode ainda aparecer no hyprctl.
for _, event in ipairs({ "monitor.added", "monitor.removed" }) do
	hl.on(event, function()
		hl.exec_cmd("sleep 1; " .. F.bin .. "audio-screens-sync")
	end)
end

-- Qualquer outra tela (e a VM): resolução preferida, posição automática
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.config({
	-- Jogos XWayland em resolução nativa na TV (sem ampliação borrada)
	xwayland = { force_zero_scaling = true },
	-- VRR (G-Sync) só em tela cheia com conteúdo "game" ou "video" (a definição
	-- da tag game, hyprland/games/rules.lua, marca content = "game"); navegador em
	-- tela cheia não pisca. O content só vale na abertura da janela (efeito
	-- estático), então o jogo que ganha a tag depois fica sem VRR: o nativo da
	-- Steam, por evento (limite aceito em 2026-12-02). O vrr = 2 (toda tela
	-- cheia) apagou telas e tirou vídeo da tela cheia no Omarchy (#21178)
	misc = { vrr = 3 },
	render = {
		-- HDR: a tela troca para HDR sozinha quando um jogo HDR fica em tela cheia,
		-- e volta ao SDR ao sair (o desktop continua em SDR). Os jogos pedem HDR
		-- pelo script ~/.local/bin/hdr (GE-Proton) ou pelo gamescope com
		-- --hdr-enabled. O 1 é o padrão; fica explícito por ser parte do HDR
		cm_auto_hdr = 1,
		-- Direct scanout (o jogo vai direto à tela, sem o Hyprland compor) só
		-- para conteúdo "game", com o mesmo limite do VRR acima. O 1 (toda tela
		-- cheia) faz a tela piscar em preto ao entrar e sair, também na NVIDIA
		-- (Omarchy, #21211). Volte para 0 se houver artefatos
		direct_scanout = 2,
	},
	-- o gamescope espera a tela já em HDR antes de abrir; sem isto, a troca
	-- automática pode dar tela branca e piscar (doc do Hyprland, quirks)
	quirks = { prefer_hdr = 2 },
})

-- ===== Para os scripts =====
-- Ligar e desligar a TV (tv-toggle):
--   hyprctl eval "require('hyprland.monitors').tv_on('3840x2160@143.99')"
-- disabled = false é obrigatório: sem ele, a regra disabled = true de cima
-- continua valendo.

---@param mode? string ex.: "3840x2160@143.99"; sem ele, o preferido
function M.tv_on(mode)
	hl.monitor({
		output = screens.tv,
		disabled = false,
		mode = mode or "preferred",
		position = TV_POSITION,
		scale = TV_SCALE,
	})
end

function M.tv_off()
	hl.monitor({ output = screens.tv, disabled = true })
end

-- Nome da TV para os scripts em shell (tv-toggle, hdr, steam-bigpicture):
-- o hyprctl eval não devolve valores, então o Lua grava um arquivo que eles
-- leem com source. Só a TV: é a única tela que os scripts procuram pelo nome.
-- Regravado a cada carga da config; a fonte continua sendo o variables.lua.
local env = io.open(F.runtime_file("hypr-screens.env"), "w")
if env then
	env:write(string.format("TV='%s'\n", screens.tv or ""))
	env:close()
end

return M
