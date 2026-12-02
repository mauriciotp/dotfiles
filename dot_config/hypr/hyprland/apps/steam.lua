-- Steam: janelas extras flutuando, lista de amigos e Big Picture em tela
-- cheia. O Big Picture fica no workspace onde abriu; pedido pelo
-- steam-bigpicture para outra tela, vai para o workspace que ela mostra.
local F = require("utils.functions")

-- Prazo do recado do steam-bigpicture (target_workspace, abaixo)
local HINT_TTL_SECONDS = 30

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
-- Age só quando a janela vira Big Picture (o título muda de novo quando um jogo
-- abre). E nunca toma a tela cheia de outra janela do mesmo workspace: tirava
-- a do jogo (lento).
-- O "já era Big Picture" fica na própria janela, na tag big_picture (pelo
-- dispatcher, ela sobrevive ao reload da config, que zera o Lua; TagKeeper.cpp
-- do Hyprland 0.57) e morre com ela.
local BIG_PICTURE_TAG = "big_picture"

--- Outra janela, que não w, já está em tela cheia no workspace?
---@param workspace_id integer
---@param w HL.Window
---@return boolean
local function other_fullscreen_on(workspace_id, w)
	for _, other in ipairs(hl.get_windows() or {}) do
		local same_workspace = other.workspace and other.workspace.id == workspace_id
		if other.address ~= w.address and same_workspace and (other.fullscreen or 0) ~= 0 then
			return true
		end
	end
	return false
end

-- Workspace pedido pelo steam-bigpicture (recado de até 30 s, na global
-- BIGPICTURE_TARGET, que o script grava pelo hyprctl eval): o que a tela
-- pedida mostrava. A Steam reaproveita a
-- própria janela, que pode estar em outro workspace, e ao virar Big Picture
-- pede foco, então o workspace de agora já é o dela. Sem recado (o botão da
-- Steam), nil: o Big Picture fica onde está
---@return integer?
local function target_workspace()
	local hint = rawget(_G, "BIGPICTURE_TARGET")
	rawset(_G, "BIGPICTURE_TARGET", nil) -- o recado vale uma vez
	if type(hint) == "table" and hint.ws and hint.at and os.time() - hint.at <= HINT_TTL_SECONDS then
		return hint.ws
	end
	return nil
end

---@param w? HL.Window
local function make_console(w)
	if not w then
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
	local id = w.workspace and w.workspace.id
	local wanted = target_workspace()
	if wanted and wanted ~= id then
		id = wanted
		hl.dispatch(hl.dsp.window.move({ window = sel, workspace = tostring(id), follow = true }))
	end
	if (w.fullscreen or 0) == 0 and not (id and other_fullscreen_on(id, w)) then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set", window = sel }))
	end
end

hl.on("window.open", make_console)
hl.on("window.title", make_console)
