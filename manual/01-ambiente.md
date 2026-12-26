# O ambiente

Os programas de cada camada da sessão e o hardware desta máquina.

[← Índice](../README.md)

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
| Editor | **Neovim** + LazyVim | tema do sistema: o plugin do mesmo tema do Noctalia, fundo transparente (veja [Temas](05-temas.md)) |
| Ferramentas de terminal | fzf, fd, bat, eza, zoxide, yazi, lazygit, ripgrep | busca, preview, `ls`, `cd` inteligente, arquivos, git |
| Arquivos (gráfico) | **Luciole** | gerenciador de arquivos do Noctalia, o padrão: SUPER+SHIFT+F e "abrir pasta" dos apps; no terminal, `luciole <pasta>`, ou o yazi |
| Linguagens | **mise** | Go (latest) e Node (LTS) |
| Jogos | Steam, Heroic, gamescope, gamemode, MangoHud, GE-Proton | jogos no 10 da tela, um workspace só deles, Big Picture onde você pedir, HDR na TV |

O hardware é uma placa NVIDIA (RTX 5080, `nvidia-open`), um monitor QHD 240 Hz (`DP-3`, o principal), um Full HD 144 Hz (`DP-2`) na vertical à esquerda dele e uma TV LG C4 (`HDMI-A-1`) em cima, usada só para jogar.
