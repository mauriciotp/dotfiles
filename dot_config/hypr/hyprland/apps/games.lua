-- Jogos: a lista diz quem recebe a tag "game"; a definição diz o que a tag
-- faz (o padrão de tags do hyprland/rules.lua). Sem eventos, como no CachyOS
-- (github.com/CachyOS/cachyos-hyprland-settings, config/windowrules.conf).
-- Os jogos vão para o 10 da tela em foco (SUPER+0), um workspace só deles.
-- Assim o jogo nunca cai em cima do Big Picture (só cabe uma janela em tela
-- cheia por workspace). O gamescope ganha os efeitos de jogo, mas fica onde
-- abriu: o Big Picture no gamescope (steam-bigpicture) nasce no workspace que a
-- tela pedida mostra (decisão de 2026-11-18).
local F = require("utils.functions")

-- Quem recebe a tag. Jogo novo: acrescente a classe, exatamente como o
-- hyprctl clients mostra. As regras diferenciam maiúsculas.
F.tagged_rule("game", {
	"^steam_app_.*$", -- Steam
	"^gamescope$",
	"^.*\\.exe$", -- Proton do Heroic/Lutris
	"^dev\\.magicbean\\.Longshot$", -- recomp: Zelda: Ocarina of Time (Longshot)
}, "class")

-- Mario Kart World (mkw-recomp): o launcher e o jogo são a mesma janela, que
-- some e volta quando o jogo começa (o workspace é decidido de novo). Só o
-- título diferencia (visto em 2026-11-23):
--   launcher  "Mario Kart World", em janela
--   jogo      "MKW Recomp", em tela cheia
-- Assim o launcher abre onde você está e só o jogo vai para o 10.
F.tagged_rule("game", {
	{ class = "^mkw-recomp$", title = "^MKW Recomp$" },
})

-- Emulador (Lichii): só a janela principal com um jogo rodando, pelo título,
-- que ganha o nome do jogo (visto em 2026-11-13):
--   sem jogo  "Lichii | build-160 | Clang 23.1.6"
--   com jogo  "Lichii | build-160 | Clang 23.1.6 | Donkey Kong Bananza (64-bit) | Nvidia"
-- A tag é dinâmica: vale quando o título muda. O workspace não: a regra de
-- workspace só olha o título de quando a janela abriu (wiki do Hyprland,
-- window-rules, "Static effects"), e o Lichii abre sem o nome do jogo mesmo
-- quando o ES-DE já passa o jogo. Quem leva ao 10 é o evento logo abaixo.
F.tagged_rule("game", {
	{ class = "^Lichii$", title = "^Lichii( \\| [^|]+){4,}$" },
})

-- Lichii aberto com um jogo (-g <jogo>, o comando do ES-DE): quando o título
-- ganha o nome do jogo, a janela vai uma vez para o 10 da tela dela. Aberto
-- pelo menu (sem -g), fica onde está, e o jogo escolhido depois só ganha os
-- efeitos. O -g está na linha de comando da janela: o AppRun do AppImage é um
-- link direto para o binário (visto em 2026-12-01).
local W = require("utils.workspaces")
local lichii_moved = {}

---@param pid integer
---@return boolean
local function opened_with_game(pid)
	local f = io.open("/proc/" .. pid .. "/cmdline", "rb")
	if not f then
		return false
	end
	local cmdline = f:read("a")
	f:close()
	for arg in cmdline:gmatch("[^%z]+") do
		if arg == "-g" then
			return true
		end
	end
	return false
end

hl.on("window.title", function(w)
	if not w or w.class ~= "Lichii" or lichii_moved[w.address] then
		return
	end
	local _, separators = w.title:gsub(" | ", "")
	if separators < 4 or not opened_with_game(w.pid) then
		return
	end
	lichii_moved[w.address] = true
	local target = W.id(10, w.monitor)
	if w.workspace and w.workspace.id == target then
		return
	end
	hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(target), follow = true }))
end)

hl.on("window.destroy", function(w)
	if w then
		lichii_moved[w.address] = nil
	end
end)

-- Jogos do Proton pelo Wayland (o caminho do HDR, PROTON_ENABLE_WAYLAND=1): o
-- winewayland do GE-Proton marca a janela com a xdg_tag "proton-game" (visto no
-- winewayland.so, 2026-11-13), e a classe pode não ser nenhuma das de cima.
-- Pelo XWayland, que é o padrão, não há marca: valem as classes (Reddit, 2026-07)
F.tagged_rule("game", { { xdg_tag = "proton-game" } })

-- Nem todo .exe é jogo: instaladores, desinstaladores, atualizadores, os
-- launchers das lojas (Battle.net, EA, Ubisoft, GOG, Rockstar) e as ferramentas
-- do próprio Wine (winecfg, regedit etc., que o Heroic abre) também rodam pelo
-- Wine, e não devem ir para o 10 nem impedir a tela de apagar. Esta regra tira a
-- tag que a lista acima deu; vem depois dela e antes da definição. (?i): o Wine
-- mantém a caixa do nome do arquivo (Setup.exe, setup.exe). Launcher novo que
-- vire "jogo": acrescente o nome aqui.
hl.window_rule({
	name = "game-not-wine-tools",
	match = {
		class = [[(?i)^(.*(setup|install|unins|redist|update|launcher|crashreport).*|battle\.net|eadesktop|origin|upc|galaxyclient|socialclubhelper|winecfg|regedit|control|explorer|taskmgr|notepad|wineconsole|winefile|cmd)\.exe$]],
	},
	tag = "-game",
})

F.create_tag("game", {
	immediate = true, -- tearing permitido (chave geral em hyprland/general.lua)
	content = "game", -- liga o VRR e o direct scanout (hyprland/monitors.lua)
	-- a tela não apaga nem com o jogo em janela (o controle não conta como atividade)
	idle_inhibit = "always",
	-- sempre opaco, com ou sem foco: o inactive_opacity (variables.lua) deixaria
	-- o jogo translúcido sem foco, e o Hyprland teria de desenhar o que está
	-- atrás, com blur, e perderia o direct scanout
	opaque = true,
	-- continua desenhando quando você troca de workspace (o padrão é parar):
	-- a partida online e a captura do OBS não congelam. O ritmo sem foco é o
	-- misc.render_unfocused_fps (padrão 15 fps) (Mainstream, fork do end-4)
	render_unfocused = true,
})

-- o 10 da tela em foco, menos o gamescope (veja o topo)
F.window("game-workspace", { tag = "game", class = "negative:^gamescope$" }, { workspace = "r~10" })

-- O gamescope do steam-bigpicture vai para o workspace da tela pedida (recado
-- de até 30 s na global GAMESCOPE_TARGET, que o script grava pelo hyprctl
-- eval). Sem isto ele nascia na tela em foco quando a janela aparece: o script
-- põe o foco na TV, mas até o gamescope abrir (segundos) o foco pode ter
-- voltado ao monitor (o mouse ainda está lá) e ele abria no monitor com o
-- tamanho da TV. Sem recado (gamescope aberto à mão), fica onde abriu
local GAMESCOPE_HINT_TTL_SECONDS = 30

hl.on("window.open", function(w)
	if not w or w.class ~= "gamescope" then
		return
	end
	local hint = rawget(_G, "GAMESCOPE_TARGET")
	rawset(_G, "GAMESCOPE_TARGET", nil) -- o recado vale uma vez
	if type(hint) ~= "table" or not hint.ws or not hint.at or os.time() - hint.at > GAMESCOPE_HINT_TTL_SECONDS then
		return
	end
	if w.workspace and w.workspace.id == hint.ws then
		return
	end
	hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(hint.ws), follow = true }))
end)

-- splash e launcher de jogo da Steam (título vazio ao abrir): flutuam no centro (CachyOS)
F.window("game-splash", { class = "^steam_app_.*$", initial_title = "^$" }, { float = true, center = true })

-- jogo em tela cheia: o mouse não escapa para a outra tela
F.window("game-confine-pointer", { tag = "game", fullscreen = true }, { confine_pointer = true })

-- Cursor escondido no gamescope: dentro do Hyprland, quem desenha o cursor é o
-- Hyprland, com a imagem que o jogo pede (o gamescope aninhado só repassa a
-- imagem; ele mesmo só desenha com --force-grab-cursor, src/steamcompmgr.cpp
-- ShouldDrawCursor, 3.17.0). Então o -C do steam-bigpicture não esconde nada
-- num jogo que não esconde o próprio cursor. Com o gamescope em foco, o
-- Hyprland esconde o cursor depois de 3 s parado (cursor.inactive_timeout);
-- mexer o mouse o traz de volta. Fora dele, nunca some (o padrão, 0). O mouse
-- continua livre para ir à outra tela, ao contrário do --force-grab-cursor
-- (tirado em 2026-11-23).
local GAMESCOPE_CURSOR_TIMEOUT = 3

---@param w? HL.Window
local function cursor_timeout_for(w)
	local timeout = (w and w.class == "gamescope") and GAMESCOPE_CURSOR_TIMEOUT or 0
	hl.config({ ["cursor.inactive_timeout"] = timeout })
end

hl.on("window.active", cursor_timeout_for)
-- um reload volta a opção ao padrão: reaplica para a janela em foco
hl.on("config.reloaded", function()
	cursor_timeout_for(hl.get_active_window())
end)
