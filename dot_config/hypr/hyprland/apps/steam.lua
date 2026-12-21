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

-- Toda janela da Steam flutua no tamanho que ela pede (amigos, configurações,
-- jogos da biblioteca, o popup de inicialização); só a principal vai ao tiling,
-- pelo evento abaixo. Tag definida em hyprland/tags.lua.
F.tagged_rule("float", { "^steam$" }, "class")

-- A principal vai ao tiling por evento, e não pela tag tile: a regra não a
-- separa do popup de inicialização, que abre antes com a mesma classe e o
-- mesmo título inicial ("Steam"). O que muda é o processo: o popup é do steam,
-- a principal do steamwebhelper (o cliente em CEF), e regra não olha processo
-- (visto em 2026-12-21, quatro aberturas da Steam com registro de eventos).
-- Com a tag tile no popup, de vez em quando ele abria em tela cheia, quase
-- todo preto, e depois ia para o centro: ele tem tamanho fixo (700x440), e o
-- dwindle faz flutuar a janela que não cabe no espaço, mas só se ela já
-- declarou o tamanho máximo ao abrir (DwindleAlgorithm.cpp do Hyprland 0.57);
-- quando a Steam o declarava um instante depois, o popup ficava no tiling até
-- lá. Flutuando por regra desde a abertura, ele não passa pelo tiling.
-- A Steam às vezes pede para a principal nascer flutuando (thinglab.org,
-- 2026-01): o evento a leva ao tiling do mesmo jeito.
local MAIN_PROCESS = "steamwebhelper"

---@param pid? integer
---@return string? o nome do processo (/proc/<pid>/comm)
local function process_name(pid)
	local f = pid and pid > 0 and io.open("/proc/" .. pid .. "/comm", "r")
	if not f then
		return nil
	end
	local name = f:read("l")
	f:close()
	return name
end

-- Antes do evento do Big Picture (mais abaixo): a principal aberta direto no
-- Big Picture vai ao tiling e só depois à tela cheia
hl.on("window.open", function(w)
	if not w or w.class ~= "steam" or w.initial_title ~= "Steam" or not w.floating then
		return
	end
	if process_name(w.pid) ~= MAIN_PROCESS then
		return
	end
	hl.dispatch(hl.dsp.window.float({ window = F.selector(w), action = "disable" }))
end)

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
