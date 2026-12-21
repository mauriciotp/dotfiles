-- Steam: janelas extras flutuando, lista de amigos e Big Picture em tela
-- cheia. O Big Picture é um launcher (games/placement.lua): fica no workspace
-- onde abriu; pedido pelo steam-bigpicture para outra tela, vai para o
-- workspace que ela mostra. Aberto ou movido para o 10 (o dos jogos), vai para
-- o 9.
local F = require("utils.functions")
local P = require("hyprland.games.placement")

--- O título tem "Big Picture". O ~/.local/bin/steam-bigpicture usa o mesmo
--- critério (open_big_picture): mudou aqui, mude lá
---@param w HL.Window
---@return boolean
local function is_big_picture(w)
	return w.class == "steam" and w.title ~= nil and w.title:find("Big Picture", 1, true) ~= nil
end

-- Janelas extras (amigos, configurações, jogos da biblioteca) flutuam no tamanho
-- que a Steam pede; a principal ("Steam") volta ao tiling. A Steam às vezes nasce
-- flutuando sozinha (thinglab.org, 2026-01). Tags definidas em hyprland/tags.lua.
F.tagged_rule("float", { "^steam$" }, "class")
F.tagged_rule("tile", { { class = "^steam$", initial_title = "^Steam$" } })

-- lista de amigos alta e estreita (Omarchy)
F.window("steam-friends", { class = "^steam$", title = "^Friends List$" }, { size = { 460, 800 } })

-- Big Picture: fica em tela cheia, como um console.
-- Por evento, e não por regra: as regras só olham o título inicial (wiki,
-- Window Rules), e a janela pode nascer só como "Steam".
-- Age só quando a janela vira Big Picture, e não a cada mudança de título
-- (depois, só quando ela é movida para o 10; games/placement.lua).
-- Com um jogo rodando, o título continua "Steam Big Picture Mode" e a tag fica
-- (visto com o Onimusha, 2026-12-02). E nunca toma a tela cheia de uma janela
-- que não é launcher no mesmo workspace: tirava a do jogo (lento).
-- O "já era Big Picture" fica na própria janela, na tag big_picture (pelo
-- dispatcher, ela sobrevive ao reload da config, que zera o Lua; TagKeeper.cpp
-- do Hyprland 0.57) e morre com ela. A tag launcher vem e vai junto: é ela
-- que os eventos dos launchers e dos jogos olham.
local BIG_PICTURE_TAG = "big_picture"

---@param w? HL.Window
local function make_console(w)
	-- todo app passa por aqui (os títulos mudam o tempo todo); só a Steam
	-- pode virar Big Picture ou ter a tag
	if not w or w.class ~= "steam" then
		return
	end
	local now = is_big_picture(w)
	local before = F.has_tag(w, BIG_PICTURE_TAG)
	local sel = F.selector(w)
	if now ~= before then
		local sign = now and "+" or "-"
		hl.dispatch(hl.dsp.window.tag({ tag = sign .. BIG_PICTURE_TAG, window = sel }))
		hl.dispatch(hl.dsp.window.tag({ tag = sign .. P.TAG, window = sel }))
	end
	if not now or before then
		return
	end
	-- Workspace pedido pelo steam-bigpicture (recado "bigpicture"): o que a
	-- tela pedida mostrava. A Steam reaproveita a própria janela, que pode
	-- estar em outro workspace, e ao virar Big Picture pede foco, então o
	-- workspace de agora já é o dela. Sem recado (o botão da Steam), o Big
	-- Picture fica onde está. Nos dois casos, fora do 10
	local id = F.hint_take("bigpicture") or (w.workspace and w.workspace.id)
	if id then
		id = P.outside_games_workspace(id)
	end
	P.settle(w, id, true)
end

hl.on("window.open", make_console)
hl.on("window.title", make_console)
-- movido para o 10, volta ao 9: o evento dos launchers (games/placement.lua)
