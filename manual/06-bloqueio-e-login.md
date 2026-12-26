# Tela de bloqueio e tela de login

A tela de bloqueio (Noctalia) e a tela de login (Noctalia Greeter), com a instalação dela.

[← Índice](../README.md)

**Tela de bloqueio** (SUPER+Escape, e sozinha aos 10 min): widgets do Noctalia, no bloco `[lockscreen_widgets]` do `noctalia/config.toml`, iguais no monitor principal (DP-1, com posições e tamanhos ×4/3, por ser QHD) e na TV, e rearranjados em retrato no vertical (DP-3). Inspiração: dois prints de outro setup.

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

**Tela de login** (Noctalia Greeter): a mesma família visual, com o login em destaque. Papel de parede e cores do tema atual pelo Sync do Noctalia, desfoque e véu como os da tela de bloqueio, energia no mesmo canto, teclado do Hyprland, só no DP-1. Config em `system/noctalia-greeter/greeter.toml`, comentada; instalação e manutenção [abaixo](#instalar-a-tela-de-login-noctalia-greeter). A foto vem do AccountsService (veja lá).

## Instalar a tela de login (Noctalia Greeter)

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

O Auto-Sync já vem ligado no `noctalia/config.toml` (`[shell.greeter_sync]`): a cada troca de tema, o Noctalia copia papel de parede e cores para o greeter. Como ele só copia quando o tema muda, faça a primeira cópia à mão, depois de entrar pelo greeter: `noctalia msg greeter-sync` (ou **Settings → Lock Screen → Sync Now**). Sem ela, o greeter fica com o visual padrão, sem o seu papel de parede. Antes dela, é preciso ter escolhido um papel de parede (`theme-set <tema>` ou `noctalia msg wallpaper-set <imagem>`): é o que cria a entrada do monitor no `sync.toml`, e sem a entrada o `[appearance.wallpapers.DP-1]` do `greeter.toml` deixa o greeter sem imagem (2026-12-17). Ao trocar de monitor principal, repita os dois comandos.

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

O aviso "Login service is unavailable" é só da prévia (sem o greetd). A janela se chama `WL-1`: renomeie para ela as entradas `[appearance.wallpapers.DP-1]`.

**Sessão silenciosa:** o greetd abre a sessão no console do tty1. Com a sessão do pacote (`Hyprland (uwsm-managed)`), a saída do `uwsm start` ("Selected compositor ID: ...") aparece na tela entre o login e o Hyprland. A do repositório, `Hyprland (uwsm, quiet)`, é o mesmo comando com `systemd-cat` na frente, como o `login-session` do Omarchy: a saída vai para o journal (`journalctl --user -b -t hyprland-session`). O greeter lê as sessões de `/usr/local/share/wayland-sessions/` e de `/usr/share/wayland-sessions/`, então a do pacote continua no menu como reserva.

**Mudar a config:** edite o `greeter.toml` do repositório, rode o `install` acima de novo e `sudo systemctl restart greetd` (fora da sessão: ele derruba o login atual). **Se o login quebrar:** Ctrl+Alt+F2, entre e rode `sudo systemctl disable --now greetd` (e `sudo systemctl enable getty@tty1`, se o tiver desligado); no próximo boot volta o login de texto no tty1. Logs: `journalctl -b -u greetd`.

---
