-- Picture-in-picture (Firefox e outros navegadores, e o do Google Meet): flutua,
-- fixa em todos os workspaces, canto superior direito. Pelo título, porque a
-- classe é a do navegador (F.PIP_TITLE).
local F = require("utils.functions")

F.window("pip", { title = F.PIP_TITLE }, {
	float = true,
	pin = true,
	keep_aspect_ratio = true,
	border_size = 0, -- sem borda, como um vídeo solto na tela (Omarchy). Q6
	-- Opaca e sem blur: fixada, ela quase nunca tem o foco e herdaria a
	-- transparência das janelas sem foco (decoration.inactive_opacity), com o
	-- blur aparecendo atrás do vídeo
	opaque = true,
	no_blur = true,
	size = { "monitor_w*0.3", "monitor_h*0.3" },
	move = { "monitor_w-window_w-24", "monitor_h*0.06" },
})
