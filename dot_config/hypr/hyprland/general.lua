-- Margens, tearing, o layout dwindle e o arrastar das janelas.
local vars = require("variables")

hl.config({
	general = {
		gaps_out = vars.window_gaps_out,
		-- borda de 2 px, a do Omarchy (era a padrão do Hyprland, 1 px, como no
		-- Caelestia e no dots-hyprland: fina demais na janela focada). O2
		border_size = 2,
		-- espaço entre um workspace e outro na animação de troca (Caelestia). O1
		gaps_workspaces = vars.workspace_gaps,
		-- cores das bordas: vêm do tema do Noctalia (noctalia.lua, gerado pelo template)
		allow_tearing = true, -- chave geral; vale só com a regra immediate (hyprland/games/rules.lua)
		resize_on_border = true, -- redimensionar arrastando a borda (dots-hyprland, Omarchy). O7
		-- janela flutuante gruda nas bordas da tela e nas outras janelas (dots-hyprland). O8
		snap = { enabled = true },
	},

	dwindle = {
		preserve_split = true,
		-- janela nova sempre à direita ou embaixo; no padrão, o lado depende de
		-- onde o mouse está (Omarchy). S3
		force_split = 2,
	},

	-- colunas um pouco menores que meia tela (Omarchy): duas cabem e sobra uma
	-- faixa da próxima na borda, sinal de que há mais janelas na fita. O 1/2
	-- do SUPER+Y (colresize +conf) usa a mesma largura, e o máximo é 0.98 para
	-- deixar a mesma faixa (em 1.0 sobravam só 5 px, gaps_out menos gaps_in).
	-- Com só duas colunas, o utils/layouts.lua as leva a 0.5, sem margem extra
	scrolling = {
		column_width = 0.49,
		explicit_column_widths = "0.333, 0.49, 0.667, 0.98",
	},
})
