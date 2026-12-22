# dotfiles

Configuração do meu Arch Linux com Hyprland, gerenciada pelo [chezmoi](https://www.chezmoi.io/).

Este README tem três partes:
1. **O que tem aqui**: o que cada pasta configura e como as peças se encaixam.
2. **Instalação**: o passo a passo numa máquina nova.
3. **Manutenção**: os comandos do dia a dia, o que cada um faz e as receitas para as situações comuns.

Se estiver perdido, vá direto para [Manutenção: o ciclo básico](#o-ciclo-básico).

---

## Sumário

- [O que tem aqui](#o-que-tem-aqui)
  - [O ambiente](#o-ambiente)
  - [Mapa do repositório](#mapa-do-repositório)
  - [Scripts em ~/.local/bin](#scripts-em-localbin)
  - [Temas: Catppuccin Mocha e Noctalia](#temas-catppuccin-mocha-e-noctalia)
  - [Tela de bloqueio e tela de login](#tela-de-bloqueio-e-tela-de-login)
  - [Workspaces e monitores](#workspaces-e-monitores)
  - [Atalhos principais](#atalhos-principais)
- [Instalação numa máquina nova](#instalação-numa-máquina-nova)
  - [1. Pacotes](#1-pacotes) · [2. Aplicar](#2-aplicar-os-dotfiles) · [3. zsh](#3-zsh-como-shell-padrão) · [4. Ajustes](#4-ajustes-desta-máquina) · [5. Primeira abertura](#5-primeira-abertura-de-cada-programa)
  - Opcionais: [6. Lichii](#6-emulador-lichii-opcional) · [7. ES-DE](#7-es-de-os-emuladores-num-só-lugar-opcional) · [8. Recomps](#8-recomps-opcional) · [9. Bruno](#9-bruno-opcional) · [10. Tela de login](#10-tela-de-login-noctalia-greeter-opcional)
- [Manutenção](#manutenção)
  - [Como o chezmoi pensa](#como-o-chezmoi-pensa)
  - [O ciclo básico](#o-ciclo-básico)
  - [Comandos do dia a dia](#comandos-do-dia-a-dia)
  - [Prefixos dos nomes de arquivo](#prefixos-dos-nomes-de-arquivo)
  - [Receitas](#receitas)
  - [Antes de cada push](#antes-de-cada-push)
  - [Atualizar programas e plugins](#atualizar-programas-e-plugins)
  - [Quando algo dá errado](#quando-algo-dá-errado)
- [O que fica fora do repositório](#o-que-fica-fora-do-repositório)

---

## O que tem aqui

### O ambiente

| Camada | Programa | Papel |
|---|---|---|
| Sessão | **uwsm** | inicia o Hyprland como sessão do systemd, a partir da tela de login |
| Tela de login | **Noctalia Greeter** (greetd) | login com a cara do Noctalia; sem ele, o login de texto do tty1 abre o Hyprland pelo `.zprofile` |
| Compositor | **Hyprland** 0.57 | janelas, workspaces, monitores e atalhos; config em **Lua** |
| Shell gráfico | **Noctalia** | barra, launcher, notificações, bloqueio de tela, wallpaper e tema |
| Terminal | **Ghostty** | terminal padrão (JetBrainsMono Nerd Font) |
| Multiplexador | **tmux** 3.8 | sessões persistentes; prefixo **Ctrl+Space** |
| Shell | **zsh** | config em `~/.config/zsh` (via `ZDOTDIR`), modo vi, fzf-tab |
| Prompt | **Starship** | prompt de 2 linhas no estilo padrão do Starship (`pasta on  branch [status] via  versão took 3s`), com os ícones do preset nerd-font-symbols |
| Editor | **Neovim** + LazyVim | tema do sistema: o plugin do mesmo tema do Noctalia, fundo transparente (veja Temas) |
| Ferramentas de terminal | fzf, fd, bat, eza, zoxide, yazi, lazygit, ripgrep | busca, preview, `ls`, `cd` inteligente, arquivos, git |
| Arquivos (gráfico) | **Luciole** | gerenciador de arquivos do Noctalia, o padrão: SUPER+SHIFT+F e "abrir pasta" dos apps; no terminal, `luciole <pasta>`, ou o yazi |
| Linguagens | **mise** | Go (latest) e Node (LTS) |
| Jogos | Steam, Heroic, gamescope, gamemode, MangoHud, GE-Proton | jogos no 10 da tela, um workspace só deles, Big Picture onde você pedir, HDR na TV |

O hardware é uma placa NVIDIA (RTX 5080, `nvidia-open`), um monitor QHD 240 Hz (`DP-2`, o principal), um Full HD 144 Hz (`DP-3`) na vertical à esquerda dele e uma TV LG C4 (`HDMI-A-1`) em cima, usada só para jogar.

### Mapa do repositório

No chezmoi, o nome de cada arquivo no repositório diz onde ele vai parar: `dot_config/` vira `~/.config/`, e `private_dot_local/` vira `~/.local/` com permissão só para o seu usuário. Veja [Prefixos dos nomes de arquivo](#prefixos-dos-nomes-de-arquivo).

```
.
├── .chezmoidata.toml            dados que mais de um template usa (caminho do Lichii)
├── .chezmoiexternal.toml        clona o TPM (plugins do tmux)
├── .chezmoiignore               arquivos do repo que NÃO vão para ~ (este README)
├── .chezmoiremove               arquivos que saíram do repo e devem sumir de ~
├── .chezmoitemplates/
│   └── starship-palette.toml    paleta Catppuccin Mocha padrão do Starship
├── run_onchange_after_bat-cache.sh.tmpl   monta o cache de temas do bat
├── run_onchange_after_mime-defaults.sh     apps padrão do xdg-open (pastas: Luciole; vídeos: mpv; imagens: imv; PDF: zathura)
├── run_onchange_after_es-de-theme.sh.tmpl  monta o tema Linear do ES-DE com os extras (Switch 2)
├── system/noctalia-greeter/greeter.toml   tela de login (greetd); não vai para ~, instala com sudo (seção 10)
├── system/wayland-sessions/hyprland-uwsm-quiet.desktop   sessão do greeter com a saída do uwsm no journal; idem
├── tests/hypr-jogos.sh          testes dos jogos e launchers num Hyprland aninhado; não vai para ~
├── ES-DE/custom_systems/        ~/ES-DE: sistemas e regras de emulador do ES-DE (Switch, Switch 2)
├── ES-DE/theme-extras/          ~/ES-DE: logo, arte e metadados que faltam no tema Linear (Switch 2)
├── dot_gitconfig                ~/.gitconfig (e-mail noreply, credenciais via gh, commits assinados por SSH, ajustes do Omarchy)
├── dot_zshenv                   ~/.zshenv: só aponta o ZDOTDIR para ~/.config/zsh
├── dot_config/                  ~/.config/
│   ├── hypr/                    Hyprland (Lua)
│   │   ├── hyprland.lua         ponto de entrada: carrega os outros arquivos
│   │   ├── variables.lua        apps, telas e valores usados pelos outros arquivos
│   │   ├── dot_luarc.json       o Neovim completa e valida a API hl (Lua 5.5, a do Hyprland 0.57)
│   │   ├── stylua.toml          formato do código (tabs, 120 colunas), para o StyLua
│   │   ├── dot_styluaignore     o StyLua pula o noctalia.lua (gerado)
│   │   ├── .styluaignore        o mesmo na fonte, onde ele é o create_noctalia.lua (o chezmoi não o leva)
│   │   ├── create_noctalia.lua  cores das bordas (gerado pelo Noctalia)
│   │   ├── xdph.conf            portal de captura de tela (hyprlang): token de restauração
│   │   │                        marcado, para o Chrome não pedir a tela duas vezes
│   │   ├── hyprland/            um arquivo por seção: monitors, general, decoration,
│   │   │                        animations, input, misc, execs, rules, tags, keybinds
│   │   │                        (rules: regras gerais e listas de tag por categoria;
│   │   │                        tags: o que cada tag faz, carregado depois dos apps)
│   │   │   ├── animations/      conjuntos de animação (smooth, caelestia, omarchy,
│   │   │   │                    spring, macos, snappy); o ativo se escolhe em
│   │   │   │                    `animations` no variables.lua
│   │   │   ├── games/           jogos e launchers: catalog.lua (quem é jogo, quem não é,
│   │   │   │                    quem é launcher; só dados) e a lógica que o lê: rules,
│   │   │   │                    placement (onde ficam), process (nativos da Steam), cursor
│   │   │   └── apps/            o que é de um app só, inclusive as listas de tag dele
│   │   │                        (Steam, Battle.net, Discord, Bitwarden, Obsidian, PiP, Noctalia, console)
│   │   └── utils/               functions.lua (bind, run, window, tags) e
│   │                            workspaces.lua (10 por tela: monitor 1–10, TV 11–20) e
│   │                            layouts.lua (dwindle ou scrolling por workspace, salvo)
│   ├── uwsm/env, env-hyprland   variáveis de ambiente da sessão (NVIDIA, Qt, PATH...)
│   ├── noctalia/config.toml     config do Noctalia (tema, templates, notificações, tela de
│   │                            bloqueio, sync do greeter)
│   ├── noctalia/templates/      templates próprios do Noctalia (nvim.lua: modo e cores para o Neovim;
│   │                            tmux.conf: cores da barra do tmux)
│   ├── ghostty/                 config do terminal + tema + glass.css (pede o blur ao Hyprland)
│   ├── systemd/user/            drop-in das unidades do Ghostty: OOMPolicy=continue (um build que estoura
│   │                            não derruba o servidor do tmux; depois do apply, systemctl --user daemon-reload)
│   ├── tmux/tmux.conf           tmux (atalhos, barra, plugins)
│   ├── tmux/theme.conf          cores e estilos do tmux (Mocha, ou o tema do Noctalia)
│   ├── zsh/                     .zshrc, .zprofile e conf.d/ (um arquivo por assunto)
│   ├── nvim/                    LazyVim (com lazy-lock.json); lua/config/theme.lua segue o tema do sistema
│   ├── modify_starship.toml     prompt (template de modificação, veja Temas)
│   ├── btop/modify_btop.conf    só o vim_keys; o resto do btop.conf é do btop e do Noctalia
│   ├── lazygit/                 config + tema
│   ├── yazi/, bat/, fzf/, eza/  temas e config das ferramentas
│   ├── mise/config.toml         versões de Go e Node
│   ├── google-chrome/NativeMessagingHosts/   registro do chrome-ytdlp-host para a extensão Download Video
│   ├── paru/paru.conf           helper do AUR (substitui o /etc/paru.conf: repete as opções dele)
│   └── MangoHud/                HUD de FPS nos jogos
└── private_dot_local/
    ├── bin/                     ~/.local/bin: scripts próprios (abaixo)
    └── private_share/
        ├── applications/        atalhos de menu do Lichii, dos recomps, do Bruno e do yazi no Ghostty; e os escondidos do launcher (Hidden=true: Java, utilitários Qt do v4l-utils, uuctl, CMake e LibreOffice Base, Draw, Math e Start Center), como no launcher.hides do Omarchy
        ├── chrome-extensions/   extensões do Omarchy para o Chrome: WhatsApp Slim (o WhatsApp Web no tema do sistema e,
        │                        em janela estreita, a lista de conversas só com as fotos) e Download Video (Alt+Shift+D, yt-dlp)
        └── noctalia/plugins/    (stylua.toml: formato dos plugins em Luau, fica só na fonte)
            ├── themes/          plugin próprio: seletor de temas (painel e /theme no launcher) e carrossel de papéis de parede
            ├── keybinds/        plugin próprio: cola dos atalhos do Hyprland num painel (SUPER+F1)
            ├── indicators/      plugin próprio: não perturbe, night light e caffeine na barra, só enquanto ligados (como no Omarchy)
            └── reminders/       plugin próprio: lembretes (painel no SUPER+CTRL+R e indicador na barra), pelo script timer
```

**zsh por assunto** (`dot_config/zsh/conf.d/`): `options`, `history`, `completion`, `vi-mode`, `tools` (starship, zoxide, fzf, mise, bat como `man`), `aliases` e `plugins` (autosuggestions e syntax-highlighting, sempre por último). O `.zshrc` carrega todos em ordem.

O login é pelo Noctalia Greeter ([instalação, seção 10](#10-tela-de-login-noctalia-greeter-opcional)). Sem ele, o `.zprofile` abre o Hyprland sozinho ao fazer login no **tty1** (continua valendo como reserva).

### Scripts em ~/.local/bin

| Script | O que faz | Como se usa |
|---|---|---|
| `launch-or-focus` | foca a janela do app se já estiver aberta; senão, abre | usado pelos atalhos dos apps de janela única (Discord, Obsidian, OBS, k9s, Heroic) |
| `keybinds` | lista todos os atalhos do Hyprland num fzf pesquisável, no terminal; `--tsv` entrega a lista ao plugin `mauriciotp/keybinds` | `keybinds` (o **SUPER+F1** abre o painel do plugin) |
| `tmux-sessionizer` | escolhe uma pasta do zoxide e abre/entra na sessão tmux dela | **Ctrl+Space f** no tmux |
| `tv-toggle` | liga/desliga a TV no Hyprland, no 4K de maior taxa que o driver oferecer | **SUPER+ALT+O**, ou `tv-toggle on\|off` |
| `steam-bigpicture` | Steam Big Picture no workspace atual da tela pedida, em tela cheia, sem gamescope; com `--gamescope`, a Steam inteira dentro do gamescope (na TV, com HDR) | **SUPER+CTRL+SHIFT+G** no monitor, **+ALT** na TV; **SUPER+CTRL+SHIFT+B** e **+ALT** com gamescope (na TV, com HDR); `--here` na tela em foco; `--sdr`, `--itm` (HDR "falso" para jogos SDR), `--sdr-nits N` para o HDR do gamescope; `--desktop` abre a Steam normal (**SUPER+SHIFT+G**). O mesmo atalho fecha o Big Picture (ou sai do gamescope). O HUD do gamescope é o mangoapp, oculto até o **SUPER+F12** |
| `hdr` | roda um jogo com HDR quando ele abre na TV (Wine Wayland do GE-Proton); em outra tela ou dentro do gamescope (que já faz o HDR), normal. O mesmo `hdr` serve pelo desktop e pelo Big Picture no gamescope | opção de inicialização: `hdr gamemoderun %command%`; terminal: `hdr ./jogo`; Heroic: `hdr` no wrapper |
| `vodka-rc` | roda a release candidate do Vodka pelo `linux/run.sh` do pacote (as RCs não têm launcher de Linux), com dados próprios, o GE-Proton mais novo, card budget e um vigia que fecha o jogo na primeira falha de VRAM ou Xid do kernel ([veja](#8-recomps-opcional)) | `vodka-rc` (Series X, 13000 MB); `--console series-s`, `--budget MB`, `--prepare` (shaders), `--dry-run`, `--print-env` |
| `update-ge-proton` | baixa a versão mais nova do GE-Proton para a Steam | `update-ge-proton` (depois reinicie a Steam) |
| `capture-text` | texto (OCR, `tesseract` em português e inglês) ou QR code (`zbarimg`, com `--qr`) de uma região, para o clipboard; recebe a imagem do seletor de região do Noctalia | **SUPER+CTRL+X** (texto), **SUPER+CTRL+SHIFT+X** (QR); `capture-text < print.png`. Pacotes: `tesseract tesseract-data-por tesseract-data-eng zbar` |
| `timer` | lembrete: notificação crítica e alarme daqui a N minutos, por uma unidade transitória do systemd (continua se o terminal ou o Noctalia fecharem) | `timer 25 "Pausa"`, `timer show`, `timer cancel <unidade>`, `timer clear`; **SUPER+CTRL+R** abre o painel do plugin `mauriciotp/reminders` |
| `webapp-install`, `webapp-launch` | **webapp**: um atalho no launcher que abre um site numa janela própria do **Google Chrome** (`--app`, sem abas), como no Omarchy. O Chrome é também o navegador padrão (SUPER+SHIFT+B e os links, desde 2026-12-18); o Firefox continua instalado | `webapp-install WhatsApp web.whatsapp.com <url-do-ícone>`; `webapp-install --class <url>` mostra a classe da janela, para regras e para um atalho com o launch-or-focus (`apps` em `variables.lua`). Pacote: `google-chrome` (AUR) |
| `tui-install` | **TUI**: um atalho no launcher para um programa de terminal, no Ghostty. `float` usa a classe `com.mauricio.float` (flutua em 60% × 70%); `tile` dá a classe `com.mauricio.tui.<nome>` | `tui-install Lazydocker lazydocker tile` |
| `webapp-remove` | apaga um webapp ou TUI criado pelos dois acima; sem nome, lista os que existem | `webapp-remove WhatsApp`, `webapp-remove` |
| `chrome-ytdlp-host` | baixa com o `yt-dlp` o vídeo da aba do Chrome (YouTube e [muitos outros sites](https://github.com/yt-dlp/yt-dlp/blob/master/supportedsites.md)), para `~/Videos/Downloads` (ou `$YTDLP_DIR`): o progresso numa notificação que se atualiza no lugar e, no fim, a miniatura e o botão **Open** (mpv). É o host nativo da extensão Download Video (abaixo) | **Alt+Shift+D** no Chrome, ou o ícone da extensão; `chrome-ytdlp-host --download <url>` sem o Chrome |
| `media-seek` | volta ou avança alguns segundos no player de mídia (o que está tocando, senão o pausado), pelo `playerctl`. Os atalhos **SUPER+CTRL+[** (−5 s) e **SUPER+CTRL+]** (+5 s) voltam e avançam sem tirar o foco da janela atual, para acompanhar um tutorial no outro monitor: com o YouTube aberto, mandam a seta à janela dele (o Chrome ignora o seek do MPRIS), e o **SUPER+CTRL+espaço** manda o `k` (play/pause; as teclas de mídia do teclado vão sempre pelo Noctalia, ao player que a barra mostra, e com **SHIFT** (ou **SUPER+CTRL+SHIFT+espaço**) trocam de player, como no Omarchy); sem ele (mpv, Spotify), usam este script e o Noctalia | `media-seek -10`, `media-seek +5`. Pacote: `playerctl` |
| `theme-set` | troca o tema do Noctalia (as 10 paletas embutidas) e volta o último papel de parede usado com ele (na primeira vez, um sorteado da pasta do tema, `~/Pictures/Wallpapers/<tema>/`: `catppuccin`, `nord`, `rose-pine`...); aponta o seletor de papel de parede para essa pasta; remonta o cache do bat | **SUPER+CTRL+T** (ou `/theme` no launcher), ou `theme-set Nord`; sem argumento, lista os temas |

**Download Video** (extensão do Omarchy, em `~/.local/share/chrome-extensions/yt-dlp`): o Alt+Shift+D (ou o ícone dela) manda a URL da aba para o `chrome-ytdlp-host`, pelo *native messaging* do Chrome. O registro do host (`~/.config/google-chrome/NativeMessagingHosts/com.mauricio.ytdlp.json`) só aceita a extensão com o ID `dedjgknigfeelejglamclffonmophnfl`, que o campo `key` do manifest fixa; carregada sem compactação, ela mantém esse ID. Carrega-se como a de baixo. Se depois de carregar a tecla não funcionar, atribua à mão em `chrome://extensions/shortcuts` (linha **Download Video**): o Chrome Sync guarda os atalhos das extensões na conta Google, e a da época do Omarchy deixou o Alt+Shift+D preso à versão empacotada dele (`dmacfjpb...`), que não existe mais. Editar o `Preferences` não adianta, porque o Sync traz a reserva de volta; atribuída pela página, ela substitui a da conta (2026-12-17).

**WhatsApp Slim** (extensão do Omarchy, em `~/.local/share/chrome-extensions/whatsapp-slim`): o WhatsApp Web segue o tema claro/escuro do sistema e, com a janela até 1100 px de largura, a lista de conversas vira uma coluna só com as fotos (e o contador de não lidas). O Chrome oficial não aceita extensão pela linha de comando (o Omarchy usa uma política de sistema com o pacote assinado), então ela se carrega uma vez à mão: `chrome://extensions` → **Modo do desenvolvedor** → **Carregar sem compactação** → escolher a pasta. Mudou o CSS: o botão de recarregar da extensão, na mesma página.

A função de shell **`tdl`** (em `aliases.zsh`) monta um layout de trabalho no tmux: Neovim à esquerda, a IA à direita (padrão `claude`) e um terminal embaixo. Uso: `tdl` ou `tdl claude`.

**`tds`** monta o layout "quadrado": Neovim e lazygit em cima, terminal e a IA embaixo. Serve para acompanhar no lazygit o que a IA muda enquanto ela trabalha. Uso: `tds` ou `tds codex`.

Outros atalhos do shell, do bash do Omarchy: `ls` já em lista longa (`lsa` com os ocultos, `lt` árvore de dois níveis com o git), `cd` com o zoxide (pasta que existe entra; senão, o zoxide procura e mostra para onde foi; sem argumento, a home), `..`/`...`, `n` (Neovim, sem argumento abre a pasta), `open` (abre com o app padrão, solto do terminal), `ff`/`eff` (escolher um arquivo no fzf / abrir no editor), `g` (git), `d` (docker), `t` (tmux na sessão `main`) e `mup` (`mise up`).

As funções **`ga`** e **`gd`** (também em `aliases.zsh`) cuidam de git worktrees: `ga feat/login` cria a branch numa pasta irmã do repositório (`gobid` → `gobid--feat-login`) e entra nela; `gd`, dentro dela, volta ao repositório e apaga a worktree e a branch. Sem `-f`, o `gd` não perde nada: recusa se houver mudanças não commitadas e mantém a branch se ela tiver commits não mesclados. `gd -f` força os dois.

Para vários agentes em paralelo, **`tdw`** (dentro do tmux, de qualquer worktree do repositório) abre o `tdl` em cada worktree, uma janela do tmux para cada: a atual fica com a principal (se ela tiver um painel só; senão, a principal ganha janela nova), e as criadas pelo `ga` ganham janelas próprias. Cada agente trabalha na sua pasta, sem mexer nos arquivos dos outros. Rodar de novo só abre as worktrees que ainda não têm janela. Uso: `tdw` ou `tdw claude`.

### Temas: Catppuccin Mocha e Noctalia

Esta é a parte menos óbvia do repositório.

O **Noctalia** colore os outros programas: quando o tema dele muda, ele reescreve os arquivos de tema do Ghostty, Hyprland, btop, fzf, bat, yazi, lazygit, Luciole e Starship. O do Luciole (`~/.config/luciole/colors.toml`, template embutido) também fica fora do repositório. O do btop (template embutido `btop`) fica fora do repositório: o Noctalia gera `~/.config/btop/themes/noctalia.theme` e põe `color_theme = "noctalia"` no `btop.conf`. Esse arquivo não é versionado inteiro: o `modify_btop.conf` só garante `vim_keys = true` (h j k l, g e G nas listas; ajuda e kill em Shift+H e Shift+K) e mantém o resto, tema incluído. O tema padrão é o Catppuccin escuro, que gera exatamente a paleta **Catppuccin Mocha**.

**Trocar de tema** (**SUPER+CTRL+T**): seletor do plugin local `mauriciotp/themes` (`~/.local/share/noctalia/plugins/themes`, painel `themes.luau`; inspiração: um print de outro setup).
- Uma linha por tema, com a cor e a paleta. A selecionada vira um cartão com o nome grande e a prévia do papel de parede que o tema usaria, com degradê na borda esquerda (`theme-set --themes` e `--fades`, em `~/.cache/theme-set/thumbs`). ↑/↓ ou a roda navegam, Enter aplica.
- No launcher, `/theme` dá a mesma lista, simples (`provider.luau`). As paletas e o apelido de cada tema ("rose-pine") ficam no `palettes.luau`, compartilhado pelos dois; as paletas ficam escritas ali porque o Noctalia só informa as cores do tema ativo. Quem aplica é o `theme-set`.
- **Papel de parede do tema:** o **último que esteve na tela com ele** (o que estava quando você saiu do tema, inclusive um escolhido pelo SUPER+CTRL+W), de qualquer pasta de tema, guardado em `~/.local/state/theme-set/<tema>`. Na primeira vez, ou se o arquivo sumiu, um sorteado de `~/Pictures/Wallpapers/<tema>/` (`catppuccin`, `nord`, `rose-pine`...; pasta vazia ou ausente: só as cores mudam). Um da raiz, ainda sem tema, não é lembrado: ao voltar ao tema, volta o último guardado.
- **Emprestar um papel de parede de outro tema** (como no Omarchy): um link simbólico na pasta do tema, que conta no seletor e no sorteio sem duplicar o arquivo, ex.: `ln -s ../nord/wallhaven-ey7prw.jpg ~/Pictures/Wallpapers/catppuccin/`.

**Trocar de papel de parede:**
- **SUPER+CTRL+W:** carrossel com as imagens do tema atual, links simbólicos inclusive (painel `wallpapers.luau` do mesmo plugin; inspiração: um print de outro setup). A lista e as miniaturas vêm do `theme-set --wallpapers` e `--thumbs` (em `~/.cache/theme-set/thumbs`, geradas só uma vez). ←/→ navega com animação, Enter aplica, a busca filtra pelo nome.
- **SUPER+CTRL+ALT+W:** a grade de miniaturas do Noctalia. Também mostra **só a pasta do tema atual**, mas sem os links: o `theme-set` troca o `wallpaper.directory` do Noctalia (`noctalia msg config-set`, que grava no `settings.toml`). Tema sem papel de parede: a pasta inteira, com as subpastas juntas pelo botão **Flatten** do seletor, que o Noctalia guarda no `~/.local/state/noctalia/state.toml` (fora do repositório; numa instalação nova, ligue uma vez).

O tema escolhido fica no `settings.toml` do Noctalia, fora do repositório.

Quero que os dotfiles funcionem **com e sem** o Noctalia. Por isso cada arquivo de tema está no repositório com o Mocha, de um destes dois jeitos:

| Tipo | Arquivos | Comportamento |
|---|---|---|
| `create_` | `ghostty/themes/noctalia`, `hypr/noctalia.lua`, `fzf/themes/noctalia.sh`, `bat/themes/noctalia.tmTheme`, `yazi/flavors/noctalia.yazi/`, `lazygit/themes/noctalia.yml` | o chezmoi cria o arquivo **só se ele não existir**. Depois disso, nunca mais mexe nele: o Noctalia pode reescrever à vontade |
| `modify_` | `starship.toml`, `lazygit/config.yml`, `btop/btop.conf` | o Noctalia escreve o tema **dentro** desses arquivos. O chezmoi monta o arquivo com a config do repositório e **mantém o bloco de tema que já estiver no arquivo**. Se não houver bloco (instalação nova), usa o Mocha. O do btop é o contrário: mantém o arquivo inteiro e só troca a linha `vim_keys` |

Na prática:
- **Instalação nova sem o Noctalia:** tudo sai em Catppuccin Mocha.
- **Com o Noctalia:** ele troca os temas quando você muda o tema dele, e o `chezmoi diff` continua limpo, sem nada para "re-adicionar".
- **Os arquivos se chamam `noctalia`** mesmo com o Mocha dentro, porque são os nomes que o Noctalia sobrescreve e que as configs (`theme = noctalia`) procuram.
- **Atenção:** os arquivos `modify_` (`starship.toml`, `lazygit/config.yml` e `btop/btop.conf`) só se editam pelo repositório, com `chezmoi edit`. O `chezmoi re-add` **não funciona** neles. Veja [Editar um arquivo modify_](#editar-um-arquivo-modify_).

**tmux:** segue o tema por um template próprio, e não pelo comunitário "tmux" (que reescreve o `tmux.conf` em `~` e troca o visual da barra).
- O `noctalia/templates/tmux.conf` (entrada `[theme.templates.user.tmux]`) gera `~/.local/state/noctalia/tmux.conf`, só com as cores (`@thm_bg`, `@thm_accent`...): as do terminal e o `secondary` como destaque (o peach, no Catppuccin).
- O `tmux/theme.conf` define o Mocha, lê esse arquivo se existir (`source-file -q`) e monta os estilos (bordas, popups, mensagens). A barra, no `tmux.conf`, só usa as `@thm_*`.
- Na troca de tema, o hook do template recarrega só o `theme.conf` nos tmux abertos, sem rodar o TPM. Sem o Noctalia: Catppuccin Mocha.

**Neovim:** segue o tema do sistema com o **plugin do mesmo tema** (catppuccin, gruvbox, kanagawa, nord, rose-pine, tokyonight, dracula, ayu, eldritch), na variante clara ou escura. Os templates comunitários do Noctalia para o Neovim pintam o código com só 3 tons; os plugins dos temas, não.
- O `lua/config/theme.lua` pergunta o tema ao Noctalia (`noctalia msg color-scheme-get`) e lê o modo em `~/.local/state/noctalia/nvim.lua`, gerado pelo template próprio `noctalia/templates/nvim.lua` (entrada `[theme.templates.user.nvim]` do `config.toml`).
- Na troca de tema, o hook do template manda `SIGUSR1` aos Neovim abertos, que trocam junto.
- Tema sem plugin (o "Noctalia", paletas da comunidade ou do papel de parede, tema só escuro no modo claro): `noctalia-base16` (`colors/noctalia-base16.lua`), com as cores do terminal do tema. Sem o Noctalia: Catppuccin Mocha.
- Fundo transparente em tudo e em todos os temas, pelo **transparent.nvim** (`lua/plugins/transparent.lua`), para o vidro do Ghostty aparecer (célula com cor de fundo explícita fica opaca): editor, janelas flutuantes, picker, grep, explorer e abas. A aba ativa é marcada pelo nome em negrito e pela barrinha na cor de destaque do tema. A statusline (como a do Omarchy) só tem as pílulas do modo e da hora: o tema `auto` da lualine sem o fundo das seções b, c, x e y. Ficam sólidos a seleção, a linha do cursor e o menu de completar. **`:TransparentToggle`** liga e desliga na hora; ao abrir, começa sempre ligado.

### Tela de bloqueio e tela de login

**Tela de bloqueio** (SUPER+Escape, e sozinha aos 10 min): widgets do Noctalia, no bloco `[lockscreen_widgets]` do `noctalia/config.toml`, iguais no monitor principal (DP-2, com posições e tamanhos ×4/3, por ser QHD) e na TV, e rearranjados em retrato no vertical (DP-3). Inspiração: dois prints de outro setup.

- No meio, a hora empilhada (horas na cor de destaque, minutos claros), o único elemento grande.
- Em cima, à esquerda, a data e o clima com previsão de 3 dias; à direita, suspender, reiniciar e desligar.
- Embaixo, a música tocando num cartão (MPRIS, o padrão dos players no Linux; some sem player), o campo de senha compacto e CPU, GPU e RAM em texto.
- Margem de 60 px das bordas, base comum embaixo (y = 1020), cartão só no que é interativo, cores só do tema. O clima usa a cidade do Noctalia (`[location]`), que fica fora do repositório.
- O Noctalia não deixa escolher o peso da fonte (sai em negrito), nem pôr barra de progresso na música ou uptime no monitor.

**Ao bloquear, o Noctalia salva uma cópia dos widgets no `~/.local/state/noctalia/settings.toml`, que tem prioridade sobre o `config.toml`.** Para uma mudança no `config.toml` valer, apague a seção de lá e aplique:

```sh
f=~/.local/state/noctalia/settings.toml
awk '/^\[lockscreen_widgets\]/{skip=1;next} skip && /^\[/{skip=0} !skip' "$f" > "$f.new" && mv "$f.new" "$f"
chezmoi apply ~/.config/noctalia/config.toml
```

Para ver o resultado sem bloquear: `noctalia msg lockscreen-widgets-edit` mostra os widgets (atrás das janelas: use um workspace vazio) e `noctalia msg lockscreen-widgets-exit` fecha.

**Tela de login** (Noctalia Greeter): a mesma família visual, com o login em destaque. Papel de parede e cores do tema atual pelo Sync do Noctalia, desfoque e véu como os da tela de bloqueio, energia no mesmo canto, teclado do Hyprland, só no DP-2. Config em `system/noctalia-greeter/greeter.toml`, comentada; instalação e manutenção na [seção 10](#10-tela-de-login-noctalia-greeter-opcional). A foto vem do AccountsService (veja lá).

### Workspaces e monitores

- **Dez workspaces por tela.** Cada tela tem um bloco de 10, na ordem de `screens.order` no `variables.lua`: QHD **1–10**, Full HD vertical **11–20**, TV **21–30**. Se a ordem mudar, as janelas mudam de número sozinhas. Na barra, cada tela numera os seus de 1 a 10 (a TV não mostra 21–30).
- **Nenhum app tem número fixo:** a janela abre no workspace em que você está, inclusive o Big Picture e o ES-DE. A exceção são os jogos, que vão para o 10 da tela.
- **SUPER+número** vai para o workspace da tela em foco; a tecla 0 é o 10. **SUPER+ALT+número** vai à próxima tela, em ciclo. A barra mostra sempre o 1–5 de cada tela, mesmo vazios (regras `persistent`; a quantidade é `persistent_workspaces` no `variables.lua`), e do 6 ao 10 só os que têm janela.
- **Workspaces especiais** abrem por cima de tudo, e a mesma tecla os esconde. Se o app não está rodando, a tecla abre; se está em outro workspace, traz. Só o que é de olhar e fechar fica num especial (como no Omarchy); os apps de cada um ficam na tabela `toggles` do `hypr/variables.lua`:

  | Tecla | Especial | App |
  |---|---|---|
  | SUPER+S | `scratch` | o que você mandar (SUPER+ALT+S); com outro especial aberto, a tecla fecha esse |
  | SUPER+M | `music` | Spotify |
  | CTRL+SHIFT+Escape | `sysmon` | btop |
  | SUPER+\` (crase) | `console` | Claude no `~/SecondBrain`, num painel de meia tela logo abaixo da barra (a mesma margem das janelas) (uma janela: faixa 2:1 centralizada; duas: largura toda, com as margens das outras janelas). Para perguntas rápidas e notas de estudo sem sair do que está fazendo; SUPER+SHIFT+\` manda outra janela para ele. `hypr/hyprland/apps/console.lua`, do Omarchy |

  Para tirar uma janela do especial e pô-la no workspace normal: **SUPER+SHIFT+S**.
- **Discord (SUPER+SHIFT+D) e Obsidian (SUPER+SHIFT+O)** são janelas normais: a tecla abre o app ou vai até a janela dele, onde ela estiver (`launch-or-focus`).
- **A TV começa desligada no Hyprland** porque, em espera, ela continua "conectada" pelo HDMI. **SUPER+ALT+O** (`tv-toggle`) a liga e desliga; ela é uma tela como as outras. Ao desligar, os workspaces dela com janelas viram os próximos números livres do monitor, depois dos que ele já usa (o 3 da TV vira o 6), e voltam ao número antigo quando ela religa (Omarchy). Sem número livre (1 a 9 ocupados), ficam como "TV 3" e voltam do mesmo jeito. Um reload da config não a desliga.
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
- **Telas:** o QHD no meio, o Full HD na vertical à esquerda (`transform = 1`; de cabeça para baixo, troque por 3) e a TV centrada em cima do QHD. As posições e as contas ficam no topo de `hyprland/monitors.lua`.

**Numa máquina com outras telas, edite `screens` no `variables.lua` e os modos em `hyprland/monitors.lua`.** Os nomes das conexões aparecem em `hyprctl monitors all`. Os scripts (`tv-toggle`, `hdr`, `steam-bigpicture`) não têm o nome da TV escrito: o `monitors.lua` grava o nome dela em `$XDG_RUNTIME_DIR/hypr-screens.env` a cada carga da config, e eles leem dali. A posição e a escala da TV ligada também ficam no `monitors.lua` (`tv_on`), usado pelo `tv-toggle`.

### Atalhos principais

A lista completa está sempre a um **SUPER+F1** de distância, porque ela é gerada a partir das descrições do `hypr/hyprland/keybinds.lua`. Ela abre no painel do plugin local `mauriciotp/keybinds` (`~/.local/share/noctalia/plugins/keybinds`): três colunas (duas no monitor vertical, mais estreito que o painel) com as categorias na ordem do `keybinds.lua`, as teclas à esquerda em pílulas coloridas pelo tipo (Super, Ctrl, Shift e Alt cada um com uma cor do tema; números, mouse e mídia em tons suaves, como no [kenn/keybind-cheatsheet](https://github.com/noctalia-dev/community-plugins/tree/main/keybind-cheatsheet)), a mesma ação com várias teclas numa linha só e os atalhos numerados juntos ("Go to N", Super 1–0). As colunas são equilibradas na ordem de leitura: uma categoria longa continua na coluna seguinte ("cont."), com pelo menos três linhas de cada lado. As descrições quebram linha em vez de serem cortadas. A busca filtra por categoria, ação e teclas, e Esc fecha. A lista vem do `keybinds --tsv`, relida a cada abertura, então um atalho novo aparece sem reiniciar o Noctalia. No terminal, `keybinds` mostra a mesma lista num fzf.

**Hyprland** (SUPER = tecla Windows)

| Atalho | Ação |
|---|---|
| SUPER+Return | terminal (Ghostty) na pasta pessoal. Para abrir na pasta do terminal em foco: **Ctrl+Shift+N** dentro do Ghostty (no tmux, os splits e o `c` já herdam a pasta do painel). Um script como o do Omarchy no SUPER+Return erraria a pasta aqui: todas as janelas do Ghostty são um único processo |
| SUPER+ALT+Return | terminal já no tmux (sessão `main`) |
| SUPER+Space | launcher do Noctalia |
| SUPER+SHIFT+B / F / N | navegador (sempre janela nova) / arquivos (Luciole) / Neovim |
| SUPER+S / M | especiais: scratchpad / Spotify (veja Workspaces); SUPER+ALT+S manda a janela para o scratchpad, SUPER+SHIFT+S a tira do especial |
| SUPER+SHIFT+D / O | Discord / Obsidian (abre ou vai até a janela) |
| SUPER+SHIFT+I / M / X / T / Y | Instagram / WhatsApp / X / Telegram / YouTube, como webapps do Chrome (abre ou vai até a janela). Outro webapp com atalho: `webapp-install --class <url>` dá a classe para o `apps` do `variables.lua` |
| CTRL+SHIFT+Escape | especial do btop |
| SUPER+\` (crase) | console do Claude (meia tela, logo abaixo da barra) |
| SUPER+SHIFT+G, SUPER+SHIFT+ALT+G | Steam (também sai do gamescope), Heroic |
| SUPER+CTRL+SHIFT+G | Big Picture no workspace atual do monitor; de novo, fecha; aberto em outro lugar, traz para cá |
| SUPER+CTRL+SHIFT+ALT+G | Big Picture no workspace que a TV mostra (liga a TV se preciso) |
| SUPER+CTRL+SHIFT+B, +ALT | Big Picture dentro do gamescope, no monitor ou na TV (com HDR); de novo, sai para o desktop |
| SUPER+F12 (gamescope) | mostrar/esconder o HUD do mangoapp, em qualquer jogo (começa escondido; com ele visível, o Shift direito+F12 também esconde) |
| SUPER+Q ou SUPER+W | fechar janela; SUPER+CTRL+Q fecha todas do workspace, menos a fixada (pop-out); SUPER+CTRL+ALT+Q mata a janela clicada (app travado) |
| SUPER+F / ALT+F / T | tela cheia / maximizar / flutuar |
| SUPER+CTRL+F | tela cheia dentro do tile (o app acha que está em tela cheia) |
| SUPER+P / ALT+P | pop-out que vai e volta (flutua, fixa em todos os workspaces) / pop-out pequeno no canto. A janela fixada tem a borda na cor secundária do tema |
| SUPER+ALT+Space | alterna o foco entre janelas em tiling e flutuantes (de novo nas flutuantes: a próxima) |
| SUPER+Z / X (segurando) | mover / redimensionar a janela com o mouse, sem botão |
| SUPER+hjkl ou setas | focar a janela vizinha; com SHIFT, mover a janela; com ALT, entrar no grupo vizinho; com SHIFT+CTRL, levar a janela para a tela daquele lado; com SHIFT+ALT, levar o workspace (mesmo número) para a tela daquele lado. Convenção do Omarchy, com hjkl e setas fazendo sempre o mesmo; só o SHIFT ficou como no Caelestia e no end4 (mover em vez de trocar) |
| SUPER+−/= | estreitar/alargar a janela; com SHIFT, mais baixa/mais alta (10% por toque, segure para repetir) |
| SUPER+\\ | layout do workspace em foco: dwindle (divide ao meio) ↔ scrolling (colunas lado a lado, de 0,49 da tela como no Omarchy: duas cabem e uma faixa da próxima aparece na borda; com só duas, elas passam para 0,5 e enchem a tela, se nenhuma teve a largura mudada à mão; as que não cabem ficam fora da tela, e o foco desliza até elas). A escolha fica salva por tela e número em `~/.local/state/hypr/workspace-layouts` e volta depois de reiniciar. No scrolling, SUPER+; e SUPER+' estreitam e alargam a coluna em 10%, e SUPER+Y alterna a largura entre 1/3, 1/2, 2/3 e quase a tela inteira (0,98, com a mesma faixa da próxima); no dwindle, são a proporção e a direção da divisão, e não fazem nada com uma janela só (antes davam erro) |
| SUPER+G | grupo (abas numa área): liga/desliga; SUPER+CTRL+h/l (ou ←/→) e SUPER+ALT+Tab / SUPER+SHIFT+ALT+Tab trocam de aba; SUPER+ALT+hjkl põe a janela no grupo vizinho |
| SUPER+1…0 | workspace; com SHIFT, leva a janela junto; com CTRL, manda a janela e fica |
| SUPER+Tab ou Page_Down | próximo workspace do monitor |
| SUPER+O ou CTRL+ALT+Tab, SUPER+ALT+O | focar a outra tela (SUPER+CTRL+SHIFT+O leva a janela; com três telas, a próxima na ordem de `screens.order`, como no SUPER+ALT+número); ligar/desligar a TV |
| SUPER+CTRL+O | levar o workspace ao mesmo número na outra tela (o 3 do monitor vira o 3 da TV); se ele estiver ocupado, as janelas trocam de lugar |
| SUPER+N | central de controle do Noctalia (SUPER+CTRL+A: áudio; SUPER+CTRL+B: bluetooth). Pelo atalho, abre na posição de sempre, com a coluna das abas; pelo clique num widget da barra (relógio, clima, mídia, notificações, bluetooth, volume, rede), mostra só a aba dele, sem a coluna, logo abaixo do widget. Os outros painéis da barra (sessão, lembrete, pomodoro, atualizações, limites do Claude) também descem abaixo do widget, soltos da barra. O launcher e a área de transferência, seletores de digitar, ficam sempre no meio da tela |
| SUPER+CTRL+S | print de uma região (com SHIFT, a tela inteira; com ALT, a janela; SUPER+CTRL+E, com anotações; SUPER+CTRL+C, seletor de cor). Vai para `~/Pictures/Screenshots` e para a área de transferência |
| SUPER+CTRL+X, +SHIFT | copiar o **texto** de uma região (OCR, português e inglês) / um **QR code** (marcado como sensível, fora da notificação). Script `capture-text` |
| SUPER+CTRL+V | **gravar a tela** em foco (de novo, para); +ALT, uma região. **Replay**: SUPER+CTRL+SHIFT+ALT+V liga/desliga a gravação contínua em memória, e SUPER+CTRL+SHIFT+V salva os últimos 30 s (para jogos). Plugin Screen Recorder do Noctalia (`gpu-screen-recorder` na GPU), vídeos em `~/Videos/Recordings`. Enquanto grava (ou com o replay ligado), um ícone aparece no centro da barra, antes do relógio; ao parar, a notificação traz Abrir e Mostrar na pasta; ajustes em Configurações → Plugins |
| SUPER+CTRL+N / SUPER+CTRL+I / SUPER+CTRL+, | liga/desliga o **night light**, o **caffeine** (não deixa a tela apagar nem bloquear) e o **não perturbe**. Ligados, cada um aparece como um ícone no começo do centro da barra (plugin local `mauriciotp/indicators`, como os indicadores do Omarchy); o clique no ícone desliga. O night light pelo horário só aparece enquanto pinta a tela |
| SUPER+CTRL+R | **lembrete**: painel do plugin local `mauriciotp/reminders`, com o fluxo do Omarchy: digite os minutos, Enter, a mensagem, Enter (vazia: "N min are up"). Embaixo, os pendentes, cada um com um X para cancelar, e Clear all. Na hora, notificação que fica na tela e um alarme. Com lembrete pendente, um indicador no centro da barra, antes do relógio, mostra o tempo até o próximo; o clique nele abre o painel logo abaixo. Quem agenda é o script `timer` (unidades do systemd), que avisa o plugin a cada mudança |
| SUPER+CTRL+P | **pomodoro**: painel do plugin `thepunkoff/pomodoro`, da comunidade (foco de 25 min, pausa de 5 e, a cada 4 sessões, pausa longa de 15; iniciar, pular e reiniciar). +SHIFT inicia/pausa sem abrir o painel, +ALT volta à primeira sessão. O widget da barra mostra o tempo que falta; os tempos se mudam em Configurações → Plugins |
| SUPER+V | histórico da área de transferência |
| SUPER+CTRL+W / SUPER+CTRL+ALT+W | trocar entre os papéis de parede do tema atual (carrossel) / o mesmo no seletor do Noctalia (grade) |
| SUPER+CTRL+T | trocar o tema (cores de tudo + papel de parede da pasta do tema) |
| SUPER+CTRL+M / SUPER+CTRL+SHIFT+M | mudo / microfone mudo |
| SUPER+Escape | bloquear a tela (SUPER+ALT+Escape: volta o bloqueio se o Noctalia cair) |
| SUPER+SHIFT+Escape ou CTRL+ALT+Delete | menu de sessão |
| SUPER+ALT+F1 | desliga todos os atalhos (VM, área de trabalho remota); de novo, liga |
| SUPER+F1 ou SUPER+/ | cola de atalhos, agrupada por categoria |

**tmux** (prefixo **Ctrl+Space**: aperte, solte, depois a tecla)

| Atalho | Ação |
|---|---|
| Ctrl+Space `\|` / `-` | dividir à direita / embaixo |
| Ctrl+Space c | nova janela na pasta atual |
| Ctrl+Space f | sessionizer (pastas do zoxide) |
| Ctrl+Space g | lazygit num popup |
| Ctrl+Space x / k / X | fechar pane / janela / sessão |
| Ctrl+Space R | renomear a sessão |
| Ctrl+Space ? | lista de atalhos com busca: os com "Ctrl+Space" na frente precisam do prefixo, os outros funcionam direto |
| Ctrl+Space r | recarregar a config |
| Ctrl+Space Ctrl+s / Ctrl+r | salvar / restaurar as sessões (tmux-resurrect) |
| Ctrl+Space I / U | instalar / atualizar plugins (TPM) |
| Alt+1…9 | ir para a janela 1–9 (**sem prefixo**) |
| Alt+←/→, Alt+↑/↓ | janela anterior/próxima; sessão anterior/próxima |
| Alt+Enter, Alt+Shift+Enter | dividir embaixo / à direita |
| Alt+Escape | fechar pane |
| Ctrl+h/j/k/l | mudar de pane (e de split do Neovim, pelo vim-tmux-navigator) |
| Alt+s, Alt+w | árvore de sessões / janelas |

**Com prefixo e sem prefixo.** No tmux, cada atalho fica numa tabela. O `bind` comum vai para a tabela `prefix`: só vale depois do Ctrl+Space. O `bind -n` vai para a tabela `root`: vale sempre, mas toma a tecla de todos os programas do pane. Por isso, os sem prefixo usam Alt ou Ctrl+Alt, que os programas quase não usam.

**Sessões que voltam depois de um kill.** O tmux-continuum restaura o último retrato salvo toda vez que o tmux abre, e só salva um retrato novo a cada 15 minutos com o tmux aberto. Uma sessão morta volta se o tmux fechar antes do próximo salvamento. Para isso não acontecer, aperte **Ctrl+Space Ctrl+s** depois de matar a sessão.

**zsh**: Ctrl+R busca no histórico, Ctrl+T busca arquivos, Alt+C busca pastas (os três pelo fzf). Tab abre as opções de completação no fzf (fzf-tab); dentro do tmux, elas abrem num popup flutuante perto do cursor, com no mínimo 80×12 e espaço extra para a prévia no `cd`/`z`. `z pasta` pula para uma pasta pelo zoxide; `y` abre o yazi e, ao sair com `q`, o shell fica na pasta onde você estava no yazi.

---

## Instalação numa máquina nova

Pré-requisito: um Arch Linux instalado, com usuário, rede, `sudo` e o driver de vídeo.

### 1. Pacotes

Antes, ligue o repositório **multilib** (a Steam está nele): descomente as duas linhas `[multilib]` e `Include = /etc/pacman.d/mirrorlist` em `/etc/pacman.conf` e rode `sudo pacman -Syu`.

Pacotes dos repositórios oficiais (os scripts usam `jq`, `notify-send` do `libnotify` e `magick` do `imagemagick`; os atalhos dos apps abrem os da quarta linha):

```sh
sudo pacman -S --needed \
  git chezmoi github-cli jq libnotify imagemagick \
  zsh zsh-autosuggestions zsh-syntax-highlighting starship zoxide \
  fzf fd ripgrep bat eza yazi lazygit neovim tmux ghostty btop \
  firefox spotify-launcher discord obsidian obs-studio \
  hyprland uwsm xdg-desktop-portal-hyprland noctalia wl-clipboard hyprpicker \
  ttf-jetbrains-mono-nerd mise 7zip fuse2 \
  tesseract tesseract-data-por tesseract-data-eng zbar gpu-screen-recorder slurp mpv pacman-contrib \
  steam lib32-nvidia-utils libva-nvidia-driver gamescope gamemode mangohud \
  pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber bluez bluez-utils polkit \
  noto-fonts noto-fonts-cjk noto-fonts-emoji xdg-user-dirs xdg-desktop-portal-gtk openssh \
  imv zathura zathura-pdf-mupdf gnome-calculator libreoffice-fresh yt-dlp tldr luciole playerctl xorg-xrandr
```

O `gamemode` só ajusta o processador (governor em performance, `split_lock_mitigate`) para quem está no grupo dele: a regra de polkit do pacote libera os ajustes sem senha só para o grupo `gamemode`. Fora dele, o `gamemoderun` roda o jogo, mas os ajustes falham ("Not authorized" no journal). `sudo usermod -aG gamemode "$USER"` e um novo login.

O `libva-nvidia-driver` é a aceleração de vídeo (VA-API) na NVIDIA, que o `~/.config/uwsm/env` liga (`LIBVA_DRIVER_NAME=nvidia`): sem ele, navegadores e o mpv decodificam vídeo na CPU. As duas linhas antes da última são a base do desktop, que o `pacstrap` não traz: som (PipeWire, com as camadas para apps de ALSA, PulseAudio e JACK), Bluetooth (o widget do Noctalia), `polkit` (pedidos de senha de administrador nos apps), fontes com acentos, japonês/chinês e emoji, as pastas `~/Documents`, `~/Downloads`… (`xdg-user-dirs`) a janela de "Abrir arquivo" dos apps (`xdg-desktop-portal-gtk`; o portal do Hyprland não tem uma) e o `openssh` (o `ssh` e o agente que guarda a senha da chave: o `~/.config/uwsm/env` aponta o `SSH_AUTH_SOCK` para o socket dele). Depois de instalar:

```sh
sudo systemctl enable --now bluetooth.service
systemctl --user enable --now ssh-agent.socket
xdg-user-dirs-update
```

A última linha veio do Omarchy: `imv` para imagens e `zathura` para PDF (os dois viram padrão do `xdg-open`), calculadora, LibreOffice, `yt-dlp` (baixar vídeos: `yt-dlp <url>`) e `tldr` (exemplos curtos de um comando: `tldr tar`). No fim dela, o `luciole`: o gerenciador de arquivos gráfico do próprio Noctalia (repositório extra), o padrão para pastas e o do SUPER+SHIFT+F; o yazi continua o do terminal.

Um ajudante para o AUR, o repositório da comunidade (paru), e os pacotes que só existem lá:

```sh
sudo pacman -S --needed base-devel
git clone https://aur.archlinux.org/paru.git /tmp/paru && (cd /tmp/paru && makepkg -si)
paru -S fzf-tab heroic-games-launcher-bin localsend-bin google-chrome   # localsend: enviar arquivos para o celular na rede local; google-chrome: o navegador padrão e os webapps (Omarchy)
```

Opcionais, para desenvolvimento:

```sh
sudo pacman -S docker docker-compose docker-buildx kubectl k9s kind helm
sudo systemctl enable --now docker.socket   # o Docker sobe no primeiro uso, sem pesar no boot
sudo usermod -aG docker "$USER"             # docker sem sudo (equivale a root); vale no próximo login
```

> **Nota:** ninguém mantém esta lista sozinho. Quando instalar um programa novo que a config usa, acrescente-o aqui.

### 2. Aplicar os dotfiles

```sh
chezmoi init --apply mauriciotp
```

O que esse comando faz:
1. clona `github.com/mauriciotp/dotfiles` em `~/.local/share/chezmoi`, a **fonte**;
2. copia cada arquivo para o lugar certo em `~`, o **destino**;
3. clona o TPM em `~/.config/tmux/plugins/tpm` (pelo `.chezmoiexternal.toml`);
4. roda os scripts `run_onchange_`: o cache de temas do bat, os apps padrão do `xdg-open` (pastas no Luciole, vídeos no mpv) e o tema do ES-DE com os sistemas a mais (`~/ES-DE/themes/linear-es-de`).

Quer ver antes o que ele vai fazer? Rode em dois passos:

```sh
chezmoi init mauriciotp     # só clona
chezmoi diff                # mostra o que mudaria em ~
chezmoi apply -v            # aplica, mostrando cada arquivo
```

### 3. zsh como shell padrão

```sh
chsh -s /usr/bin/zsh
```

Saia e entre de novo. Ao fazer login no **tty1**, o `.zprofile` abre o Hyprland sozinho, pelo uwsm (até instalar a tela de login, na [seção 10](#10-tela-de-login-noctalia-greeter-opcional)).

### 4. Ajustes desta máquina

- **Telas:** confira os nomes em `hyprctl monitors all`, ponha-os em `screens` no `variables.lua` (`chezmoi edit ~/.config/hypr/variables.lua`) e ajuste os modos em `chezmoi edit ~/.config/hypr/hyprland/monitors.lua`.
- **Sem NVIDIA, ou numa VM:** comente as três linhas da NVIDIA com `chezmoi edit ~/.config/uwsm/env` (editado direto em `~`, o próximo `apply` as traria de volta).

### 5. Primeira abertura de cada programa

| Programa | O que fazer |
|---|---|
| tmux | abra o tmux e aperte **Ctrl+Space I** para instalar os plugins (resurrect, continuum, vim-tmux-navigator) |
| Neovim | abra `nvim`: o LazyVim instala os plugins nas versões do `lazy-lock.json` |
| mise | `mise install` instala o Go e o Node |
| GitHub | `gh auth login`; o `.gitconfig` usa o `gh` como credencial |
| Assinatura dos commits | o `.gitconfig` assina commits e tags com `~/.ssh/id_ed25519.pub`; sem a chave, todo commit falha. `ssh-keygen -t ed25519`, `echo "$(git config user.email) $(cat ~/.ssh/id_ed25519.pub)" > ~/.ssh/allowed_signers` e `gh ssh-key add ~/.ssh/id_ed25519.pub --type signing` (o GitHub mostra "Verified") |
| Steam | abra uma vez, depois rode `update-ge-proton` e reinicie a Steam. Em cada jogo, nas opções de inicialização: `gamemoderun %command%` |
| Heroic | Configurações → padrão dos jogos: ligue **GameMode**; o MangoHud, só no jogo que for medir |
| Noctalia | já sobe com a sessão. Os temas que ele gera substituem o Mocha padrão |

### 6. Emulador Lichii (opcional)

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

### 7. ES-DE: os emuladores num só lugar (opcional)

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

### 8. Recomps (opcional)

Um recomp é um jogo de console recompilado para rodar nativo no PC. O builder de cada projeto monta o jogo **a partir da sua cópia** (por exemplo, um `.nup` em `/mnt/games/emulation/roms/switch2/`). Nem o builder nem o jogo ficam no repositório.

```
/mnt/games/
  emulation/          emuladores e jogos por sistema (veja a seção 6)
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

### 9. Bruno (opcional)

Cliente de APIs (bruno.com), em AppImage fora do repositório. O atalho de menu só aparece com o arquivo no lugar. O AppImage precisa do `fuse2` (lista de pacotes acima):

```sh
mkdir -p ~/Applications
mv ~/Downloads/bruno_*_x86_64_linux.AppImage ~/Applications/bruno.AppImage
chmod +x ~/Applications/bruno.AppImage

# ícones: extraídos do próprio AppImage (SquashFS), sem executá-lo
for s in 16 24 32 48 64 128 256 512; do
  7z e ~/Applications/bruno.AppImage "usr/share/icons/hicolor/${s}x${s}/apps/bruno.png" \
    -o"$HOME/.local/share/icons/hicolor/${s}x${s}/apps"
done
```

Para atualizar, baixe a versão nova por cima do `bruno.AppImage`. O atalho abre o Bruno no Wayland, o padrão desde a versão 4.4.0 (Electron 43, testado em 2026-12-18). Até a 4.3.0 ele precisava de `--ozone-platform=x11`, porque no Wayland a janela não abria com a placa NVIDIA; se isso voltar, ponha a flag de volta no `Exec` do `bruno.desktop.tmpl`.

### 10. Tela de login: Noctalia Greeter (opcional)

Tela de login do greetd com a cara do Noctalia: papel de parede e paleta do tema atual (Sync), o mesmo teclado do Hyprland e direto no usuário e na sessão do uwsm. Sem ela, o login é o de texto no tty1, e o `.zprofile` abre o Hyprland (continua valendo como reserva). A config é `system/noctalia-greeter/greeter.toml`, comentada; plano e decisões no vault (`planos/2026-11-26-noctalia-greeter.md`).

Tudo num terminal do Hyprland; nada muda no login até o reboot do fim. Se algo der errado no boot, veja "Se o login quebrar" abaixo.

```sh
sudo pacman -S --needed noctalia-greeter        # traz o greetd e cria o usuário greeter

# greetd: troca só a linha command do [default_session] (o padrão é o agreety)
sudo sed -i 's|^command = .*|command = "env LANG=en_US.UTF-8 LC_TIME=en_US.UTF-8 /usr/bin/noctalia-greeter-session"|' /etc/greetd/config.toml
cat /etc/greetd/config.toml                      # confira: vt = 1, a linha nova e user = "greeter"

# estado do greeter e a config do repositório
sudo noctalia-greeter-apply-appearance --setup-system
sudo install -m 0640 -o greeter -g greeter \
  ~/.local/share/chezmoi/system/noctalia-greeter/greeter.toml /var/lib/noctalia-greeter/greeter.toml

# a sessão que o greeter abre (o default do greeter.toml): a do uwsm, com a saída no journal
sudo install -Dm 0644 ~/.local/share/chezmoi/system/wayland-sessions/hyprland-uwsm-quiet.desktop \
  /usr/local/share/wayland-sessions/hyprland-uwsm-quiet.desktop

# Sync sem senha (só a ação restrita de aparência, via Polkit)
sudo noctalia-greeter passwordless-sync enable "$USER"

# o greetd usa o vt1, o mesmo do login de texto: ele precisa desligar o getty@tty1
systemctl cat greetd | grep -i conflicts         # deve mostrar getty@tty1; sem saída: sudo systemctl disable getty@tty1
sudo systemctl enable greetd                     # liga no próximo boot (sem --now: não derruba a sessão atual)
reboot
```

O Auto-Sync já vem ligado no `noctalia/config.toml` (`[shell.greeter_sync]`): a cada troca de tema, o Noctalia copia papel de parede e cores para o greeter. Como ele só copia quando o tema muda, faça a primeira cópia à mão, depois de entrar pelo greeter: `noctalia msg greeter-sync` (ou **Settings → Lock Screen → Sync Now**). Sem ela, o greeter fica com o visual padrão, sem o seu papel de parede. Antes dela, é preciso ter escolhido um papel de parede (`theme-set <tema>` ou `noctalia msg wallpaper-set <imagem>`): é o que cria a entrada do monitor no `sync.toml`, e sem a entrada o `[appearance.wallpapers.DP-2]` do `greeter.toml` deixa o greeter sem imagem (2026-12-17). Ao trocar de monitor principal, repita os dois comandos.

**Foto:** o greeter lê a foto do AccountsService (`sudo pacman -S accountsservice && sudo systemctl enable --now accounts-daemon`), que guarda uma cópia em `/var/lib/AccountsService/icons/<usuário>`. Escolher o avatar no Noctalia (clique nele no Control Center) atualiza essa cópia; um avatar escolhido antes de instalar o AccountsService não foi registrado e precisa ser escolhido de novo, ou registrado à mão:

```sh
busctl call org.freedesktop.Accounts /org/freedesktop/Accounts/User$(id -u) \
  org.freedesktop.Accounts.User SetIconFile s /caminho/da/foto.jpg
```

**Prévia sem sair da sessão:** o compositor do greeter roda numa janela do Hyprland. Ele lê uma pasta de estado de teste, com um `greeter.toml` sem o bloco `[output]` e, para as cores e o papel de parede, o que o último sync deixou em `/run/user/$(id -u)/noctalia-greeter-sync/` (a pasta só existe depois de um sync). Num workspace vazio:

```sh
noctalia msg greeter-sync     # cria ou atualiza a pasta do sync
mkdir -p /tmp/greeter-teste
awk '/^\[output\]/{skip=1;next} skip && /^\[/{skip=0} !skip' \
  ~/.local/share/chezmoi/system/noctalia-greeter/greeter.toml > /tmp/greeter-teste/greeter.toml
cp -r "/run/user/$(id -u)/noctalia-greeter-sync/." /tmp/greeter-teste/
NOCTALIA_GREETER_STATE_DIR=/tmp/greeter-teste GREETER_BIN=/usr/bin/noctalia-greeter \
  timeout 15 noctalia-greeter-compositor --
```

O aviso "Login service is unavailable" é só da prévia (sem o greetd). A janela se chama `WL-1`: renomeie para ela as entradas `[appearance.wallpapers.DP-2]`.

**Sessão silenciosa:** o greetd abre a sessão no console do tty1. Com a sessão do pacote (`Hyprland (uwsm-managed)`), a saída do `uwsm start` ("Selected compositor ID: ...") aparece na tela entre o login e o Hyprland. A do repositório, `Hyprland (uwsm, quiet)`, é o mesmo comando com `systemd-cat` na frente, como o `login-session` do Omarchy: a saída vai para o journal (`journalctl --user -b -t hyprland-session`). O greeter lê as sessões de `/usr/local/share/wayland-sessions/` e de `/usr/share/wayland-sessions/`, então a do pacote continua no menu como reserva.

**Mudar a config:** edite o `greeter.toml` do repositório, rode o `install` acima de novo e `sudo systemctl restart greetd` (fora da sessão: ele derruba o login atual). **Se o login quebrar:** Ctrl+Alt+F2, entre e rode `sudo systemctl disable --now greetd` (e `sudo systemctl enable getty@tty1`, se o tiver desligado); no próximo boot volta o login de texto no tty1. Logs: `journalctl -b -u greetd`.

---

## Manutenção

### Como o chezmoi pensa

Existem **duas cópias** de cada arquivo:

```
  FONTE (o repositório)                         DESTINO (o que os programas leem)
  ~/.local/share/chezmoi/dot_config/tmux/tmux.conf   ──apply──▶   ~/.config/tmux/tmux.conf
                                                ◀──re-add──
```

- A **fonte** é a verdade: é ela que vai para o git e para o GitHub.
- O **destino** é só uma cópia. Se você editar `~/.config/tmux/tmux.conf` direto e não fizer nada, a próxima `chezmoi apply` **desfaz** a sua edição.
- Por isso, toda mudança termina na fonte. Há dois caminhos:
  - **(A) editar na fonte e aplicar:** `chezmoi edit` → `chezmoi apply`. É o caminho recomendado;
  - **(B) editar no destino e trazer de volta:** edita em `~` → `chezmoi re-add`.

O git é só o histórico da fonte. O chezmoi não faz commit sozinho.

### O ciclo básico

Toda mudança segue os mesmos passos:

```sh
# 1. editar (abre a FONTE no $EDITOR; ao salvar e fechar, aplica: --apply)
chezmoi edit --apply ~/.config/tmux/tmux.conf

# 2. testar o programa (recarregar o tmux: Ctrl+Space r)

# 3. ver o que mudou no repositório
chezmoi git -- status
chezmoi git -- diff

# 4. commit (mensagem em português, "Área: o que mudou"; um commit por mudança)
chezmoi git -- add -A
chezmoi git -- commit -m "tmux: descreva a mudança"

# 5. enviar para o GitHub (depois da busca de segredos, veja abaixo)
chezmoi git -- push
```

`chezmoi git -- <comando>` é o próprio `git` rodando dentro da fonte. O mesmo vale para `chezmoi cd` seguido de `git` normal.

### Comandos do dia a dia

**Ver o estado**

| Comando | O que faz |
|---|---|
| `chezmoi status` | lista os arquivos em que fonte e destino diferem. Vazio quer dizer tudo em ordem. A 1ª letra é o que mudou desde o último apply; a 2ª, o que o `apply` faria (`M` modificar, `A` adicionar, `D` apagar, `R` rodar script) |
| `chezmoi diff` | mostra **exatamente** o que o `apply` mudaria em `~`. Rode sempre antes de um `apply` em que você não confia |
| `chezmoi managed` | lista todos os arquivos que o chezmoi controla |
| `chezmoi unmanaged` | lista o que está em `~` e o chezmoi **não** controla (útil para achar config que esqueceu de adicionar) |
| `chezmoi source-path ~/.config/tmux/tmux.conf` | mostra onde está a fonte de um arquivo |
| `chezmoi cat ~/.config/starship.toml` | mostra o conteúdo que o chezmoi geraria para o arquivo (útil para os templates) |
| `chezmoi doctor` | confere se a instalação do chezmoi está saudável |

**Mudar arquivos**

| Comando | O que faz |
|---|---|
| `chezmoi edit ARQUIVO` | abre a **fonte** do arquivo no editor; não aplica |
| `chezmoi edit --apply ARQUIVO` | igual, e aplica ao fechar o editor |
| `chezmoi apply` | copia tudo da fonte para `~` e roda os scripts |
| `chezmoi apply -v` | igual, listando cada arquivo |
| `chezmoi apply --dry-run -v` | mostra o que faria, sem fazer |
| `chezmoi apply ARQUIVO` | aplica só aquele arquivo |
| `chezmoi re-add` | traz para a fonte as edições feitas direto em `~` (em todos os arquivos já controlados) |
| `chezmoi re-add ARQUIVO` | igual, só para um arquivo |
| `chezmoi merge ARQUIVO` | quando fonte e destino mudaram os dois: abre um merge de 3 vias |

**Adicionar e remover**

| Comando | O que faz |
|---|---|
| `chezmoi add ~/.config/x/config` | começa a controlar um arquivo: copia de `~` para a fonte |
| `chezmoi add --create ARQUIVO` | adiciona como `create_`: só é criado se não existir |
| `chezmoi add --template ARQUIVO` | adiciona como template (`.tmpl`) |
| `chezmoi forget ARQUIVO` | para de controlar. **O arquivo continua em `~`**; sai só da fonte |
| `chezmoi destroy ARQUIVO` | para de controlar **e apaga** de `~` (cuidado) |

**Repositório e outras máquinas**

| Comando | O que faz |
|---|---|
| `chezmoi cd` | abre um shell dentro da fonte (`exit` para voltar) |
| `chezmoi git -- ...` | roda `git` na fonte sem sair de onde você está |
| `chezmoi update` | `git pull` na fonte e `apply`. É como trazer mudanças feitas em outra máquina |
| `chezmoi apply -R` | aplica e força a atualização dos externos (o TPM) |

### Prefixos dos nomes de arquivo

O nome do arquivo na fonte é a "configuração" do chezmoi:

| Prefixo/sufixo | Significado | Exemplo aqui |
|---|---|---|
| `dot_` | vira `.` | `dot_config/` → `~/.config/` |
| `private_` | permissão só para o seu usuário (700/600) | `private_dot_local/` |
| `executable_` | arquivo executável | `executable_tv-toggle` |
| `create_` | cria só se não existir; depois não mexe | os temas do Noctalia |
| `modify_` | um template recebe o arquivo atual e devolve o novo | `modify_starship.toml` |
| `run_onchange_after_` | script que roda depois do apply, quando o conteúdo dele muda | `run_onchange_after_bat-cache.sh.tmpl` |
| `.tmpl` | template: aceita variáveis como `{{ .chezmoi.homeDir }}` | o atalho do Lichii |
| `.chezmoi*` na raiz | arquivos especiais do chezmoi (não vão para `~`) | `.chezmoiexternal.toml`, `.chezmoiignore` |

**Não renomeie** um arquivo da fonte sem saber o que o prefixo faz. Para mudar só o prefixo, há `chezmoi chattr`, por exemplo `chezmoi chattr +executable ~/.local/bin/x`.

### Receitas

#### Mudar uma config qualquer
```sh
chezmoi edit --apply ~/.config/ghostty/config.ghostty
# testa → commit
```

#### Editei direto em ~ (sem chezmoi edit)
```sh
chezmoi diff                 # o diff aparece "ao contrário": o apply DESFARIA sua edição
chezmoi re-add ~/.config/ghostty/config.ghostty
chezmoi diff                 # agora vazio
```

#### Editar um arquivo `modify_`
Vale para `~/.config/starship.toml`, `~/.config/lazygit/config.yml` e `~/.config/btop/btop.conf`. O do btop é diferente: mantém o arquivo inteiro como está (o Noctalia e o próprio btop o regravam) e só força `vim_keys = true`; outra opção do btop se muda pelo próprio btop, e uma que deva ficar fixa entra no modify.

```sh
chezmoi edit --apply ~/.config/starship.toml
```
- Na fonte, o arquivo começa com 3 ou 4 linhas de template (`{{- ... -}}`), seguidas da config normal. Mexa só na config normal.
- O bloco de cores (a paleta do Starship, o `gui.theme` do lazygit) **não** está na fonte: o chezmoi o mantém do arquivo atual. Para mudar as cores padrão, edite `.chezmoitemplates/starship-palette.toml` ou `dot_config/lazygit/themes/create_noctalia.yml`.
- No Starship:
  - **Ícones como `\uXXXX`** (`symbol = " "`): são caracteres de uso privado do Nerd Font, que editores e ferramentas apagam sem avisar. Ache o código em nerdfonts.com/cheat-sheet; para ver o ícone, `printf '\n'`. Acima de `FFFF`, use `\U` com 8 dígitos (`\U000f1617`).
  - **Cores só com nomes da paleta** (`sky`, `pink`, `peach`, `red`…): o Noctalia liga cada nome a uma cor do tema, e o prompt muda junto. Um número fixo (`208`) não muda.
  - **O que não está no arquivo vem do padrão** (as palavras `on`, `via`, `is`, `took` estão no `format` padrão de cada módulo): `starship print-config git_branch` mostra o que vale de fato, `starship print-config --default git_branch` só o padrão.
- **Não use `chezmoi re-add`** nesses três. Na fonte, eles não são uma cópia do arquivo, e sim uma receita que monta o arquivo a cada `apply`. Copiar o arquivo por cima destruiria a receita, então o `re-add` os **pula sem avisar**. Uma edição feita direto em `~` some no próximo `apply`.

#### Começar a controlar um programa novo
```sh
chezmoi add ~/.config/programa/config.toml
chezmoi git -- add -A && chezmoi git -- commit -m "programa: add config"
```
Antes de adicionar, confira que o arquivo **não tem senha, token nem caminho pessoal**: o repositório é público. Se o caminho tiver o seu home, use um template com `{{ .chezmoi.homeDir }}`.

#### Adicionar um script em ~/.local/bin
```sh
chezmoi add ~/.local/bin/meu-script      # se ele já for executável, entra como executable_
```

#### Adicionar um atalho no Hyprland
1. `chezmoi edit --apply ~/.config/hypr/hyprland/keybinds.lua`, no bloco certo.
2. Copie uma linha `bind(...)` existente. A descrição em inglês é o que aparece no SUPER+F1.
3. Valide **antes** de recarregar:
   ```sh
   Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
   ```
4. O Hyprland recarrega sozinho ao gravar a config; à força, `hyprctl reload`. A TV ligada continua ligada (o `monitors.lua` mantém o modo de agora).
5. Confira se não sobrou erro: `hyprctl configerrors`.

#### Checar o código Lua do Hyprland
Além do `--verify-config`, que roda a config, dá para checar o formato e os tipos sem rodar nada (o StyLua e o LuaLS vêm do Mason do Neovim):
```sh
cd ~/.config/hypr
~/.local/share/nvim/mason/bin/stylua --check .
~/.local/share/nvim/mason/bin/lua-language-server --check="$PWD" --configpath=.luarc.json --checklevel=Information
```
O LuaLS usa os stubs da API `hl` (`/usr/share/hypr/stubs`) e deve terminar em "no problems found".

#### Fazer um app flutuar, ou abrir num especial
Descubra a classe da janela com `hyprctl clients` (campo `class:`). As regras diferenciam maiúsculas de minúsculas.
- **Flutuar:** acrescente a classe numa das listas de tag do `hypr/hyprland/rules.lua` (`float`, `float_60_70`...). O que cada tag faz está em `hypr/hyprland/tags.lua`.
- **App com janelas extras sem janela-pai** (configurações, chat), como a Steam e o Obsidian: no `hypr/hyprland/apps/<app>.lua`, `F.tagged_rule("float", ...)` (ou uma tag de tamanho, como a `float_60_70` do Obsidian) para todas as janelas e `F.tagged_rule("tile", ...)` para a principal, pelo título inicial (se outra janela do app abre com o mesmo título, a regra não basta: veja a Steam).
- **Num especial** (só app de olhar e fechar, como música e btop): acrescente o app na tabela `toggles` do `hypr/variables.lua`. App de trabalhar junto com outras janelas fica num workspace normal, com uma tecla de `launch-or-focus`: acrescente o app na tabela `apps` do `hypr/variables.lua` (classes e comando) e uma linha `bind(..., open_app("<nome>"))` no `keybinds.lua`. As regras do app usam a mesma classe com `F.app_class("<nome>")`.
- **Regra só daquele app** (workspace fixo, foco, tamanho): crie `hypr/hyprland/apps/<app>.lua` com `F.window(...)` e ponha o nome na lista do `hypr/hyprland.lua`.

#### Trocar o app padrão de um tipo de arquivo
O `xdg-open` (usado pelos apps em "abrir pasta", "abrir com o padrão" etc.) lê o `~/.config/mimeapps.list`. Esse arquivo fica fora do chezmoi, porque outros apps também o editam; as escolhas ficam no script `run_onchange_after_mime-defaults.sh`, uma linha `xdg-mime default <app>.desktop <tipo>` por tipo, ou `default_for <app>.desktop <regex>` para todos os tipos que o app declara:

```sh
xdg-mime query filetype ARQUIVO            # o tipo (ex.: image/png)
xdg-mime query default image/png           # quem abre hoje
"$EDITOR" "$(chezmoi source-path)/run_onchange_after_mime-defaults.sh"   # script não tem destino: o chezmoi edit não o aceita
chezmoi apply                              # o script roda de novo porque mudou
```

Hoje ele define as pastas e os vídeos. Pastas (`inode/directory`): o Luciole ou, sem ele instalado, o `yazi-ghostty.desktop`, que abre o yazi dentro do Ghostty. Vídeos: o `mpv.desktop` em todos os tipos `video/*` que ele declara (gravações e replays do Screen Recorder incluídos), se o mpv estiver instalado; para trocar de player, mude o script, e não o `xdg-mime` à mão, que o próximo `apply` do script desfaz. Apps de terminal (`Terminal=true`, como o `yazi.desktop` do pacote) não funcionam direto no `xdg-open`: ele os roda sem terminal. O launcher do Noctalia não tem esse problema, porque põe esses apps no `$TERMINAL` sozinho.

#### Parar de controlar um arquivo
```sh
chezmoi forget ~/.config/programa/config.toml   # fica no disco, sai do repo
```

#### Trazer mudanças feitas em outra máquina
```sh
chezmoi update -v
```

#### Ver as métricas de um jogo e limitar o FPS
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

#### Desfazer uma mudança
O chezmoi não tem "desfazer"; o git tem:
```sh
chezmoi git -- log --oneline -10                  # acha o commit
chezmoi git -- revert <hash>                      # desfaz aquele commit
chezmoi apply -v                                  # leva o resultado para ~
```
Para descartar uma edição ainda sem commit:
```sh
chezmoi git -- restore dot_config/tmux/tmux.conf && chezmoi apply
```

### Antes de cada push

O repositório é **público**. Antes de `push`, revise o que vai sair:

```sh
chezmoi cd
git log --oneline origin/main..HEAD                 # commits que vão subir
git log origin/main..HEAD --format='%ae %ce' | sort -u   # deve ser só o e-mail noreply
git diff origin/main..HEAD | grep -nEi \
  'ghp_|github_pat_|gho_|sk-[a-z0-9]{20}|AKIA[0-9A-Z]{16}|xox[baprs]-|BEGIN [A-Z ]*PRIVATE KEY|password *[:=]|secret *[:=]|token *[:=]|api[_-]?key'
git grep -n "/home/$USER"                          # caminhos fixos do seu home
exit
```

Se os dois `grep` não mostrarem nada, `chezmoi git -- push`.

Nunca entram no repositório: `~/.config/gh/` (token do GitHub), `~/.kube/` (credenciais de cluster), chaves SSH e arquivos `.env`.

### Atualizar programas e plugins

| O quê | Como | Depois |
|---|---|---|
| Sistema | `paru` (atualiza pacman + AUR), ou o widget de atualizações da barra (plugin `yuuto/arch-updater`: aparece com o número de pacotes quando há o que atualizar, confere a cada 3 h; o clique abre o painel, e **Update** roda o `paru` num terminal) | se o Hyprland atualizou, confira `hyprctl configerrors` |
| Plugins do Neovim | `:Lazy update` no nvim | `chezmoi re-add ~/.config/nvim/lazy-lock.json` e commit (fixa as versões novas) |
| Plugins do tmux | **Ctrl+Space U** | nada: os plugins não ficam no repositório |
| TPM | sozinho a cada 4 semanas no `chezmoi apply`, ou `chezmoi apply -R` | — |
| GE-Proton | `update-ge-proton` | reinicie a Steam e escolha a versão nova no jogo |
| Vodka | baixar e trocar a pasta à mão ([veja](#8-recomps-opcional)) | abrir o launcher; apagar a pasta `vodka-vX.Y.Z` antiga quando a nova estiver boa |
| Go / Node | `mise upgrade` | — |
| Tema | **SUPER+CTRL+T** (ou `theme-set <Tema>`) | nada: os arquivos de tema não geram diff |

### Quando algo dá errado

| Sintoma | O que fazer |
|---|---|
| O Hyprland não abre depois do login | vá para o tty2 (**Ctrl+Alt+F2**), entre e rode `journalctl --user -b -u 'wayland-wm*'` |
| Barra e painéis do Noctalia travados ou sumidos | num terminal (SUPER+Enter, que é do Hyprland), `pkill -x noctalia` (travado, `pkill -9 -x noctalia`) e `uwsm app -t service -- noctalia`, que o abre como serviço e ele não fecha junto com o terminal |
| Erro de config do Hyprland (aviso vermelho no topo) | `hyprctl configerrors`; corrija com `chezmoi edit` e valide com `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua` |
| `chezmoi status` mostra algo inesperado | `chezmoi diff ARQUIVO` para ver o quê. Se a versão boa é a de `~`, `chezmoi re-add`; se é a do repositório, `chezmoi apply ARQUIVO` |
| O Instagram (Chrome) avisa duas vezes da mesma DM | ele manda a notificação da mensagem e uma genérica ("Você tem notificações não vistas."). O filtro `[notification.filter.instagram_generic]` do `noctalia/config.toml` esconde a genérica, que fica só no histórico. Se voltar a duplicar, o texto mudou (ou o idioma do Instagram): acerte o `match_content` |
| "Abrir pasta" de um app não faz nada | `xdg-mime query default inode/directory` tem que responder `dev.noctalia.luciole.desktop`. Se não, rode `chezmoi apply` (o script `run_onchange_after_mime-defaults.sh` define o padrão); para ver o que o `xdg-open` escolhe: `XDG_UTILS_DEBUG_LEVEL=2 xdg-open ~` |
| "Abrir pasta" de um **jogo ou emulador** não abre janela (Ghostty a 100% de CPU; só com o yazi como padrão de pastas) | com o MangoHud (`mangohud %command%`), ele vai no `LD_PRELOAD`, e o que o jogo abre herda; o Ghostty trava com ele. O `yazi-ghostty.desktop` limpa isso (`env -u LD_PRELOAD -u MANGOHUD`); se travou antes da correção, feche os processos `ghostty` presos (`pkill -f "ghostty -e yazi"`) |
| Uma edição sumiu depois de um `apply` | foi feita em `~` sem `re-add`. Recupere pelo histórico do editor; daí em diante use `chezmoi edit` |
| O tmux abre sem cores e sem plugins | o TPM não instalou os plugins: **Ctrl+Space I**. Se nem o TPM existir: `chezmoi apply -R` |
| O bat ignora o tema | `bat cache --build` |
| Um app não vai para o workspace certo | `hyprctl clients`, compare a `class:` com a regra em `hypr/hyprland/rules.lua` ou `hypr/hyprland/apps/` |
| Um jogo (Proton/Wine) leva o cursor e o foco para outra tela ao abrir | a janela nova ainda está no (0,0) do layout, e o jogo pede o ponteiro no canto dela; o Hyprland o leva ao ponto válido mais próximo. Por isso o QHD fica na origem (`0x0`, no `monitors.lua`) e as outras telas em volta, com coordenadas negativas: não mude isso. À parte, o X11 põe no (0,0) dele a primeira tela na **ordem dos conectores** (HDMI-A-1, DP-1, DP-2, DP-3), e o QHD precisa estar num conector antes do vertical (hoje DP-2 e DP-3) para os jogos que abrem pela "tela 0". Trocou cabo: corrija `screens` no `variables.lua` e os widgets da tela de bloqueio (`noctalia/config.toml`, e apague a seção `[lockscreen_widgets]` do `~/.local/state/noctalia/settings.toml`) |
| A TV ficou com os workspaces depois de acordar o PC | `hyprctl reload`, que leva tudo de volta ao monitor |
| A TV liga em 4K@60 com um aviso, ou fica sem sinal | o PC ligou com a TV desligada, e o driver da NVIDIA só ofereceu até 4K@60. Com a TV ligada, tire e recoloque o cabo HDMI e aperte SUPER+ALT+O de novo. Reler a porta pelo kernel (`echo detect \| sudo tee /sys/class/drm/card1-HDMI-A-1/status`) não resolve (testado em 2026-11-10). Para conferir: `hyprctl monitors all -j \| jq -r '.[] \| select(.name=="HDMI-A-1") \| .availableModes[]' \| grep 3840x2160` deve listar o 143.98 ou 143.99 |
| Uma sessão do tmux que você matou voltou | o retrato salvo era anterior ao kill: mate de novo e aperte **Ctrl+Space Ctrl+s** |
| O `chezmoi diff` está vazio, mas há mudanças | o `diff` só compara o repositório com os arquivos em `~`. Commits sem push aparecem em `chezmoi git -- status` (`ahead N`) |

---

## O que fica fora do repositório

| O quê | Por quê |
|---|---|
| `~/.config/gh/`, `~/.kube/`, `~/.ssh/` | credenciais |
| `~/.local/state/noctalia/` | estado do Noctalia: o que a interface grava (tem prioridade sobre o `config.toml`), o catálogo de templates. Inclui dados pessoais que não vão para um repositório público: a cidade do clima (`[location]`) e o caminho do avatar (`[shell] avatar_path`). E a cópia dos widgets da tela de bloqueio que o Noctalia salva ao bloquear ([veja](#tela-de-bloqueio-e-tela-de-login)) |
| `/var/lib/noctalia-greeter/` | estado da tela de login: o `greeter.toml` instalado do repositório (`system/`) e o que o Sync copia (`sync.toml`, papéis de parede) |
| `/var/lib/AccountsService/icons/` | a foto do usuário que a tela de login mostra (cópia do avatar) |
| temas do GTK, OBS, Heroic e Obsidian | gerados pelo Noctalia e nunca estiveram no repositório |
| plugins do tmux e do Neovim | baixados pelo TPM e pelo lazy.nvim |
| `/etc`, boot, lista de pacotes | fora do `~`; a lista de pacotes está documentada na [Instalação](#1-pacotes) |
| `~/.config/vodka/` | as escolhas do launcher do Vodka, com o caminho da sua extração do jogo ([veja](#8-recomps-opcional)) |
| AppImages e jogos | grandes e binários; veja a [instalação do Lichii](#6-emulador-lichii-opcional), a dos [recomps](#8-recomps-opcional) e a do [Bruno](#9-bruno-opcional). Os jogos dos recomps são gerados da sua cópia e nunca podem ir para um repositório público |
