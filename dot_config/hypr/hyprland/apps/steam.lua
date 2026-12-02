-- Steam: janelas extras flutuando, lista de amigos e Big Picture em tela
-- cheia. O Big Picture fica no workspace onde abriu; pedido pelo
-- steam-bigpicture para outra tela, vai para o workspace que ela mostra.
-- Aberto ou movido para o 10 (o dos jogos), vai para o 9.
local F = require("utils.functions")
local W = require("utils.workspaces")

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
-- (depois, só quando ela é movida para o 10; mais abaixo).
-- Com um jogo rodando, o título continua "Steam Big Picture Mode" e a tag fica
-- (visto com o Onimusha, 2026-12-02). E nunca toma a tela cheia de outra
-- janela do mesmo workspace: tirava a do jogo (lento).
-- O "já era Big Picture" fica na própria janela, na tag big_picture (pelo
-- dispatcher, ela sobrevive ao reload da config, que zera o Lua; TagKeeper.cpp
-- do Hyprland 0.57) e morre com ela.
local BIG_PICTURE_TAG = "big_picture"

-- O 10 de cada tela (W.GAMES_SLOT) é só dos jogos, e só cabe uma
-- janela em tela cheia por workspace: com o Big Picture no 10, o jogo que
-- chega lá tomava a tela cheia dele. Aberto ou movido para o 10, ele vai para
-- o 9 da mesma tela (decisão de 2026-12-02)
local BIG_PICTURE_SLOT = 9

--- O workspace onde o Big Picture fica: o mesmo, ou o 9 se era o 10 da tela
---@param id integer
---@return integer
local function outside_games_workspace(id)
	local ws = hl.get_workspace(id)
	local m = ws and ws.monitor
	if m and id == W.id(W.GAMES_SLOT, m) then
		return W.id(BIG_PICTURE_SLOT, m)
	end
	return id
end

--- Outra janela, que não w, já está em tela cheia no workspace?
---@param workspace_id integer
---@param w HL.Window
---@return boolean
local function other_fullscreen_on(workspace_id, w)
	local ws = hl.get_workspace(workspace_id)
	local fullscreen = ws and ws.fullscreen_window
	return fullscreen ~= nil and fullscreen.address ~= w.address
end

--- Põe o Big Picture no workspace id (se já não está lá) e em tela cheia
---@param w HL.Window
---@param id? integer o destino; nil: fica onde está
---@param follow boolean o foco vai junto
local function settle(w, id, follow)
	local sel = F.selector(w)
	if id and id ~= (w.workspace and w.workspace.id) then
		hl.dispatch(hl.dsp.window.move({ window = sel, workspace = tostring(id), follow = follow }))
	end
	if (w.fullscreen or 0) == 0 and not (id and other_fullscreen_on(id, w)) then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = sel }))
	end
end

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
		hl.dispatch(hl.dsp.window.tag({ tag = (now and "+" or "-") .. BIG_PICTURE_TAG, window = sel }))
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
		id = outside_games_workspace(id)
	end
	settle(w, id, true)
end

hl.on("window.open", make_console)
hl.on("window.title", make_console)

-- Big Picture movido para o 10 (SUPER+SHIFT+0 ou SUPER+CTRL+0, por exemplo):
-- volta para o 9 da mesma tela. Depois do evento (F.later): ele sai do meio
-- da mudança de workspace, antes de o dispatcher terminar (Window.cpp do
-- Hyprland 0.57, moveToWorkspace). O foco vai junto só se estava nele, isto é,
-- se você seguiu a janela; com o "(stay)" fica onde está.
-- Com o jogo já em tela cheia no 10, a chegada do Big Picture (que leva a
-- tela cheia junto; GlobalWindowController.cpp do Hyprland 0.57) tira a do
-- jogo, que não volta sozinha (testado num Hyprland aninhado, 2026-12-02).
-- No evento, o Big Picture ainda não tem a tela cheia no destino: quem está em
-- tela cheia ali é o jogo, que a recebe de volta depois da volta ao 9
hl.on("window.move_to_workspace", function(w, ws)
	if not (w and F.has_tag(w, BIG_PICTURE_TAG)) then
		return
	end
	local sel = F.selector(w)
	local displaced = ws and ws.fullscreen_window
	local displaced_sel = displaced and displaced.address ~= w.address and F.selector(displaced) or nil
	F.later(function()
		local bp = hl.get_window(sel) -- nil se ela fechou nesse meio-tempo
		local from = bp and bp.workspace and bp.workspace.id
		if not (bp and from) then
			return
		end
		local target = outside_games_workspace(from)
		if target == from then
			return
		end
		local active = hl.get_active_window()
		settle(bp, target, active ~= nil and active.address == bp.address)
		local game = displaced_sel and hl.get_window(displaced_sel)
		if game and game.workspace and game.workspace.id == from and (game.fullscreen or 0) == 0 then
			hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = displaced_sel }))
		end
	end)
end)
