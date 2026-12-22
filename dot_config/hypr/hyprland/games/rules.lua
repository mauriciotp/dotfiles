-- Regras dos jogos: o catálogo (games/catalog.lua) vira as tags game,
-- launcher e wine, e a definição da tag game diz o que um jogo ganha. Por regra, e
-- não por evento: a regra vale já na abertura, quando o workspace e o content
-- (VRR) são decididos (Window.cpp do Hyprland 0.57: as regras estáticas são
-- lidas antes de qualquer evento da janela), como no CachyOS
-- (github.com/CachyOS/cachyos-hyprland-settings, config/windowrules.conf).
--
-- Ordem: a lista dá a tag, os não-jogos a tiram e só então a definição a lê
-- (uma regra só enxerga as tags dadas antes dela). Por isso a tag game tem
-- lista e definição juntas aqui, e não em hyprland/tags.lua.
--
-- Também é um módulo: games/placement.lua usa o NOT_LAUNCHER.
local F = require("utils.functions")
local catalog = require("hyprland.games.catalog")

local M = {}

local GAME, LAUNCHER, WINE = "game", "launcher", "wine"

--- Um item do catálogo vira um match: texto é a classe; tabela, o match pronto
---@param item string|table
---@return table
local function as_match(item)
	if type(item) == "string" then
		return { class = item }
	end
	return item
end

---@param items (string|table)[]
---@return table[]
local function matches(items)
	local out = {}
	for i, item in ipairs(items) do
		out[i] = as_match(item)
	end
	return out
end

-- As classes do Proton e do Wine são jogo também
F.tagged_rule(GAME, matches(catalog.wine))
F.tagged_rule(GAME, matches(catalog.games))

-- Sem definição: a tag wine só marca as janelas do Proton e do Wine, para
-- games/process.lua as pular. Os not_games não a tiram
F.tagged_rule(WINE, matches(catalog.wine))

-- Os não-jogos tiram a tag que a lista deu: depois dela, antes da definição
-- (o F.window já entende texto como a classe)
for i, item in ipairs(catalog.not_games) do
	F.window("game-not-" .. i, item, { tag = "-" .. GAME })
end

-- Sem definição: a tag launcher só marca quem os eventos de games/placement.lua
-- tratam (e o cursor, games/cursor.lua)
F.tagged_rule(LAUNCHER, matches(catalog.launchers))

--- Match de classe "não é launcher", para as regras da tag game que não valem
--- para um launcher que também é jogo (o gamescope): ele fica onde abriu e o
--- mouse sai dele. Montado da lista do catálogo, e não escrito à mão, para um
--- launcher novo valer sem mexer aqui. Uma regra não pode pedir "sem a tag
--- launcher": o match tem um campo tag só, e ele já é o da tag game. Só os
--- itens de texto (classe) entram; um launcher descrito por tabela (título,
--- por exemplo) ficaria de fora
---@return string
local function not_launcher_class()
	local classes = {}
	for _, item in ipairs(catalog.launchers) do
		if type(item) == "string" then
			classes[#classes + 1] = item
		end
	end
	return "negative:(" .. table.concat(classes, "|") .. ")"
end

M.NOT_LAUNCHER = not_launcher_class()

F.create_tag(GAME, {
	immediate = true, -- tearing permitido (chave geral em hyprland/general.lua)
	-- liga o VRR e o direct scanout (hyprland/monitors.lua), mas só para quem já
	-- tem a tag quando a janela abre: o content é estático (Window.cpp do
	-- Hyprland 0.57) e o set_prop não o muda. O jogo nativo da Steam, que ganha a
	-- tag depois (games/process.lua), fica sem os dois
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

-- splash e launcher de jogo da Steam (título vazio ao abrir): flutuam no centro (CachyOS)
F.window("game-splash", { class = "^steam_app_.*$", initial_title = "^$" }, { float = true, center = true })

-- jogo em tela cheia: o mouse não escapa para a outra tela. Menos os
-- launchers: o gamescope tem a tag e abre em tela cheia (-f), e o mouse ficava
-- preso nele (visto em 2026-12-02); ali o mouse fica livre, como diz o
-- comentário de games/cursor.lua
F.window("game-confine-pointer", { tag = GAME, fullscreen = true, class = M.NOT_LAUNCHER }, {
	confine_pointer = true,
})

return M
