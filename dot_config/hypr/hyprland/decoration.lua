-- Cantos, opacidade, blur, o escurecimento dos especiais e a barra dos grupos.
local vars = require("variables")

hl.config({
	decoration = {
		rounding = vars.window_rounding,
		inactive_opacity = vars.inactive_opacity,
		blur = {
			xray = vars.blur_xray,
			size = vars.blur_size,
			passes = vars.blur_passes,
			-- tom de vidro fosco (base: glass.lua do Omarchy), acertado pela captura
			-- terminal_1: borrão escuro e de cor apagada, quase só o fundo do tema
			brightness = 0.75, -- mais escuro (padrão 1.0)
			contrast = 1.0, -- o borrão não desbota (padrão 0.8916)
			vibrancy = 0.17, -- cor apagada, sem realçar (padrão 0.1696; Omarchy 0.35)
			vibrancy_darkness = 0.0, -- (padrão 0.0; Omarchy 0.35)
			noise = 0.01, -- granulado quase nenhum (padrão 0.0117)
			popups = true, -- menus de clique direito também com blur (padrão false)
			special = true, -- blur atrás de um workspace especial aberto (padrão false; custa GPU, diz a wiki)
		},
		dim_special = vars.dim_special,
	},

	-- Barra das abas de um grupo (Omarchy): mais discreta que a do Caelestia.
	-- As cores continuam vindo do Noctalia (noctalia.lua). O10
	group = {
		groupbar = {
			font_size = 12,
			font_family = "monospace",
			font_weight_active = "ultraheavy", -- aba ativa no peso máximo (1000; negrito é "bold", 700)
			font_weight_inactive = "normal",
			height = 22,
			indicator_height = 1, -- o traço embaixo da aba
			indicator_gap = 5,
			gaps_in = 5,
			gaps_out = 0,
			gradients = true,
			gradient_rounding = 0,
			gradient_round_only_edges = false,
		},
	},
})
