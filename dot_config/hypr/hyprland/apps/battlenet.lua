local F = require("utils.functions")

-- Battle.net pela Steam (Proton, classe steam_app_battlenet; Omarchy,
-- default/hypr/apps/battlenet.lua). Não é jogo (games/catalog.lua, not_games).
-- O launcher flutua no tamanho e no lugar que ele mesmo guarda (o menu da
-- bandeja tem o mesmo título, então sem tamanho aqui) e ignora o pedido de tela
-- cheia, que brigava com o flutuar. O suppress_event troca o "maximize" geral
-- (hyprland/rules.lua), por isso ele volta à lista. O instalador fica sem
-- borda, blur e sombra, para a moldura da Blizzard não ficar dentro de outra
F.window("battlenet", { class = "^steam_app_battlenet$", title = "^Battle\\.net$" }, {
	float = true,
	suppress_event = "fullscreen maximize",
})
F.window("battlenet-setup", { class = "^steam_app_battlenet$", title = "^Battle\\.net Setup$" }, {
	decorate = false,
	no_blur = true,
	no_shadow = true,
})
