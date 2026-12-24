# Mapa do repositório

O que cada arquivo e pasta do repositório configura e para onde vai.

[← Índice](../README.md)

No chezmoi, o nome de cada arquivo no repositório diz onde ele vai parar: `dot_config/` vira `~/.config/`, e `private_dot_local/` vira `~/.local/` com permissão só para o seu usuário. Veja [Prefixos dos nomes de arquivo](chezmoi.md#prefixos-dos-nomes-de-arquivo).

```
.
├── .chezmoidata.toml            dados que mais de um template usa (caminho do Lichii)
├── .chezmoiexternal.toml        clona o TPM (plugins do tmux)
├── .chezmoiignore               arquivos do repo que NÃO vão para ~ (README, manual/, docs/)
├── .chezmoiremove               arquivos que saíram do repo e devem sumir de ~
├── .chezmoitemplates/
│   └── starship-palette.toml    paleta Catppuccin Mocha padrão do Starship
├── README.md                    índice da documentação; não vai para ~
├── manual/                      uso no dia a dia (ambiente, instalação, atalhos, jogos...); não vai para ~
├── docs/                        como funciona e como manter (este mapa, chezmoi, receitas); não vai para ~
├── run_onchange_after_bat-cache.sh.tmpl   monta o cache de temas do bat
├── run_onchange_after_mime-defaults.sh     apps padrão do xdg-open (pastas: Luciole; vídeos: mpv; imagens: imv; PDF: zathura)
├── run_onchange_after_es-de-theme.sh.tmpl  monta o tema Linear do ES-DE com os extras (Switch 2)
├── system/noctalia-greeter/greeter.toml   tela de login (greetd); não vai para ~, instala com sudo (manual/06-bloqueio-e-login.md)
├── system/wayland-sessions/hyprland-uwsm-quiet.desktop   sessão do greeter com a saída do uwsm no journal; idem
├── tests/hypr-jogos.sh          testes dos jogos e launchers num Hyprland aninhado; não vai para ~
├── tests/webapps.sh             testes dos scripts de webapps (webapp-install, -bind, -icons, -remove) num HOME temporário; idem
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
│   ├── alsa-card-profile/       perfil do áudio HDMI da NVIDIA com as três telas ao mesmo tempo
│   ├── wireplumber/             nomes e prioridades das saídas de áudio (TV, Monitor, Vertical Monitor, Analog) e o perfil acima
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
│   ├── modify_starship.toml     prompt (template de modificação, veja manual/05-temas.md)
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
        ├── applications/        atalhos de menu do Lichii, dos recomps, do Bruno e do yazi no Ghostty; e os escondidos do launcher (Hidden=true: Java, utilitários Qt do v4l-utils, uuctl, CMake e LibreOffice Base, Math e Start Center; o Draw fica, por editar PDF), como no launcher.hides do Omarchy
        ├── chrome-extensions/   extensões do Omarchy para o Chrome: WhatsApp Slim (o WhatsApp Web no tema do sistema e,
        │                        em janela estreita, a lista de conversas só com as fotos) e Download Video (Alt+Shift+D, yt-dlp)
        └── noctalia/plugins/    (stylua.toml: formato dos plugins em Luau, fica só na fonte)
            ├── themes/          plugin próprio: seletor de temas (painel e /theme no launcher) e carrossel de papéis de parede
            ├── keybinds/        plugin próprio: cola dos atalhos do Hyprland num painel (SUPER+F1)
            ├── indicators/      plugin próprio: não perturbe, night light e caffeine na barra, só enquanto ligados (como no Omarchy)
            ├── reminders/       plugin próprio: lembretes (painel no SUPER+CTRL+R e indicador na barra), pelo script timer
            └── webapps/         plugin próprio: cria webapps, com a escolha do ícone e do atalho (SUPER+CTRL+U), pelos scripts webapp-*
```

**zsh por assunto** (`dot_config/zsh/conf.d/`): `options`, `history`, `completion`, `vi-mode`, `tools` (starship, zoxide, fzf, mise, bat como `man`), `aliases` e `plugins` (autosuggestions e syntax-highlighting, sempre por último). O `.zshrc` carrega todos em ordem.

O login é pelo Noctalia Greeter ([instalação](../manual/06-bloqueio-e-login.md#instalar-a-tela-de-login-noctalia-greeter)). Sem ele, o `.zprofile` abre o Hyprland sozinho ao fazer login no **tty1** (continua valendo como reserva).
