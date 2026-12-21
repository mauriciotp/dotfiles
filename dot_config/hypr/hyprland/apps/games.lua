-- Jogos: a lista diz quem recebe a tag "game"; a definição diz o que a tag
-- faz (o padrão de tags do hyprland/rules.lua), por regras, como no CachyOS
-- (github.com/CachyOS/cachyos-hyprland-settings, config/windowrules.conf).
-- Eventos só onde a regra não alcança (mais abaixo): o Lichii aberto pelo
-- ES-DE e o jogo rodando nele, os jogos nativos da Steam, a regra do
-- workspace registrada de novo quando o foco ou as telas mudam, a conferência
-- do workspace com um launcher aberto e o cursor. A volta ao launcher quando
-- o jogo fecha é de apps/launchers.lua.
-- Onde o jogo abre: no 10 da tela (SUPER+0), um workspace só dos jogos; com um
-- launcher aberto (o Big Picture, o ES-DE; apps/launchers.lua), no 10 da tela
-- dele: só cabe uma janela em tela cheia por workspace, e o jogo tiraria a do
-- launcher. O gamescope ganha os efeitos de jogo, mas é um launcher e fica fora
-- do 10. (O modo "current" do Omarchy, o jogo flutuando no workspace em foco,
-- saiu em 2026-12-18: sem uso desde 2026-12-17, dobrava os caminhos de cada
-- evento.)
local F = require("utils.functions")
local W = require("utils.workspaces")
local L = require("hyprland.apps.launchers")

-- Classe do Lichii, como o hyprctl clients mostra: texto nos eventos, regex nas
-- regras
local LICHII = "Lichii"
local LICHII_CLASS = F.exact_regex({ LICHII })

-- Quem recebe a tag. Jogo novo: acrescente a classe, exatamente como o
-- hyprctl clients mostra. As regras diferenciam maiúsculas.
F.tagged_rule("game", {
	"^steam_app_.*$", -- Steam (o launcher do Battle.net sai em game-not-wine-tools)
	-- Proton aberto por outro launcher (Epic, Lutris, Heroic com o Proton da
	-- Valve): o Proton dá essa classe à janela (Omarchy, #21283)
	"^steam_proton$",
	"^gamescope$",
	-- Proton do Heroic: a classe é o nome do .exe (brothers.exe com o GE-Proton,
	-- visto em 2026-12-02), e não o steam_proton que o Omarchy cita
	"^.*\\.exe$",
	"^dev\\.magicbean\\.Longshot$", -- recomp: Zelda: Ocarina of Time (Longshot)
}, "class")

-- Jogo que se declara jogo pelo Wayland (content-type "game"), sem precisar de
-- lista (Omarchy). Como é regra, vale já na abertura e o jogo vai para o 10.
-- Menos o Lichii, que ganha o content por regra (lichii-content, abaixo): esta
-- regra enxerga o content dado por outra, antes ou depois dela
-- (WindowRuleApplicator.cpp do Hyprland 0.57, readStaticRules; testado num
-- Hyprland aninhado, 2026-12-02), e o Lichii viraria jogo já na biblioteca
F.tagged_rule("game", { { content = "game", class = "negative:" .. LICHII_CLASS } })

-- Mario Kart World (mkw-recomp): o launcher e o jogo são a mesma janela, que
-- some e volta quando o jogo começa (o workspace é decidido de novo). Só o
-- título diferencia (visto em 2026-11-23):
--   launcher  "Mario Kart World", em janela
--   jogo      "MKW Recomp", em tela cheia
-- Assim o launcher abre onde você está e só o jogo vai para o 10.
F.tagged_rule("game", {
	{ class = "^mkw-recomp$", title = "^MKW Recomp$" },
})

-- O content "game" (VRR e direct scanout, hyprland/monitors.lua) só vale se a
-- janela já o tem ao abrir, e a tag game do Lichii vem depois, pelo título
-- (evento window.title, mais abaixo).
-- Então toda janela do Lichii o recebe na abertura, sem a tag: os dois só
-- ligam em tela cheia, e no Lichii a tela cheia é o jogo rodando (a biblioteca
-- e os diálogos ficam em janela)
F.window("lichii-content", { class = LICHII_CLASS }, { content = "game" })

-- Jogos do Proton pelo Wayland (o caminho do HDR, PROTON_ENABLE_WAYLAND=1): o
-- winewayland do GE-Proton marca a janela com a xdg_tag "proton-game" (visto no
-- winewayland.so, 2026-11-13), e a classe pode não ser nenhuma das de cima.
-- Pelo XWayland, que é o padrão, não há marca: valem as classes (Reddit, 2026-07)
F.tagged_rule("game", { { xdg_tag = "proton-game" } })

-- Lichii aberto já com o jogo (-g <jogo>, o comando do ES-DE): vai para o 10
-- da tela do ES-DE; aberto pelo menu, fica onde está, e o jogo escolhido depois só
-- ganha os efeitos. A regra de workspace não serve: ela só olha o título de
-- quando a janela abre, e o Lichii abre sem o nome do jogo (wiki do Hyprland,
-- window-rules, "Static effects"). Então decide na abertura, pela linha de
-- comando do processo (o AppRun do AppImage é um link direto para o binário,
-- os argumentos chegam inteiros; visto em 2026-12-01). Toda janela do processo
-- vai para o 10 (avisos e diálogos do Lichii são janelas próprias); só a
-- primeira muda a tela.
--
-- O estado fica nas próprias janelas, em tags dadas pelo dispatcher: elas
-- sobrevivem ao reload da config, que zera o Lua (TagKeeper.cpp do Hyprland
-- 0.57; ideia do Omarchy, que guarda a transparência e o jogo nativo assim), e
-- morrem com a janela, sem limpeza.
local LICHII_ESDE = "lichii_esde" -- janela de um Lichii aberto com -g

---@param w HL.Window
---@param tag string "+nome" ou "-nome"
local function tag_window(w, tag)
	hl.dispatch(hl.dsp.window.tag({ tag = tag, window = F.selector(w) }))
end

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

--- Um jogo rodando: o título não é mais o de quando a janela abriu. O Lichii
--- abre com o título da biblioteca, e o jogo acrescenta o nome dele (versão
--- 2026.12.1, vista em 2026-12-18; o registro de eventos mostra a janela
--- aparecendo já como "Lichii 2026.12.1"):
---   sem jogo  "Lichii 2026.12.1"
---   com jogo  "Lichii 2026.12.1 | Donkey Kong Bananza (64-bit) | 3.2.0 | Nvidia"
--- Não depende do formato, que muda entre versões (até o build-160 era "Lichii
--- | build-160 | Clang 23.1.6"; contar separadores quebrou em 2026-12-18). Se
--- uma versão abrir a janela com outro título e trocá-lo antes do jogo, a
--- biblioteca vira "jogo": ganha os efeitos sem precisar, e a volta ao launcher
--- fica para quando a janela fechar (apps/launchers.lua)
---@param w HL.Window
---@return boolean
local function running_game(w)
	return w.initial_title ~= nil and w.title ~= w.initial_title
end

---@param match fun(w: HL.Window): boolean
---@return HL.Window?
local function find_window(match)
	for _, w in ipairs(hl.get_windows() or {}) do
		if match(w) then
			return w
		end
	end
end

--- Tela da última janela em foco que não é jogo: onde se clicou para abrir o
--- jogo (o launcher do Vodka, a Steam, um terminal). É ela que decide o 10 do
--- jogo, e não a tela em foco quando a janela abre: o jogo do Wine pode puxar
--- o foco para outra tela antes disso (veja a regra game-workspace, mais
--- abaixo, onde ela é atualizada)
---@type HL.Monitor?
local last_non_game_monitor

--- O 10 da tela do launcher usado por último (quem abriu o jogo), se há um
--- aberto: com o foco ou o mouse na outra tela, o jogo iria para o 10 dela.
--- Senão, o 10 da tela da última janela que não é jogo (acima) e, sem ela, o
--- da tela da própria janela
---@param w HL.Window
---@return integer
local function game_workspace(w)
	local from = L.last_used()
	return W.id(W.GAMES_SLOT, from and from.monitor or last_non_game_monitor or w.monitor)
end

--- Manda a janela ao 10 do jogo (game_workspace), se ela ainda não está lá
---@param w HL.Window
---@param follow boolean o foco vai junto
local function send_to_games(w, follow)
	local target = game_workspace(w)
	if w.workspace and w.workspace.id == target then
		return
	end
	hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(target), follow = follow }))
end

hl.on("window.open", function(w)
	if not w or w.class ~= LICHII or not opened_with_game(w.pid) then
		return
	end
	local pid, address = w.pid, w.address
	local first = not find_window(function(o)
		return o.pid == pid and o.address ~= address and F.has_tag(o, LICHII_ESDE)
	end)
	tag_window(w, "+" .. LICHII_ESDE)
	send_to_games(w, first)
end)

-- A janela do jogo é a que ganha o nome do jogo no título, e não a primeira do
-- processo: o Lichii pode abrir um diálogo antes dela (Vulkan, firmware;
-- main_window.cpp do Lichii). Quando o título perde o jogo, o jogo acabou: o
-- Lichii volta à biblioteca, fora da tela cheia, por uns segundos antes de
-- fechar (visto em 2026-12-01); o foco volta ao launcher (o ES-DE) quando a
-- janela fecha.
--
-- Toda janela do Lichii (pelo ES-DE ou pelo menu) ganha e perde a tag game
-- aqui, pelo dispatcher: a tag pelo dispatcher reavalia as regras de tag, e a
-- definição (create_tag, abaixo) traz os efeitos (ConfigActions.cpp do
-- Hyprland 0.57, tag). Como as de dispatcher, ela sobrevive ao reload. Depois
-- do evento (F.later): ele sai antes de o Hyprland terminar a mudança de
-- título (Window.cpp, onUpdateMeta; testado num Hyprland aninhado, 2026-12-02).
-- O jogo parado sem fechar (Emulation → Stop) só tira a tag: o foco fica na
-- biblioteca, no 10. O ES-DE espera o processo do Lichii terminar e fica preto
-- até lá (visto em 2026-12-18), então a volta a ele é só quando o Lichii fecha
-- (apps/launchers.lua)
hl.on("window.title", function(w)
	if not w or w.class ~= LICHII then
		return
	end
	local sel = F.selector(w)
	F.later(function()
		local lichii = hl.get_window(sel) -- nil se ela fechou nesse meio-tempo
		if not lichii then
			return
		end
		local running = running_game(lichii)
		if running == F.has_tag(lichii, "game") then
			return
		end
		tag_window(lichii, (running and "+" or "-") .. "game")
	end)
end)

-- Jogos nativos da Steam (Linux): mantêm a classe deles, e não steam_app_*,
-- então nenhuma classe de cima os pega. A Steam exporta SteamGameId para todo
-- processo que abre (Omarchy, default/hypr/apps/steam.lua): uma janela de um
-- jogo da Steam ganha a tag game e vai para o 10, como as do Proton. A regra
-- game-workspace não serve: ela só vale na abertura, e a tag vem depois.
-- Diferente do Omarchy, sem tela cheia forçada (o jogo decide). A tag pelo
-- dispatcher (estática) não apaga as dinâmicas das regras, que voltam na hora
-- (testado num Hyprland aninhado, 2026-12-01).
--
-- Atalho não-Steam (o ES-DE, o Lichii aberto por ele) também recebe o
-- SteamGameId, mas com os bits altos ligados (appid << 32 | 0x02000000,
-- visto em 2026-12-01: 14023878694687211520); jogo da loja tem o appid,
-- abaixo de 2^32. O id de atalho não cabe num inteiro com sinal: compara o
-- tamanho antes de converter. Ficam de fora também as janelas que já são
-- jogo ou launcher pelas regras (as tags já existem na abertura), a Steam, o
-- Lichii (caminho próprio, acima) e as com a tag browser ou terminal
-- (hyprland/rules.lua), abertas de dentro do jogo, que herdam a variável.
--
-- Quando decidir: muitos jogos abrem pequenos, flutuando, e só depois pedem a
-- tela cheia (o Half-Life, SDL pelo XWayland: 640x480 e, no mesmo segundo,
-- 1920x1080; visto em 2026-12-01). Na abertura, vale a janela que não flutua,
-- que já está em tela cheia ou que ocupa ao menos metade da tela; as outras
-- ficam de candidatas até entrar em tela cheia. Toda janela do jogo vai para o
-- 10 na abertura (diálogos e launchers do jogo também: são dele); a tag, não:
-- jogo que fica em janela pequena fica sem ela (limite aceito).
--
-- Classes do Proton e do Wine (padrão de Lua): ficam de fora mesmo sem a tag
-- game, que o game-not-wine-tools tira dos instaladores e do Battle.net (mais
-- abaixo). Sem isto, um instalador aberto pela Steam, com o SteamGameId do
-- jogo, viraria jogo nativo
local WINE_CLASSES = { "^steam_app_", "%.exe$" }

--- Janela de jogo, e não um diálogo ou launcher pequeno
---@param w HL.Window
---@return boolean
local function game_sized(w)
	if not w.floating or F.is_fullscreen(w) then
		return true
	end
	local m = w.monitor
	if not (w.size and m and m.scale and m.scale > 0) then
		return false
	end
	local width, height = F.screen_size(m)
	return w.size.x >= width / 2 and w.size.y >= height / 2
end

---@param pid integer
---@return boolean
local function steam_store_game(pid)
	local f = pid and pid > 0 and io.open("/proc/" .. pid .. "/environ", "rb")
	if not f then
		return false
	end
	local env = "\0" .. (f:read("a") or "")
	f:close()
	local id = env:match("%zSteamGameId=(%d+)%z")
	return id ~= nil and #id <= 10 and tonumber(id) > 0 and tonumber(id) < 2 ^ 32
end

local STEAM_CANDIDATE = "steam_candidate" -- janela de jogo da Steam ainda pequena (tag, como as do Lichii)

--- Janela de um jogo da loja da Steam, fora as que já têm regra
---@param w HL.Window
---@return boolean
local function steam_game_window(w)
	if F.has_tag(w, "game") or L.is_launcher(w) or F.has_tag(w, "browser") or F.has_tag(w, "terminal") then
		return false
	end
	local class = w.class or ""
	if class == "steam" or class == LICHII then
		return false
	end
	for _, pattern in ipairs(WINE_CLASSES) do
		if class:find(pattern) then
			return false
		end
	end
	return steam_store_game(w.pid)
end

---@param w HL.Window
local function make_game(w)
	if F.has_tag(w, STEAM_CANDIDATE) then
		tag_window(w, "-" .. STEAM_CANDIDATE)
	end
	tag_window(w, "+game")
end

-- Na abertura, toda janela do jogo vai para o 10, mesmo pequena: aberto pelo
-- Big Picture, o jogo entraria em tela cheia no workspace dele e tiraria a
-- tela cheia do Big Picture (só cabe uma por workspace; visto em 2026-12-01).
-- A tag vem já, se a janela tem tamanho de jogo; senão, quando ela entrar em
-- tela cheia (muitos jogos abrem pequenos e só depois pedem a tela cheia)
hl.on("window.open", function(w)
	if not w or not steam_game_window(w) then
		return
	end
	send_to_games(w, true)
	if game_sized(w) then
		make_game(w)
	else
		tag_window(w, "+" .. STEAM_CANDIDATE)
	end
end)

hl.on("window.fullscreen", function(w)
	if w and F.has_tag(w, STEAM_CANDIDATE) and F.is_fullscreen(w) then
		make_game(w)
	end
end)

-- Nem todo .exe é jogo: instaladores, desinstaladores, atualizadores, os
-- launchers das lojas (Battle.net, EA, Ubisoft, GOG, Rockstar) e as ferramentas
-- do próprio Wine (winecfg, regedit etc., que o Heroic abre) também rodam pelo
-- Wine, e não devem ir para o 10 nem impedir a tela de apagar. Esta regra tira a
-- tag que a lista acima deu; vem depois dela e antes da definição. (?i): o Wine
-- mantém a caixa do nome do arquivo (Setup.exe, setup.exe). O Battle.net
-- aberto pela Steam tem a classe steam_app_battlenet (Omarchy), que a lista
-- pega pelo steam_app_. Launcher novo que vire "jogo": acrescente o nome aqui.
hl.window_rule({
	name = "game-not-wine-tools",
	match = {
		class = [[(?i)^((.*(setup|install|unins|redist|update|launcher|crashreport).*|battle\.net|eadesktop|origin|upc|galaxyclient|socialclubhelper|winecfg|regedit|control|explorer|taskmgr|notepad|wineconsole|winefile|cmd)\.exe|steam_app_battlenet)$]],
	},
	tag = "-game",
})

-- Battle.net pela Steam (Proton, classe steam_app_battlenet; Omarchy,
-- default/hypr/apps/battlenet.lua). O launcher flutua no tamanho e no lugar
-- que ele mesmo guarda (o menu da bandeja tem o mesmo título, então sem
-- tamanho aqui) e ignora o pedido de tela cheia, que brigava com o flutuar.
-- O suppress_event troca o "maximize" geral (hyprland/rules.lua), por isso
-- ele volta à lista. O instalador fica sem borda, blur e sombra, para a
-- moldura da Blizzard não ficar dentro de outra
F.window("battlenet", { class = "^steam_app_battlenet$", title = "^Battle\\.net$" }, {
	float = true,
	suppress_event = "fullscreen maximize",
})
F.window("battlenet-setup", { class = "^steam_app_battlenet$", title = "^Battle\\.net Setup$" }, {
	decorate = false,
	no_blur = true,
	no_shadow = true,
})

F.create_tag("game", {
	immediate = true, -- tearing permitido (chave geral em hyprland/general.lua)
	-- liga o VRR e o direct scanout (hyprland/monitors.lua), mas só para quem já
	-- tem a tag quando a janela abre: o content é estático (Window.cpp do
	-- Hyprland 0.57) e o set_prop não o muda. O jogo nativo da Steam, que ganha a
	-- tag depois, fica sem os dois; o Lichii ganha o content pela regra
	-- lichii-content, acima
	content = "game",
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

-- Onde o jogo abre (veja o topo), menos o gamescope e o Lichii, que têm
-- caminho próprio (o gamescope é launcher, apps/launchers.lua; o Lichii com -g
-- segue o ES-DE).
--
-- Por regra, para a janela já nascer no lugar: no 10 da tela onde se clicou
-- para abrir o jogo (last_non_game_monitor, no topo). Com o r~10, a regra
-- usava a tela em foco quando a janela abre, e o jogo do Wine puxa o foco: o
-- Vodka abre uma janela no QHD, o foco pula sozinho para o vertical e a janela
-- do jogo nasce lá, no 20 (socket de eventos, 2026-12-19). Suspeita, sem
-- prova: o Wine põe a janela a partir do (0,0) do X11, que é a tela mais à
-- esquerda (a janela nasceu em x=-1472 com 2552 de largura, colada à borda
-- direita do vertical); o xrandr --primary (hyprland/monitors.lua) não muda
-- isso.
--
-- A regra é estática, só vale na abertura, então o workspace é escrito por
-- extenso e a regra é registrada de novo quando a tela muda: o mesmo nome
-- substitui a anterior, e ela continua vendo a tag game das regras de antes
-- (testado num Hyprland aninhado, 2026-12-19). Sem tela conhecida (a partida
-- do Hyprland, antes do primeiro foco), vale o r~10.
local GAME_ELSEWHERE = { tag = "game", class = "negative:^(gamescope|" .. LICHII .. ")$" }
local game_rule_workspace ---@type string? o workspace que a regra usa agora

--- Registra a regra de novo se o 10 da tela guardada mudou
local function update_game_rule()
	local m = last_non_game_monitor
	local workspace = m and tostring(W.id(W.GAMES_SLOT, m)) or ("r~" .. W.GAMES_SLOT)
	if workspace == game_rule_workspace then
		return
	end
	game_rule_workspace = workspace
	F.window("game-workspace", GAME_ELSEWHERE, { workspace = workspace })
end

hl.on("window.active", function(w)
	if w and w.monitor and not F.has_tag(w, "game") then
		last_non_game_monitor = w.monitor
		update_game_rule()
	end
end)
--- A tela está ligada? hl.get_monitors() lista só as ligadas; uma que saiu
--- devolve nil no name (LuaMonitor.cpp do Hyprland 0.57)
---@param m? HL.Monitor
---@return boolean
local function monitor_on(m)
	local name = m and m.name
	for _, on in ipairs(hl.get_monitors() or {}) do
		if on.name == name then
			return true
		end
	end
	return false
end

-- os blocos de workspaces mudam com as telas (utils/workspaces.lua): o 10 de
-- uma tela pode mudar de id. Depois do evento (F.later), com os blocos novos.
-- A tela guardada que desligou (a TV pelo SUPER+ALT+O) vira a tela em foco:
-- sem bloco, o W.id devolvia o 10 cru, o do QHD, e o foco que cai num
-- workspace vazio não dispara o window.active que a trocaria
for _, event in ipairs({ "monitor.added", "monitor.removed" }) do
	hl.on(event, function()
		F.later(function()
			if not monitor_on(last_non_game_monitor) then
				last_non_game_monitor = hl.get_active_monitor()
			end
			update_game_rule()
		end)
	end)
end

-- Na carga da config (a partida e todo reload, que zera o Lua): a tela da
-- janela em foco, se não é jogo; senão, a tela em foco
local active = hl.get_active_window()
if active and active.monitor and not F.has_tag(active, "game") then
	last_non_game_monitor = active.monitor
else
	last_non_game_monitor = hl.get_active_monitor()
end
update_game_rule()

-- Confere, na abertura, o workspace dos jogos que ganham a tag por regra
-- (Proton, .exe, content), menos o gamescope e o Lichii (caminho próprio). A
-- regra não sabe se o Big Picture ou o ES-DE estão abertos: com eles, o jogo
-- vai para o 10 da tela deles (game_workspace), como os jogos nativos da Steam
-- (evento mais acima)
hl.on("window.open", function(w)
	if not F.has_tag(w, "game") or L.is_launcher(w) or w.class == LICHII then
		return
	end
	send_to_games(w, true)
end)

-- splash e launcher de jogo da Steam (título vazio ao abrir): flutuam no centro (CachyOS)
F.window("game-splash", { class = "^steam_app_.*$", initial_title = "^$" }, { float = true, center = true })

-- jogo em tela cheia: o mouse não escapa para a outra tela. Menos o gamescope:
-- ele tem a tag e abre em tela cheia (-f), e o mouse ficava preso nele (visto em
-- 2026-12-02); ali o mouse fica livre, como diz o comentário do cursor, abaixo
F.window("game-confine-pointer", { tag = "game", fullscreen = true, class = "negative:^gamescope$" }, {
	confine_pointer = true,
})

-- Cursor escondido no que se joga com o controle: com uma dessas janelas em
-- foco, o Hyprland esconde o cursor depois de 3 s parado
-- (cursor.inactive_timeout); mexer o mouse o traz de volta. Fora delas, vale o
-- da config (hoje o padrão, 0: nunca some). Num jogo jogado com o controle nada
-- mexe o mouse, e o cursor ficaria parado em cima da tela (Omarchy, #21619,
-- default/hypr/apps/games.lua; lá vale só para a tag game, e com 2 s).
--
-- Valem: toda janela da tag game e os launchers (o gamescope, o ES-DE e o Big
-- Picture; apps/launchers.lua), que também se navegam pelo controle.
--
-- O gamescope foi o primeiro caso: dentro do Hyprland, quem desenha o cursor é
-- o Hyprland, com a imagem que o jogo pede (o gamescope aninhado só repassa a
-- imagem; ele mesmo só desenha com --force-grab-cursor, src/steamcompmgr.cpp
-- ShouldDrawCursor, 3.17.0). Então o -C do steam-bigpicture não esconde nada
-- num jogo que não esconde o próprio cursor. O mouse continua livre para ir à
-- outra tela, ao contrário do --force-grab-cursor (tirado em 2026-11-23).
local GAME_CURSOR_TIMEOUT = 3

---@param w? HL.Window
---@return boolean
local function hides_cursor(w)
	return F.has_tag(w, "game") or L.is_launcher(w)
end

-- Muda a opção só quando o foco entra numa dessas janelas ou sai delas, e na
-- saída põe de volta o valor que a config tinha, lido ao entrar (Omarchy,
-- follow_focus do touchpad em default/hypr/apps/games.lua). nil: o foco não
-- está numa delas.
local configured_timeout = nil ---@type number?

---@param w? HL.Window
local function cursor_timeout_for(w)
	local hide = hides_cursor(w)
	if hide and configured_timeout == nil then
		configured_timeout = hl.get_config("cursor.inactive_timeout") or 0
		hl.config({ ["cursor.inactive_timeout"] = GAME_CURSOR_TIMEOUT })
	elseif not hide and configured_timeout ~= nil then
		hl.config({ ["cursor.inactive_timeout"] = configured_timeout })
		configured_timeout = nil
	end
end

hl.on("window.active", cursor_timeout_for)
-- a tag pode chegar com a janela já em foco: o Lichii vira game pelo título, e
-- o Big Picture ganha a launcher na mudança de título. As regras de tag são
-- reavaliadas nesse momento; só interessa a janela em foco
hl.on("window.update_rules", function(w)
	local active = hl.get_active_window()
	if w and active and w.address == active.address then
		cursor_timeout_for(active)
	end
end)
-- um reload zera o Lua e volta a opção ao valor da config (antes de rodar a
-- config de novo, toda opção volta ao padrão; ConfigManager.cpp do Hyprland
-- 0.57, reload): reaplica para a janela em foco
hl.on("config.reloaded", function()
	cursor_timeout_for(hl.get_active_window())
end)
