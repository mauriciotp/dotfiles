-- Ponto de entrada: só carrega os outros arquivos, nesta ordem.
-- Variáveis de ambiente NÃO ficam aqui: estão em ~/.config/uwsm/env (wiki do Hyprland).
-- Estrutura (Caelestia, com a pasta apps/ do Omarchy):
--   variables.lua        apps, telas e valores (sem teclas)
--   hyprland/            um arquivo por seção do Hyprland
--   hyprland/rules.lua   regras gerais e as listas de tag por categoria
--   hyprland/games/      jogos e launchers: catalog.lua (quem é o quê; o único a
--                        editar para um app novo) e a lógica que o lê
--   hyprland/apps/       o que só um app tem (listas de tag dele, tamanho, evento)
--   hyprland/tags.lua    o que cada tag faz; depois deles, porque a regra
--                        de uma tag só enxerga as tags dadas antes dela
--   utils/               funções (bind, run, window, tags), os workspaces por monitor
--                        e o layout de cada workspace
--
-- Um código no fim de um comentário (R7, Q1, S3...) é o passo do plano que trouxe
-- a mudança, nas notas de planejamento (fora deste repositório). O nome entre
-- parênteses (Omarchy, Caelestia...) é a config de onde veio a ideia.

-- Jogos (hyprland/games/), nesta ordem: as regras do catálogo, onde jogos e
-- launchers ficam, os jogos nativos da Steam e o cursor. Jogo ou launcher
-- novo: só no games/catalog.lua
local GAMES = { "rules", "placement", "process", "cursor" }

-- App novo com regra própria: crie o arquivo em hyprland/apps/ e ponha o nome aqui
local APPS = { "steam", "battlenet", "bitwarden", "discord", "obsidian", "pip", "noctalia", "console" }

--- Carrega um arquivo que pode faltar. Erro dentro dele o Hyprland já isola
--- (cada require é um escopo); arquivo que não existe derrubaria o resto deste
--- (wiki: Configuring → Require). Aqui vira um aviso na tela.
---@param module string
local function require_optional(module)
	local ok, err = pcall(require, module)
	if not ok then
		hl.notification.create({ text = "hyprland.lua: " .. tostring(err), timeout = 10000, icon = "error" })
	end
end

require("hyprland.monitors")
require("hyprland.general")
require("hyprland.input")
require("hyprland.misc")
require("hyprland.animations")
require("hyprland.decoration")
require("utils.workspaces")
require("utils.layouts") -- devolve o scrolling salvo de cada workspace
require("hyprland.execs")
require("hyprland.rules")
for _, part in ipairs(GAMES) do
	require_optional("hyprland.games." .. part)
end
for _, app in ipairs(APPS) do
	require_optional("hyprland.apps." .. app)
end
require("hyprland.tags")
require("hyprland.keybinds")

-- Cores do Noctalia: o arquivo é gerado pelo template "hyprland". Numa
-- instalação nova, o chezmoi o cria com o Mocha (create_noctalia.lua, na
-- fonte) até o Noctalia gerar o dele. Sem ele (apagado), o Hyprland sobe sem
-- o tema em vez de dar erro.
-- O texto require("noctalia") precisa aparecer escrito assim: o hook do template
-- procura por ele e, se não achar, acrescenta outra chamada no fim do arquivo.
-- Arquivo com erro não cai no pcall: o require do Hyprland registra o erro e
-- devolve uma tabela vazia; sem conferir a função, viria um segundo erro
-- ("attempt to call a nil value") escondendo o primeiro.
local ok, noctalia = pcall(function()
	return require("noctalia")
end)
if ok and type(noctalia.apply_theme) == "function" then
	noctalia.apply_theme()
end
