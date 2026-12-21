-- Cursor dos jogos: some quando parado, nos jogos e nos launchers.
local F = require("utils.functions")
local P = require("hyprland.games.placement")

-- Cursor escondido no que se joga com o controle: com uma dessas janelas em
-- foco, o Hyprland esconde o cursor depois de 3 s parado
-- (cursor.inactive_timeout); mexer o mouse o traz de volta. Fora delas, vale o
-- da config (hoje o padrão, 0: nunca some). Num jogo jogado com o controle nada
-- mexe o mouse, e o cursor ficaria parado em cima da tela (Omarchy, #21619,
-- default/hypr/apps/games.lua; lá vale só para a tag game, e com 2 s).
--
-- Valem: toda janela da tag game e os launchers (o gamescope, o ES-DE e o Big
-- Picture; games/catalog.lua), que também se navegam pelo controle.
--
-- O gamescope foi o primeiro caso: dentro do Hyprland, quem desenha o cursor é
-- o Hyprland, com a imagem que o jogo pede (o gamescope aninhado só repassa a
-- imagem; ele mesmo só desenha com --force-grab-cursor, src/steamcompmgr.cpp
-- ShouldDrawCursor, 3.17.0). Então o -C do steam-bigpicture não esconde nada
-- num jogo que não esconde o próprio cursor. O mouse continua livre para ir à
-- outra tela, ao contrário do --force-grab-cursor (tirado em 2026-11-23).
local GAME_CURSOR_TIMEOUT = 3

---@param w? HL.Window
---@return boolean
local function hides_cursor(w)
	return F.has_tag(w, "game") or P.is_launcher(w)
end

-- Muda a opção só quando o foco entra numa dessas janelas ou sai delas, e na
-- saída põe de volta o valor que a config tinha, lido ao entrar (Omarchy,
-- follow_focus do touchpad em default/hypr/apps/games.lua). nil: o foco não
-- está numa delas.
local configured_timeout = nil ---@type number?

---@param w? HL.Window
local function cursor_timeout_for(w)
	local hide = hides_cursor(w)
	if hide and configured_timeout == nil then
		configured_timeout = hl.get_config("cursor.inactive_timeout") or 0
		hl.config({ ["cursor.inactive_timeout"] = GAME_CURSOR_TIMEOUT })
	elseif not hide and configured_timeout ~= nil then
		hl.config({ ["cursor.inactive_timeout"] = configured_timeout })
		configured_timeout = nil
	end
end

hl.on("window.active", cursor_timeout_for)
-- a tag pode chegar com a janela já em foco: o jogo nativo da Steam que entra
-- em tela cheia vira game, e o Big Picture ganha a launcher na mudança de
-- título. As regras de tag são reavaliadas nesse momento; só interessa a janela
-- em foco
hl.on("window.update_rules", function(w)
	local active = hl.get_active_window()
	if w and active and w.address == active.address then
		cursor_timeout_for(active)
	end
end)
-- um reload zera o Lua e volta a opção ao valor da config (antes de rodar a
-- config de novo, toda opção volta ao padrão; ConfigManager.cpp do Hyprland
-- 0.57, reload): reaplica para a janela em foco
hl.on("config.reloaded", function()
	cursor_timeout_for(hl.get_active_window())
end)
