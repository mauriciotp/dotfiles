-- Picture-in-picture (Firefox e outros navegadores, e o do Google Meet): flutua,
-- fixa em todos os workspaces, canto superior direito. Pelo título, porque a
-- classe é a do navegador (F.PIP_TITLE).
local F = require("utils.functions")

F.window("pip", { title = F.PIP_TITLE }, {
	float = true,
	pin = true,
	keep_aspect_ratio = true,
	border_size = 0, -- sem borda, como um vídeo solto na tela (Omarchy). Q6
	-- não tira o foco do que você está fazendo: nem ao abrir, nem quando o
	-- navegador pede foco para ela (focus_on_activate está ligado para os
	-- outros apps, hyprland/misc.lua) (ml4w)
	no_initial_focus = true,
	focus_on_activate = false,
	size = { "monitor_w*0.3", "monitor_h*0.3" },
	move = { "monitor_w-window_w-24", "monitor_h*0.06" },
})
