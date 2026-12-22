-- Catálogo dos jogos: quem é jogo, quem não é e quem é launcher. É o único
-- arquivo a editar para incluir um app; o resto da pasta games/ lê daqui e
-- não muda (manual/07-jogos.md: como incluir um app novo).
--
-- Cada item é a classe da janela, exatamente como o hyprctl clients mostra,
-- em regex RE2 (a regra casa a classe inteira; diferencia maiúsculas), ou uma
-- tabela de match do Hyprland (class, title, content, xdg_tag...), quando a
-- classe sozinha não basta.
--
-- Reconhecer pela classe, e não pelo título: a classe vale já na abertura
-- (workspace, VRR) e quase nunca muda; o título muda entre versões do app (o
-- do Lichii mudou duas vezes e quebrou a detecção antiga). Jogo nativo da
-- Steam não entra aqui: é reconhecido pelo SteamGameId (games/process.lua).

return {
	-- Classes do Proton e do Wine: são jogo, como os da lista games (abaixo), e
	-- ganham também a tag wine, que fica mesmo quando os not_games tiram a game
	-- (games/rules.lua). Com ela, games/process.lua não toma um instalador
	-- aberto pela Steam, que herda o SteamGameId, por jogo nativo
	wine = {
		-- Proton pela Steam (o launcher do Battle.net sai em not_games)
		"^steam_app_.*$",
		-- Proton aberto por outro launcher (Epic, Lutris, Heroic com o Proton da
		-- Valve): o Proton dá essa classe à janela (Omarchy, #21283)
		"^steam_proton$",
		-- Proton do Heroic: a classe é o nome do .exe (brothers.exe com o
		-- GE-Proton, visto em 2026-12-02), e não o steam_proton que o Omarchy cita
		"^.*\\.exe$",
	},

	-- Jogos: ganham a tag game (o 10 da tela, VRR, tela que não apaga; games/rules.lua)
	games = {
		-- é launcher também (launchers, abaixo): ganha os efeitos de jogo, mas fica fora do 10
		"^gamescope$",
		"^dev\\.magicbean\\.Longshot$", -- recomp: Zelda: Ocarina of Time (Longshot)
		-- Emulador: toda janela do Lichii é jogo desde a abertura, a biblioteca
		-- também (a tela não apaga com ela aberta; limite aceito em 2026-12-21)
		"^Lichii$",
		-- Mario Kart World (mkw-recomp): o launcher e o jogo são a mesma janela,
		-- que some e volta quando o jogo começa (o workspace é decidido de novo).
		-- Só o título diferencia (visto em 2026-11-23): o launcher "Mario Kart
		-- World", em janela, abre onde você está; o jogo "MKW Recomp", em tela
		-- cheia, vai para o 10
		{ class = "^mkw-recomp$", title = "^MKW Recomp$" },
		-- jogo que se declara jogo pelo Wayland (content-type "game"), sem lista (Omarchy)
		{ content = "game" },
		-- Proton pelo Wayland (o caminho do HDR, PROTON_ENABLE_WAYLAND=1): o
		-- winewayland do GE-Proton marca a janela com a xdg_tag "proton-game"
		-- (visto no winewayland.so, 2026-11-13), e a classe pode não ser nenhuma
		-- das de cima. Pelo XWayland, o padrão, não há marca (Reddit, 2026-07)
		{ xdg_tag = "proton-game" },
	},

	-- Casam com games, mas não são jogo: perdem a tag. Instaladores e lojas
	-- também rodam pelo Wine e não devem ir para o 10 nem impedir a tela de
	-- apagar. (?i): o Wine mantém a caixa do nome do arquivo (Setup.exe, setup.exe)
	not_games = {
		-- instaladores, desinstaladores, atualizadores, launchers e relatórios de erro
		"(?i)^.*(setup|install|unins|redist|update|launcher|crashreport).*\\.exe$",
		-- lojas: Battle.net, EA, Origin, Ubisoft, GOG, Rockstar
		"(?i)^(battle\\.net|eadesktop|origin|upc|galaxyclient|socialclubhelper)\\.exe$",
		-- ferramentas do próprio Wine, que o Heroic abre
		"(?i)^(winecfg|regedit|control|explorer|taskmgr|notepad|wineconsole|winefile|cmd)\\.exe$",
		-- o launcher do Battle.net aberto pela Steam (Omarchy; apps/battlenet.lua)
		"^steam_app_battlenet$",
	},

	-- Launchers: o que abre jogos e se navega pelo controle. Ficam em tela cheia
	-- onde abriram (no 10, vão para o 9), e o jogo vai para o 10 da tela deles
	-- (games/placement.lua). O Big Picture é launcher pelo título, que só muda
	-- depois de abrir (apps/steam.lua)
	launchers = {
		"^es-de$",
		"^gamescope$",
	},
}
