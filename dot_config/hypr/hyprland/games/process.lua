-- Jogos reconhecidos pelo processo, e não pela janela: os nativos da Steam.
-- Por evento, porque a classe deles é a do próprio jogo (nenhuma regra do
-- catálogo os pega) e o que os denuncia está no ambiente do processo.
local F = require("utils.functions")
local P = require("hyprland.games.placement")

-- O estado dos eventos fica nas próprias janelas, em tags dadas pelo
-- dispatcher: elas sobrevivem ao reload da config, que zera o Lua (TagKeeper.cpp
-- do Hyprland 0.57; ideia do Omarchy), e morrem com a janela, sem limpeza.
---@param w HL.Window
---@param tag string "+nome" ou "-nome"
local function tag_window(w, tag)
	hl.dispatch(hl.dsp.window.tag({ tag = tag, window = F.selector(w) }))
end

-- Jogos nativos da Steam (Linux): mantêm a classe deles, e não steam_app_*,
-- então nenhuma classe do catálogo os pega. A Steam exporta SteamGameId para todo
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
-- jogo ou launcher pelas regras (as tags já existem na abertura), a Steam e as
-- com a tag browser ou terminal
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
-- game, que os not_games do catálogo tiram dos instaladores e do Battle.net.
-- Sem isto, um instalador aberto pela Steam, com o SteamGameId do
-- jogo, viraria jogo nativo. São as classes do Proton e do Wine da lista
-- games do games/catalog.lua, em padrão de Lua: mudou lá, mude aqui
local WINE_CLASSES = { "^steam_app_", "^steam_proton$", "%.exe$" }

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

local STEAM_CANDIDATE = "steam_candidate" -- janela de jogo da Steam ainda pequena (tag de dispatcher)

--- Janela de um jogo da loja da Steam, fora as que já têm regra
---@param w HL.Window
---@return boolean
local function steam_game_window(w)
	if F.has_tag(w, "game") or P.is_launcher(w) or F.has_tag(w, "browser") or F.has_tag(w, "terminal") then
		return false
	end
	local class = w.class or ""
	if class == "steam" then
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
	P.send_to_games(w, true)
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
