-- Jogos: a lista diz quem recebe a tag "game"; a definição diz o que a tag
-- faz (o padrão de tags do hyprland/rules.lua), por regras, como no CachyOS
-- (github.com/CachyOS/cachyos-hyprland-settings, config/windowrules.conf).
-- Eventos só onde a regra não alcança (mais abaixo): o Lichii aberto pelo ES-DE,
-- os jogos nativos da Steam, a volta ao ES-DE e ao Big Picture, o gamescope do
-- steam-bigpicture e o cursor no gamescope.
-- Onde o jogo abre: games_workspace em variables.lua. Em "slot" (padrão), no
-- 10 da tela (SUPER+0), um workspace só dos jogos; em "current" (como o
-- Omarchy), no workspace em foco, flutuando por cima da Steam, e o jogo pede a
-- tela cheia. Nos dois, com o Big Picture ou o ES-DE abertos o jogo vai para o 10 da
-- tela deles: só cabe uma janela em tela cheia por workspace, e o jogo tiraria a
-- deles. O gamescope ganha os efeitos de jogo, mas fica onde abriu: o Big
-- Picture no gamescope (steam-bigpicture) nasce no workspace que a tela pedida
-- mostra (decisão de 2026-11-18).
local F = require("utils.functions")
local W = require("utils.workspaces")
local IN_PLACE = require("variables").games_workspace ~= "slot"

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

-- Emulador (Lichii): só a janela principal com um jogo rodando, pelo título,
-- que ganha o nome do jogo (versão 2026.12.1, visto em 2026-12-18):
--   sem jogo  "Lichii 2026.12.1"
--   com jogo  "Lichii 2026.12.1 | Donkey Kong Bananza (64-bit) | 3.2.0 | Nvidia"
-- O título muda entre versões: até o build-160 era "Lichii | build-160 | Clang
-- 23.1.6" sem jogo (2 separadores) e com 4 rodando. Com 3 separadores e o texto
-- livre depois de "Lichii", o critério vale para os dois formatos.
-- A tag é dinâmica: vale quando o título muda, já com o jogo rodando. O
-- running_game, mais abaixo, usa o mesmo número de separadores.
local LICHII_GAME_SEPARATORS = 3
F.tagged_rule("game", {
	{ class = LICHII_CLASS, title = string.format("^Lichii[^|]*( \\| [^|]+){%d,}$", LICHII_GAME_SEPARATORS) },
})

-- O content "game" (VRR e direct scanout, hyprland/monitors.lua) só vale se a
-- janela já o tem ao abrir, e a tag game do Lichii vem depois, pelo título.
-- Então toda janela do Lichii o recebe na abertura, sem a tag: os dois só
-- ligam em tela cheia, e no Lichii a tela cheia é o jogo rodando (a biblioteca
-- e os diálogos ficam em janela)
F.window("lichii-content", { class = LICHII_CLASS }, { content = "game" })

-- Jogos do Proton pelo Wayland (o caminho do HDR, PROTON_ENABLE_WAYLAND=1): o
-- winewayland do GE-Proton marca a janela com a xdg_tag "proton-game" (visto no
-- winewayland.so, 2026-11-13), e a classe pode não ser nenhuma das de cima.
-- Pelo XWayland, que é o padrão, não há marca: valem as classes (Reddit, 2026-07)
F.tagged_rule("game", { { xdg_tag = "proton-game" } })

-- ES-DE e Lichii, como um console: o Big Picture fica sozinho no workspace
-- dele, em tela cheia; o ES-DE e o jogo vão para o 10 da tela. O ES-DE abre em
-- tela cheia (visto em 2026-12-01) e, no workspace do Big Picture, tirava a
-- tela cheia dele (só cabe uma por workspace). A Steam o abre como um jogo,
-- então ele vai para onde vão os jogos.
F.window("es-de-workspace", { class = "^es-de$" }, { workspace = "r~" .. W.GAMES_SLOT })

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
-- Os r~10 (regra do ES-DE e dos jogos) e W.id(10) caem no mesmo workspace: o
-- r~N pula os ids que uma regra de workspace prende a outra tela (Resolver.cpp
-- do Hyprland 0.57), e o utils/workspaces.lua prende cada id do bloco à sua.
-- Exceção: o r~N também pula os ids que estão agora em outra tela. Com um
-- workspace do monitor parado na TV, o r~10 do monitor daria 21: o ES-DE
-- (regra) iria para o 21 e o Lichii (W.id) para o 10, e a volta ao ES-DE
-- puxaria o foco para outro workspace. Raro; limite aceito (revisão de
-- 2026-12-02).
--
-- O estado fica nas próprias janelas, em tags dadas pelo dispatcher: elas
-- sobrevivem ao reload da config, que zera o Lua (TagKeeper.cpp do Hyprland
-- 0.57; ideia do Omarchy, que guarda a transparência e o jogo nativo assim), e
-- morrem com a janela, sem limpeza.
local LICHII_ESDE = "lichii_esde" -- janela de um Lichii aberto com -g
local LICHII_RUNNING = "lichii_running" -- janela com um jogo rodando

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

--- O título tem o nome do jogo (o mesmo critério da tag game, acima)
---@param w HL.Window
---@return boolean
local function running_game(w)
	local _, separators = (w.title or ""):gsub(" | ", "")
	return separators >= LICHII_GAME_SEPARATORS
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

--- A janela do ES-DE, se ele está aberto (o filtro class do get_windows casa
--- a classe exata; LuaBindingsQuery.cpp do Hyprland 0.57)
---@return HL.Window?
local function esde_window()
	return (hl.get_windows({ class = "es-de" }) or {})[1]
end

--- A janela do Big Picture: pelo título ou, por garantia, a janela da Steam em
--- tela cheia, que só pode ser ele. Com um jogo rodando, o título continua
--- "Steam Big Picture Mode" (visto com o Onimusha, 2026-12-02); a tela cheia
--- cobre um título diferente que não foi visto. Mais largo que o
--- is_big_picture do apps/steam.lua, que só aceita o título e serve para ver
--- quando a janela vira Big Picture
---@param o HL.Window
---@return boolean
local function big_picture_window(o)
	local titled = (o.title or ""):find("Big Picture", 1, true) ~= nil
	return o.class == "steam" and (titled or (o.fullscreen or 0) ~= 0)
end

--- O 10 da tela de quem abriu o jogo (o ES-DE ou o Big Picture), se ele está
--- aberto: com o foco ou o mouse na outra tela, o jogo iria para o 10 dela.
--- Senão, o 10 da tela da própria janela (a em foco)
---@param w HL.Window
---@param from? HL.Window a janela de quem abriu, nil se ele não está aberto
---@return integer
local function game_workspace(w, from)
	return W.id(W.GAMES_SLOT, from and from.monitor or w.monitor)
end

--- Fim do jogo: o foco volta ao ES-DE, de novo em tela cheia (o jogo a tirou)
local function back_to_esde()
	local esde = esde_window()
	if not esde then
		return
	end
	local sel = F.selector(esde)
	hl.dispatch(hl.dsp.focus({ window = sel }))
	if (esde.fullscreen or 0) == 0 then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = sel }))
	end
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
	local target = game_workspace(w, esde_window())
	if not (w.workspace and w.workspace.id == target) then
		hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(target), follow = first }))
	end
end)

-- A janela do jogo é a que ganha o nome do jogo no título, e não a primeira do
-- processo: o Lichii pode abrir um diálogo antes dela (Vulkan, firmware;
-- main_window.cpp do Lichii). Quando o título perde o jogo, o jogo acabou: o
-- Lichii volta à biblioteca, fora da tela cheia, por uns segundos antes de
-- fechar (visto em 2026-12-01), e o ES-DE volta já nesse momento.
--
-- Toda janela do Lichii (pelo ES-DE ou pelo launcher) ganha e perde a tag
-- lichii_running, e não só para a volta ao ES-DE: a tag game, que vem pela
-- regra do título, não traz sozinha os efeitos da definição dela. Na mudança
-- de título, o Hyprland só reavalia as regras que olham título ou classe, e a
-- definição (create_tag, abaixo) olha só a tag (WindowRuleApplicator.cpp do
-- Hyprland 0.57, propertiesChanged); tag pelo dispatcher reavalia as regras de
-- tag (ConfigActions.cpp, tag). E depois do evento (F.later): ele sai antes de
-- as regras do novo título serem aplicadas (Window.cpp, onUpdateMeta), e a tag
-- dada dentro dele reavaliava as regras sem a game ainda na janela (testado
-- num Hyprland aninhado, 2026-12-02)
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
		if running == F.has_tag(lichii, LICHII_RUNNING) then
			return
		end
		tag_window(lichii, (running and "+" or "-") .. LICHII_RUNNING)
		if not running and F.has_tag(lichii, LICHII_ESDE) then
			back_to_esde()
		end
	end)
end)

-- O jogo fechou sem passar pela biblioteca (o Lichii caiu, por exemplo): volta
-- ao ES-DE. O ES-DE fechou: volta ao Big Picture da mesma tela. No destroy, e
-- não no close: no close a janela ainda está na tela (animação de saída) e em
-- tela cheia. No destroy a janela ainda responde: o evento sai do destrutor
-- dela, com a referência ainda válida (Window.cpp do Hyprland, WeakPtr.hpp da
-- hyprutils).
hl.on("window.destroy", function(w)
	if not w then
		return
	end
	if w.class == LICHII then
		-- só o Lichii aberto pelo ES-DE: o do launcher também tem a
		-- lichii_running, e fechá-lo não deve levar o foco ao ES-DE
		if F.has_tag(w, LICHII_RUNNING) and F.has_tag(w, LICHII_ESDE) then
			back_to_esde()
		end
	elseif w.class == "es-de" then
		-- só o Big Picture da mesma tela: o ES-DE aberto pelo menu, com o Big
		-- Picture na outra tela, não leva o foco para lá
		local screen = w.monitor and w.monitor.name
		local bp = find_window(function(o)
			return big_picture_window(o) and o.monitor ~= nil and o.monitor.name == screen
		end)
		if bp then
			hl.dispatch(hl.dsp.focus({ window = F.selector(bp) }))
		end
	end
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
-- tamanho antes de converter. Ficam de fora também as janelas que já têm
-- regra (Steam, Proton, .exe, gamescope, ES-DE, Lichii) e as com a tag browser
-- ou terminal (hyprland/rules.lua), abertas de dentro do jogo, que herdam a
-- variável.
--
-- Quando decidir: muitos jogos abrem pequenos, flutuando, e só depois pedem a
-- tela cheia (o Half-Life, SDL pelo XWayland: 640x480 e, no mesmo segundo,
-- 1920x1080; visto em 2026-12-01). Na abertura, vale a janela que não flutua,
-- que já está em tela cheia ou que ocupa ao menos metade da tela; as outras
-- ficam de candidatas até entrar em tela cheia. Toda janela do jogo vai para o
-- 10 na abertura (diálogos e launchers do jogo também: são dele); a tag, não:
-- jogo que fica em janela pequena fica sem ela (limite aceito).
--
-- Mantenha em par com as listas da tag game, no topo (lá em regex, aqui em
-- padrão de Lua). Esquecer uma classe aqui não quebra nada: a janela só seria
-- movida e marcada duas vezes.
local NOT_STEAM_GAME = {
	"^steam$",
	"^steam_app_",
	"%.exe$",
	"^gamescope$",
	"^es%-de$",
	"^Lichii$",
}

--- Janela de jogo, e não um diálogo ou launcher pequeno
---@param w HL.Window
---@return boolean
local function game_sized(w)
	if not w.floating or (w.fullscreen or 0) ~= 0 then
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
	if F.has_tag(w, "browser") or F.has_tag(w, "terminal") then
		return false
	end
	local class = w.class or ""
	for _, pattern in ipairs(NOT_STEAM_GAME) do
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
	-- no workspace atual (IN_PLACE), só vai para o 10 com o Big Picture aberto
	local bp = find_window(big_picture_window)
	local target = (bp or not IN_PLACE) and game_workspace(w, bp)
	if target and not (w.workspace and w.workspace.id == target) then
		hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(target), follow = true }))
	end
	if game_sized(w) then
		make_game(w)
	else
		tag_window(w, "+" .. STEAM_CANDIDATE)
	end
end)

hl.on("window.fullscreen", function(w)
	if w and F.has_tag(w, STEAM_CANDIDATE) and (w.fullscreen or 0) ~= 0 then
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
-- caminho próprio (o gamescope fica onde abriu; o Lichii com -g segue o ES-DE).
-- "slot": por regra, no 10 da tela em foco. "current": flutua no workspace
-- atual, por cima da Steam (Omarchy, default/hypr/apps/steam.lua: steam_app_
-- flutua; a Steam principal está em tiling, apps/steam.lua), e o jogo pede a
-- tela cheia. A regra não sabe se o Big Picture ou o ES-DE estão abertos:
-- isso fica no evento logo abaixo, que também corrige o r~10 fora do
-- primeiro bloco
local GAME_ELSEWHERE = { tag = "game", class = "negative:^(gamescope|" .. LICHII .. ")$" }
if IN_PLACE then
	F.window("game-float", GAME_ELSEWHERE, { float = true, center = true })
else
	F.window("game-workspace", GAME_ELSEWHERE, { workspace = "r~" .. W.GAMES_SLOT })
end

-- Confere, na abertura, o workspace dos jogos que ganham a tag por regra
-- (Proton, .exe, content) e do ES-DE, menos o gamescope e o Lichii (caminho
-- próprio):
--   "slot": o r~10 da regra erra fora do primeiro bloco. Ele conta como livres
--     os ids presos a uma tela desligada: com o DP-2 (11–20) sem cabo, o r~10
--     da TV dava o 20, que aparecia na barra como "Monitor 10", antes do 1 da
--     TV (testado num Hyprland aninhado, 2026-12-17). Aqui ele vai para o 10
--     da própria tela (W.id), o mesmo número do SUPER+0.
--   os dois modos: com o Big Picture ou o ES-DE abertos, o jogo vai para o 10
--     da tela deles, como os jogos nativos da Steam (evento mais acima). Pela
--     regra do "current" o jogo já nasceu flutuando, o que não atrapalha: ele
--     pede a tela cheia ao abrir.
hl.on("window.open", function(w)
	if not w then
		return
	end
	local esde = w.class == "es-de"
	if not (esde or (F.has_tag(w, "game") and w.class ~= "gamescope" and w.class ~= LICHII)) then
		return
	end
	-- o ES-DE vai sempre para o 10 (regra es-de-workspace), nos dois modos
	local from = find_window(big_picture_window) or esde_window()
	if esde then
		from = from or w
	end
	if IN_PLACE and not from then
		return
	end
	local target = game_workspace(w, from)
	if not (w.workspace and w.workspace.id == target) then
		hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(target), follow = true }))
	end
end)

-- O gamescope do steam-bigpicture vai para o workspace da tela pedida (recado
-- "gamescope" do script, F.hint_take). Sem isto ele nascia na tela em foco
-- quando a janela aparece: o script põe o foco na TV, mas até o gamescope abrir
-- (segundos) o foco pode ter voltado ao monitor (o mouse ainda está lá) e ele
-- abria no monitor com o tamanho da TV. Sem recado (gamescope aberto à mão),
-- fica onde abriu
hl.on("window.open", function(w)
	if not w or w.class ~= "gamescope" then
		return
	end
	local ws = F.hint_take("gamescope")
	if not ws or (w.workspace and w.workspace.id == ws) then
		return
	end
	hl.dispatch(hl.dsp.window.move({ window = F.selector(w), workspace = tostring(ws), follow = true }))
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
-- Valem: toda janela da tag game, o gamescope, o ES-DE e o Big Picture (tag
-- big_picture, de apps/steam.lua), que também se navegam pelo controle.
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
	return w ~= nil
		and (w.class == "gamescope" or w.class == "es-de" or F.has_tag(w, "game") or F.has_tag(w, "big_picture"))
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
-- o Big Picture ganha a big_picture na mudança de título. As regras de tag são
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
