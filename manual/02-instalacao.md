# Instalação numa máquina nova

O passo a passo do zero. Os opcionais estão em [Jogos](07-jogos.md), [Apps opcionais](08-apps.md) e na [tela de login](06-bloqueio-e-login.md#instalar-a-tela-de-login-noctalia-greeter).

[← Índice](../README.md)

Pré-requisito: um Arch Linux instalado, com usuário, rede, `sudo` e o driver de vídeo.

## 1. Pacotes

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

## 2. Aplicar os dotfiles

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

## 3. zsh como shell padrão

```sh
chsh -s /usr/bin/zsh
```

Saia e entre de novo. Ao fazer login no **tty1**, o `.zprofile` abre o Hyprland sozinho, pelo uwsm (até instalar a tela de login, na [tela de login](06-bloqueio-e-login.md#instalar-a-tela-de-login-noctalia-greeter)).

## 4. Ajustes desta máquina

- **Telas:** confira os nomes em `hyprctl monitors all`, ponha-os em `screens` no `variables.lua` (`chezmoi edit ~/.config/hypr/variables.lua`) e ajuste os modos em `chezmoi edit ~/.config/hypr/hyprland/monitors.lua`.
- **Sem NVIDIA, ou numa VM:** comente as três linhas da NVIDIA com `chezmoi edit ~/.config/uwsm/env` (editado direto em `~`, o próximo `apply` as traria de volta).

## 5. Primeira abertura de cada programa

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
