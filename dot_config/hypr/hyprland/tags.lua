-- O que cada tag faz. Quem recebe a tag fica nas listas: as categorias em
-- hyprland/rules.lua e o que é de um app só em hyprland/apps/<app>.lua.
-- Carregado depois dos dois (hyprland.lua): a regra de uma tag só enxerga as
-- tags dadas por regras anteriores, então a definição vem depois de todas as
-- listas. A tag "game" é a exceção: lista e definição ficam juntas em
-- hyprland/games/rules.lua, porque só os jogos a usam. As tags só de marcação
-- não têm definição: browser e terminal (hyprland/rules.lua), launcher e wine
-- (hyprland/games/rules.lua).
local F = require("utils.functions")
local vars = require("variables")
local create_tag = F.create_tag

local POPUP_ROUNDING = 10 -- teto dos cantos dos popups do XWayland: são pequenos
local POP_ROUNDING = 8 -- cantos da janela do pop-out (SUPER+P)

---@param width number fração da largura da tela
---@param height number fração da altura
local function float_at(width, height)
	return { float = true, center = true, size = { "monitor_w*" .. width, "monitor_h*" .. height } }
end

create_tag("float", { float = true })
create_tag("float_60_70", float_at(0.6, 0.7))
-- Sem uso hoje: cada definição é uma regra avaliada em toda janela. Para usar,
-- descomente a definição e acrescente a lista em hyprland/rules.lua
-- create_tag("float_50_60", float_at(0.5, 0.6))
-- create_tag("float_70_80", float_at(0.7, 0.8))
-- create_tag("float_small", { float = true, center = true, size = { 875, 600 } })
create_tag("xwl_popup", {
	no_dim = true,
	no_shadow = true,
	no_blur = true,
	opaque = true,
	rounding = math.min(POPUP_ROUNDING, vars.window_rounding),
})
create_tag("tile", { tile = true }) -- depois das de flutuar: vence elas
-- janela do pop-out (SUPER+P) com cantos menores (Omarchy). Q8
create_tag("pop", { rounding = POP_ROUNDING })
-- silent: o app aberto pelo launcher ou no login vai para o especial sem mostrá-lo
for special in pairs(vars.toggles) do
	create_tag(special .. "_app", { workspace = "special:" .. special .. " silent" })
end
