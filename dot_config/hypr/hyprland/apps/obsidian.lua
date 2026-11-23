-- Obsidian: as janelas extras (configurações, plugins, ajuda) flutuam em
-- 60% × 70% da tela, e a principal fica no tiling.
local F = require("utils.functions")

-- Todas as janelas flutuam em 60% × 70%, e a principal volta ao tiling pelo
-- título inicial (tags definidas em hyprland/tags.lua). A principal nasce
-- "Obsidian" (aberta pelo seletor de vaults) ou "<vault> - Obsidian <versão>"
-- (aberta direto no vault: "SecondBrain - Obsidian 1.15.1"). Um "-" só antes de
-- "Obsidian": as janelas extras abrem como "Settings - <vault> - Obsidian
-- 1.15.1" e "Community plugins - <vault> - ..." e têm de flutuar (eventos do
-- Hyprland, 2026-11-17). Vault com "-" no nome abre flutuando.
-- O pop-out ("abrir em nova janela") nasce "Obsidian", igual à principal, e
-- fica no tiling: nenhuma regra separa os dois na abertura (wiki, Window Rules:
-- static effects). Para flutuar, SUPER+P. Antes era um evento de título, que
-- decidia pela ordem de abertura; saiu em 2026-11-22: muito código para poupar
-- uma tecla.
F.tagged_rule("float_60_70", { F.app_class("obsidian") }, "class")
F.tagged_rule("tile", {
	{ class = F.app_class("obsidian"), initial_title = "^(Obsidian|[^-]+ - Obsidian [0-9.]+)$" },
})
