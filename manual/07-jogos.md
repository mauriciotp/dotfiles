# Jogos

Onde os jogos e os launchers abrem, quem é jogo, HDR, e os emuladores e recomps (opcionais).

[← Índice](../README.md)

## Como os jogos funcionam

- **Launchers e jogos, um modelo só** (`hypr/hyprland/games/placement.lua`, plano de 2026-12-18 no vault):

  | Papel | Quem | Onde fica |
  |---|---|---|
  | **launcher** | Big Picture, ES-DE, a janela do gamescope (tag `launcher`) | onde abriu, em tela cheia; aberto ou movido para o 10, vai para o 9 da mesma tela |
  | **jogo** | tudo com a tag `game` que não é launcher | sozinho no 10 da tela do launcher usado por último; sem launcher, no 10 da tela em foco |

  Duas regras valem para todos: quando o 10 que está à mostra fica vazio (fecha a última janela dele, jogo ou não: no Lichii, a última costuma ser uma janela auxiliar), o foco volta ao launcher usado por último naquela tela, de novo em tela cheia (com o 10 fora da tela, nada acontece); quando um launcher fecha e há outro no mesmo workspace (o ES-DE aberto pelo Big Picture fica por cima dele), esse ganha o foco e a tela cheia. Fechar o ES-DE aberto pelo menu não leva o foco ao Big Picture de outro workspace. **Frontend ou emulador novo:** veja "Como incluir um app novo", logo abaixo.
- **Jogos** abrem **no 10 da tela** (SUPER+0), um workspace só deles: no QHD o 10, na TV o 10 dela (id 30). Com um **launcher aberto**, vão para o 10 da tela dele, para não tirar a tela cheia dele. SUPER+SHIFT+0 leva qualquer janela ao 10 à mão. Eles ganham VRR (taxa de atualização variável), permissão de tearing e tela que não apaga. O VRR (e o direct scanout) só vale para quem é reconhecido como jogo já na abertura: as classes da lista (o Lichii entre elas: o VRR só liga em tela cheia, com o jogo rodando). Os nativos da Steam, reconhecidos depois, ficam sem ele. Em tela cheia, o mouse não sai da tela do jogo (menos no gamescope).
- **Quem é jogo:** o catálogo `hypr/hyprland/games/catalog.lua`, que o `games/rules.lua` transforma em regras no padrão de tags (formato do CachyOS): a lista de classes da tag `game` (as do Proton e do Wine, `steam_app_*`, `steam_proton` (Proton aberto por outro launcher) e `*.exe`, que também ganham a tag `wine`; `gamescope`, recomps, Lichii) e as janelas que se declaram jogo pelo Wayland (content-type `game`). Pela classe, e não pelo título, que muda entre versões dos apps. Os jogos nativos de Linux da Steam, que mantêm a classe própria, são reconhecidos pelo `SteamGameId` do processo (ideia do Omarchy), fora os atalhos não-Steam como o ES-DE; vão para o 10 (o da tela do launcher, se há um aberto) e ganham a tag já ou, se abrem pequenos, quando entram em tela cheia. Instaladores, atualizadores, launchers de loja (Battle.net, inclusive pela Steam, EA, Ubisoft, GOG, Rockstar) e as ferramentas do próprio Wine (`winecfg`, `regedit` etc., que o Heroic abre) não contam como jogo. O launcher do Battle.net pela Steam flutua e ignora o pedido de tela cheia, e o instalador dele fica sem borda (Omarchy; `apps/battlenet.lua`).
- **Como incluir um app novo:** só no `hypr/hyprland/games/catalog.lua`, com a classe que o `hyprctl clients` mostra (regex, a classe inteira, diferencia maiúsculas):

  | O app é | Lista do catálogo | Exemplo |
  |---|---|---|
  | um jogo ou emulador (vai para o 10, VRR, tela que não apaga) | `games` | `"^dev\\.magicbean\\.Longshot$"` |
  | um jogo cujo launcher tem a mesma classe | `games`, com o título do jogo | `{ class = "^mkw-recomp$", title = "^MKW Recomp$" }` |
  | um `.exe` que não é jogo (instalador, loja) | `not_games` | `"(?i)^eadesktop\\.exe$"` |
  | uma classe nova do Proton ou do Wine (jogo, e também a tag `wine`, que impede o instalador aberto pela Steam de virar jogo nativo) | `wine` | `"^steam_proton$"` |
  | um frontend navegado pelo controle (fica em tela cheia, no 9 se for para o 10) | `launchers` | `"^es-de$"` |

  Depois, para conferir, `chezmoi cd` e `tests/hypr-jogos.sh` (num Hyprland aninhado, sem tocar na sessão), e então `chezmoi apply ~/.config/hypr`. O teste acusa uma regex inválida, que o Hyprland não acusa: nem o `--verify-config` nem o `hyprctl configerrors` a mostram, e a regra só nunca casa. Jogos da Steam, nativos ou pelo Proton, e os do Heroic já são reconhecidos sem nada aqui.
- **Gamescope:** ganha os efeitos de jogo, mas é um launcher e não fica no 10. O Hyprland só enxerga a janela dele; a Steam, o ES-DE e os jogos lá dentro são do gamescope, e nenhuma regra daqui chega a eles. O do `steam-bigpicture` vai para o workspace que a tela pedida mostra, mesmo que o foco tenha mudado de tela enquanto ele abria (recado do script pelo `hyprctl eval`, com o nome da classe, lido no evento dos launchers). Quem desenha o cursor é o Hyprland, e o gamescope aninhado não o esconde.
- **Cursor:** com um jogo (tag `game`) ou um launcher (o gamescope, o ES-DE, o Big Picture) em foco, o cursor some depois de 3 s parado e volta ao mexer o mouse. Num jogo jogado com o controle, nada mexe o mouse e o cursor ficaria em cima da tela. Fora dessas janelas, ele nunca some.
- **Steam:** as janelas nascem flutuando (`apps/steam.lua`, como no Omarchy), o popup de inicialização também; só a principal vai ao tiling, por um evento que a reconhece pelo processo (`steamwebhelper`), porque ela e o popup abrem com o mesmo título. O Big Picture é um launcher: fica em tela cheia no workspace onde abriu; aberto ou movido para o 10, o dos jogos, vai para o 9 da mesma tela, para o jogo não tomar a tela cheia dele. Com um jogo aberto, a Steam do desktop aparece pela overlay (Shift+Tab) ou trocando de workspace.
- **HDR só na TV:** o Hyprland troca a TV para HDR quando um jogo HDR fica em tela cheia e volta ao SDR ao sair (`cm_auto_hdr`); os monitores nunca ligam HDR (`supports_hdr = -1`). O jogo pede HDR por um destes dois caminhos; o HDR em si se liga no menu do jogo:
  - **`hdr`**, pelo desktop: posto uma vez nas opções de inicialização do jogo, ele decide a cada abertura. Só ativa quando a **TV está em foco na hora em que o jogo abre** (um jogo aberto no monitor e arrastado para a TV fica sem HDR: feche e abra de novo com a TV em foco), fora do gamescope e com o GE-Proton ou o Proton-CachyOS (com um Proton da Valve, avisa e roda sem HDR). Nos outros casos, o jogo abre como abriria sem ele;
  - **Big Picture no gamescope** (`steam-bigpicture --gamescope`): o HDR vem do próprio gamescope, com qualquer Proton e sem nada por jogo. Um jogo com o `hdr` nas opções também abre normal aqui.

## Emulador Lichii

Os jogos ficam no disco `games`, montado em `/mnt/games` pelo `/etc/fstab` (fora do chezmoi). O AppImage não fica no repositório. O atalho de menu só aparece quando o arquivo estiver no lugar certo:

```sh
mkdir -p /mnt/games/emulation/{emulators,bios,roms/switch2,extras/switch2/{updates,dlc,mods}}
mv ~/Downloads/<arquivo>.AppImage /mnt/games/emulation/emulators/lichii.AppImage
chmod +x /mnt/games/emulation/emulators/lichii.AppImage

# ícone: extraído do próprio AppImage (é um arquivo SquashFS), sem executá-lo
icon=usr/share/icons/hicolor/256x256/apps/io.github.zortos293.lichii.png
7z e /mnt/games/emulation/emulators/lichii.AppImage "$icon" -o"$HOME/.local/share/icons/hicolor/256x256/apps"
```

O atalho abre o emulador em X11 (`QT_QPA_PLATFORM=xcb`), que funciona melhor que o Wayland. Toda janela do Lichii é jogo desde a abertura, pela classe (tag `game`, com os efeitos dela; VRR e direct scanout em tela cheia), pelo menu ou pelo ES-DE, e vai para o 10 (`hyprland/apps/games.lua`). Com a biblioteca aberta, a tela não apaga e o cursor some depois de 3 s parado (mexer o mouse o traz de volta), como em todo jogo. O gamemode é ligado pelo próprio Lichii ao abrir o jogo (opção `enable_gamemode`, ligada por padrão, em `~/.config/lichii/qt-config.ini`); para conferir, `gamemoded -s` com o jogo aberto.

**Pastas dos jogos de emulador** (em inglês, minúsculas; `<system>` com os nomes curtos do ES-DE: `switch`, `switch2`, `wiiu`, `ps4`, `ps5`). A estrutura completa do disco está em `/mnt/games/README.md`.

```
/mnt/games/emulation/
  emulators/          os emuladores (AppImages); um emulador pode servir a mais de um sistema
  bios/<system>/      firmware e chaves, quando o emulador pedir
  roms/<system>/      só os jogos-base (.nup, .nsp, .xci, .wua): é a pasta que o ES-DE lê
  extras/<system>/
    updates/          atualizações separadas do jogo
    dlc/              conteúdo adicional
    mods/             mods, uma subpasta por jogo
```

Os `.nup` já trazem uma atualização: o `[v131072]` no nome é a versão dela (o Longshot só aceita o Zelda com o "update v131072", [requisitos](https://longshot.magicbean.dev/requirements/)). Por isso eles ficam em `roms/`, não em `extras/`. Updates e DLC separados ficam fora de `roms/`, senão aparecem como jogos no ES-DE. Para um sistema novo, crie `roms/<system>/` e, se precisar, `extras/<system>/`.

## ES-DE: os emuladores num só lugar

O ES-DE (`emulationstation-de`, do AUR) lista os jogos de todas as plataformas e abre cada um no emulador certo. Os arquivos em `~/ES-DE/custom_systems/` e `~/ES-DE/theme-extras/` vêm deste repositório:

| Arquivo | O que define |
|---|---|
| `es_systems.xml` | os sistemas que faltam no ES-DE ou que mudam: hoje o `switch` (o do pacote procuraria em `~/ROMs`) e o `switch2` (Nintendo Switch 2), ambos no Lichii (no `switch`, o Eden e o Ryujinx ficam como alternativas, se instalados), com os jogos em `/mnt/games/emulation/roms/<system>` |
| `es_find_rules.xml` | onde achar cada emulador (`LICHII`: o AppImage em `/mnt/games/emulation/emulators`, em X11) |
| `theme-extras/linear-es-de/system/` | o que falta no tema Linear para um sistema novo: `logos/<tema>.svg`, `systemart/<tema>.webp` (800×800, com logo e ano), `metadata/<tema>.xml` e `metadata-custom/<tema>.xml`. Hoje o `switch2`: logo do Switch do tema com o "2" do logo oficial (Wikimedia Commons, domínio público) e foto do console de frente, sem o fundo branco ("Nintendo Switch 2 in Handheld Mode", de Crisco 1492, Commons, CC BY-SA 4.0) |

**Tema:** o Linear do pacote fica em `/usr/share` e não aceita arquivos a mais, e um tema em `~/ES-DE/themes` com o mesmo nome substitui o do pacote. O script `run_onchange_after_es-de-theme.sh.tmpl` monta `~/ES-DE/themes/linear-es-de` só com links para o tema do pacote e para os extras, e roda de novo quando o pacote é atualizado ou os extras mudam. Não edite essa pasta: ela é apagada e refeita. Sistema novo sem arte no tema: ponha os quatro arquivos em `theme-extras/` com o nome do `<theme>` do `es_systems.xml` e rode `chezmoi apply`.

O jogo abre com `lichii.AppImage -f -g <jogo>` (tela cheia, direto no jogo); o gamemode vem do próprio Lichii, só no jogo, não no ES-DE. O resto da config do ES-DE (`~/ES-DE/settings/es_settings.xml`, listas de jogos, imagens baixadas) é escrito pelo próprio ES-DE e fica fora do repositório.

**Workspaces, como um console** (`hyprland/games/placement.lua`): o ES-DE é um launcher, como o Big Picture. Abre em tela cheia no workspace em que você está (no 10, vai para o 9); aberto pelo Big Picture, fica por cima dele, no mesmo workspace. O jogo do Lichii abre no 10 da tela do ES-DE, mesmo com o foco na outra tela; ao fechar o Lichii, o foco volta ao ES-DE, de novo em tela cheia (parar o jogo sem fechar, em Emulation → Stop, deixa você na biblioteca do Lichii: o ES-DE fica preto até o Lichii fechar), e ao fechar o ES-DE aberto pelo Big Picture, ao Big Picture. No Big Picture do gamescope nada disso entra: o ES-DE e o jogo rodam dentro do gamescope, que fica onde abriu.

**Abrir pela Steam** (controle pelo Steam Input, e a Steam desliga as teclas falsas do controle):
1. Steam → **Adicionar um jogo** → **Adicionar um jogo não-Steam** → marque **ES-DE**.
2. Nas propriedades, **sem** opções de inicialização: o gamemode vem de cada emulador.

**Sem overlay da Steam**, nem no ES-DE nem no jogo (decisão de 2026-12-01). No ES-DE ele só apareceria em X11 (`SDL_VIDEODRIVER=x11`), e o ES-DE roda em Wayland. No jogo aberto pelo ES-DE não aparece, nem com o overlay tirado do ES-DE e devolvido só ao emulador (a ideia do ScopeBuddy do Bazzite); aberto direto pela Steam, aparece. Overlay no jogo, só com um atalho da Steam por jogo (Steam ROM Manager, o caminho do EmuDeck).

**Sistema novo:** crie `/mnt/games/emulation/roms/<system>` (e `extras/<system>/` se precisar); copie o bloco `<system>` do pacote (`/usr/share/es-de/resources/systems/linux/es_systems.xml`) para o `es_systems.xml.tmpl`, troque o `<path>` para essa pasta. Antes, veja se o emulador tem a opção de gamemode (o Lichii e o RetroArch têm) e ligue nela. Se não tiver, crie no `es_find_rules.xml.tmpl` um emulador `GAMEMODERUN` com a regra `systempath` `gamemoderun` e ponha `%PRECOMMAND_GAMEMODERUN%` antes do `%EMULATOR_...%`. Se o emulador for um AppImage em `emulation/emulators`, acrescente a regra dele no `es_find_rules.xml.tmpl`. A doc completa está no [`INSTALL.md` do ES-DE](https://gitlab.com/es-de/emulationstation-de/-/blob/master/INSTALL.md) (seções es_systems.xml e es_find_rules.xml).

## Recomps

Um recomp é um jogo de console recompilado para rodar nativo no PC. O builder de cada projeto monta o jogo **a partir da sua cópia** (por exemplo, um `.nup` em `/mnt/games/emulation/roms/switch2/`). Nem o builder nem o jogo ficam no repositório.

```
/mnt/games/
  emulation/          emuladores e jogos por sistema (veja o Lichii, acima)
  recomps/
    launchers/        AppImages dos builders, com o nome original (o launcher usa o arquivo para atualizar)
    vodka/            Vodka: o programa (trocado inteiro a cada versão)
    vodka-rc/         Vodka: a release candidate em teste (o vodka-win64.zip)
    longshot/         Zelda: Ocarina of Time
    mkw-recomp/       Mario Kart World
    <project>/        um por recomp, em minúsculas
```

**Longshot (Zelda: Ocarina of Time):** o sucessor do Hookshot. O Longshot Launcher (AppImage, de [longshot.magicbean.dev](https://longshot.magicbean.dev/)) monta o jogo e o atualiza. Ele só aceita a versão do jogo dos [requisitos](https://longshot.magicbean.dev/requirements/) (update v131072).

1. Baixe o `LongshotLauncher-*-x86_64.AppImage` para `/mnt/games/recomps/launchers/` e rode (`chmod +x` antes).
2. Monte o jogo a partir do `.nup` em `/mnt/games/emulation/roms/switch2/`, com a pasta de saída em `/mnt/games/recomps` (o padrão do launcher é `~/Games`). O launcher cria a pasta `rc` (o nome do canal); com o launcher e o jogo fechados, renomeie para `longshot` e confira os caminhos em três lugares:
   - `"folder"` e `"nup"` em `~/.local/share/longshot/launcher/builds.json`;
   - `"nup"` em `~/.local/share/longshot/launcher/settings.json`;
   - `builder=` em `/mnt/games/recomps/longshot/longshot_version.txt` (o AppImage em `launchers/`).
3. Apague as entradas que o launcher cria, `~/.local/share/applications/longshot.desktop` e a cópia em `~/Desktop`: elas abrem o launcher, e no menu fica só a do jogo.

| Para quê | Como |
|---|---|
| jogar | a entrada **Zelda: Ocarina of Time** do menu (`dev.magicbean.Longshot.desktop`, deste repositório): roda o AppImage com `--play`, que abre o jogo direto, com `gamemoderun` (o Longshot não liga o gamemode sozinho) |
| atualizar | o AppImage em `/mnt/games/recomps/launchers/`, que abre o launcher com o botão **Update** |

Saves em `~/.local/share/longshot/save`, fora da pasta do jogo: copie antes de cada update. O launcher também importa saves do Hookshot e dos emuladores.

**mkw-recomp (Mario Kart World):** o AppImage (de github.com/adriadam10/mkw-recomp) é o launcher e também o jogo: a pasta em `recomps/` guarda só o que ele monta.

1. Baixe o `mkw-recomp-*-x86_64.AppImage` para `/mnt/games/recomps/launchers/` e rode (`chmod +x` antes).
2. No launcher, escolha a pasta `/mnt/games/recomps/mkw-recomp` e monte o jogo a partir do `.nup` em `/mnt/games/emulation/roms/switch2/`. O caminho fica em `game_dir`, no `~/.local/share/mkw-recomp/mkw.ini`; a origem, em `setup-state.json` e `mods/.merged/state.json`, na pasta do jogo.
3. Copie o ícone para a pasta do jogo (a entrada do menu aponta para ele), extraído do próprio AppImage (SquashFS), sem executá-lo: `7z e /mnt/games/recomps/launchers/mkw-recomp-*.AppImage mkw-recomp.png -o/mnt/games/recomps/mkw-recomp`.

| Para quê | Como |
|---|---|
| jogar | a entrada **Mario Kart World** do menu (`mkw-recomp.desktop`, deste repositório): roda o AppImage com `--play`, que abre o jogo direto, com `gamemoderun` |
| configurar, mods, atualizar | a entrada **Mario Kart World Launcher** do menu (`mkw-recomp-launcher.desktop`, deste repositório): o mesmo AppImage, sem o `--play`. Não use o botão **Menu shortcut** do launcher: ele cria outro "Mario Kart World" no menu, que abre o launcher (o `.chezmoiremove` o apaga no próximo `apply`) |

O nome do AppImage leva a versão: se ela mudar, troque o `builder` em `[mkw]` no `.chezmoidata.toml` (vale para as duas entradas). No Longshot, o `$builder` no `dev.magicbean.Longshot.desktop.tmpl`.

**Na Steam** (jogo não-Steam adicionado pela entrada do menu): a Steam copia o comando e o ícone do `.desktop` só ao adicionar e nunca mais o lê. Se o caminho ou a versão do AppImage mudar, remova o jogo da biblioteca e adicione de novo pela entrada do menu (ou corrija o ícone e as opções de inicialização em Propriedades). O ID do atalho vem do comando e do nome, que não mudam (`gamemoderun` e o nome da entrada), então a capa, o fundo e o logo continuam.

**Vodka (jogo de Xbox Series):** uma camada de compatibilidade ([skuza-oss/vodka](https://github.com/skuza-oss/vodka), GPL-3.0; no lugar do Larp desde 2026-12-17) que roda a sua extração do jogo. O pacote de Linux traz um launcher nativo (`vodka-launcher`, GTK + WebKitGTK) que roda o `vodka.exe` pelo Proton via `umu-run`. Os dados usam o mesmo formato do Larp: os saves e o `settings.ini` do F10 vieram de lá.

| Onde | O quê |
|---|---|
| `/mnt/games/recomps/vodka/` | o programa (`vodka-linux-x86_64.tar.gz` da release, extraído); trocado inteiro a cada versão |
| `/mnt/games/vodka/` | os dados: saves e `settings.ini` (`data/7952987A/`), cache de shaders e pipelines (`cache/`, sem compressão do btrfs), prefixo do Proton (`proton/`) e as DLLs do DLSS (`dlss/`). Nunca muda ao atualizar |
| `~/.config/vodka/launcher-config.json` | **fora** do repositório: as escolhas do launcher, com o caminho da sua extração do jogo |

1. Pacotes: `sudo pacman -S umu-launcher cabextract webkit2gtk-4.1`.
2. Baixe da [página de releases](https://github.com/skuza-oss/vodka/releases) o `vodka-linux-x86_64.tar.gz` e o `SHA256SUMS.txt`, confira com `sha256sum -c --ignore-missing SHA256SUMS.txt` e extraia a pasta `vodka/` como `/mnt/games/recomps/vodka`.
3. Dados: `mkdir -p /mnt/games/vodka/cache` e `btrfs property set /mnt/games/vodka/cache compression none` (antes da primeira abertura).
4. Abra `/mnt/games/recomps/vodka/vodka-launcher` e escolha o executável do jogo (`game_scarlett_master.exe`). Os caminhos de dados (`/mnt/games/vodka/data`), cache (`/mnt/games/vodka/cache`) e prefixo (`/mnt/games/vodka/proton`, em **System → Runner paths**) vão no launcher; em branco, ele usa `~/.local/share/vodka` e `~/.cache/vodka`, no disco do sistema.
5. **System:** Runner **Proton**; **Check setup**; se faltar o compilador de shaders, **Install shader compiler…** (baixa da Microsoft e confere o hash). Depois **Prepare shaders** (Full) antes da primeira partida.

| Para quê | Como |
|---|---|
| jogar | `/mnt/games/recomps/vodka/vodka-launcher` → **Play** (F10 configurações no jogo). Feche o jogo antes do launcher |
| atualizar | à mão (o Linux não tem atualizador), com o jogo e o launcher fechados: baixe e confira o `tar.gz` novo e extraia numa pasta nova. O pacote não traz o que o launcher baixou depois: copie da `vodka/` atual para a nova o `d3dcompiler_47.dll`, o `SDL3.dll` (com o `sdl3-license.txt`) e as pastas `dlss/`, `streamline/` e `mfg/`. Depois apague a `vodka/` e ponha a nova no lugar. No launcher, **Use bundled core** se ele apontar o core antigo |
| problemas | **Logs** no launcher; pelo terminal, `~/.cache/vodka/last-run.log` |

**Release candidate (`vodka-rc`):** as RCs (a v0.9.0-rc.4 desde 2026-12-21) saem sem o pacote de Linux, só com o `vodka-win64.zip`, que já traz o `linux/run.sh`. O script `vodka-rc` faz o papel do launcher, lado a lado com a versão estável, que fica intacta. O resto das opções gráficas vai no F10. A pesquisa por trás dos valores está no vault de inspirações (`reports/Vodka 0.9 RC no Linux.md`).

| Onde | O quê |
|---|---|
| `/mnt/games/recomps/vodka-rc/` | o `vodka-win64.zip` da RC, extraído, com `d3dcompiler_47.dll`, `SDL3.dll` (e a licença), `dlss/`, `streamline/`, `mfg/` e `ultrawide/` copiados da `vodka/` |
| `/mnt/games/vodka-rc/` | dados, cache (sem compressão) e prefixo próprios, copiados da `/mnt/games/vodka/` com `cp -a --reflink=always` (no btrfs, sem ocupar espaço até mudarem); `last-run.log` |

- **Card budget** (`--budget`, padrão 13000 MB, medido com o 4K na TV; mais que isso o jogo consome e a placa passa de 15,3 GB): o Vodka não enxerga uns 2 GB de VRAM (frame generation e Ray Reconstruction do DLSS, vkd3d, driver). Sem um teto, ele enche a placa e o Hyprland trava (`Failed to allocate NVKMS memory` no `journalctl -k`). Confira no log a linha `card memory: budget 13000 MB (--card-budget)` e, jogando, `nvidia-smi` abaixo de ~15,5 GB; se passar, baixe 500 MB por vez.
- **Frame generation** ligada no F10: o script desliga o frame pacing novo (`LARP_FRAME_PACING=0`), que impede os quadros gerados de aparecer (issue #4946).
- **Trocar de RC:** baixe o `vodka-win64.zip` e o `SHA256SUMS.txt` (`gh release download -R skuza-oss/vodka <tag> -p vodka-win64.zip -p SHA256SUMS.txt`), confira, extraia numa pasta nova, copie os runtimes da `vodka-rc/` atual e troque as pastas. `vodka-rc --prepare` antes de jogar se as notas falarem de shaders novos.
- **Voltar à estável:** abra o `vodka-launcher` como sempre; para limpar, apague `/mnt/games/recomps/vodka-rc` e `/mnt/games/vodka-rc`. Quando a estável sair com o pacote de Linux, os dados da RC podem virar os principais.

**Antes de atualizar**, leia nas notas da release o aviso do cache: algumas versões recompilam todos os shaders uma vez. Depois de atualizar o driver NVIDIA, apague `/mnt/games/vodka/cache/*` se aparecerem engasgos (os saves ficam em `data/`).

**Um recomp novo:**
1. Baixe o builder só da página de releases do projeto e confira o `sha256`.
2. Monte o jogo em `/mnt/games/recomps/<project>`.
3. Descubra a classe da janela (`hyprctl clients` com o jogo aberto) e acrescente na lista `games` de `hypr/hyprland/games/catalog.lua`.
4. Copie o `.desktop.tmpl` do Longshot em `private_dot_local/private_share/applications/`, com o nome `<classe>.desktop.tmpl`, e troque os caminhos. O padrão do `Exec` é `gamemoderun <AppImage> --play`. Valide com `desktop-file-validate`.
5. Se o jogo foi montado em outro lugar: com ele fechado, `mv` da pasta para `/mnt/games/recomps/<project>`, e troque o caminho na configuração do builder e na entrada que o builder criou.

## Ver as métricas de um jogo e limitar o FPS
O MangoHud não roda por padrão: os jogos abrem só com o gamemode. É o jeito mais comum na comunidade (README do MangoHud, ArchWiki), e assim um jogo que não se dá com ele não trava sem você saber por quê.

| Onde | Ver as métricas | Parar |
|---|---|---|
| Steam, desktop | opções de inicialização: `mangohud gamemoderun %command%` (começa visível; Shift direito+F12 esconde) | voltar para `gamemoderun %command%` |
| Heroic | nas configurações do jogo, ligue **MangoHud** | desligar a opção |
| Big Picture no gamescope | SUPER+F12, em qualquer jogo (é o mangoapp do gamescope, sem mexer nas opções) | SUPER+F12 |
| Emulador ou recomp | uma vez pelo terminal: `mangohud <programa>` | fechar |

As duas formas leem o mesmo `~/.config/MangoHud/MangoHud.conf`. Logs: Shift esquerdo+F2, gravados no `$HOME`.

**Limite de FPS: 3 abaixo da taxa da tela.** Encostar na taxa da tela tira o jogo do VRR e traz o atraso do V-Sync; 3 abaixo é a recomendação da Blur Busters. Monitor de 240 Hz → **237**, de 144 Hz → **141**; TV a 60 Hz → **57**. O limite fica fora do MangoHud: não pode depender do HUD, e o limitador dele já travou jogos aqui. Por jogo, nesta ordem:

| Caso | Como |
|---|---|
| o jogo tem limitador próprio | **141** no menu do jogo (o melhor: não acrescenta atraso) |
| não tem (Proton) | opções de inicialização: `DXVK_FRAME_RATE=141 VKD3D_FRAME_RATE=141 gamemoderun %command%` (DXVK: DX9 a DX11; VKD3D: DX12) |
| gamescope | nada: o `steam-bigpicture --gamescope` passa `-r` = taxa − 3 ao gamescope |
| emuladores e recomps | nada: os jogos rodam a 30 ou 60 |

Com o MangoHud ligado, confira: FPS estável perto de 141, e o menu do monitor mostrando a frequência acompanhando o FPS (o VRR agindo).
