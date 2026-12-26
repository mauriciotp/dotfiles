# Quando algo dá errado

Sintomas comuns e o que fazer.

[← Índice](../README.md)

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
| Um jogo (Proton/Wine) leva o cursor e o foco para outra tela ao abrir | a janela nova ainda está no (0,0) do layout, e o jogo pede o ponteiro no canto dela; o Hyprland o leva ao ponto válido mais próximo. Por isso o QHD fica na origem (`0x0`, no `monitors.lua`) e as outras telas em volta, com coordenadas negativas: não mude isso. À parte, o X11 põe no (0,0) dele a primeira tela na **ordem dos conectores** (HDMI-A-1, DP-1, DP-2, DP-3), e hoje é o vertical (DP-2): o QHD fica no DP-3, a única porta que a placa acende no boot (o Limine aparece nela). Os jogos chegam ao QHD pela marca de principal (`xrandr --primary`, no `monitors.lua`), que o Wine e a SDL usam como "tela 0"; o jogo que ainda abrir no vertical: `SDL_VIDEO_FULLSCREEN_DISPLAY=0 %command%` ou o `gamescope`. Trocou cabo: corrija `screens` no `variables.lua` e os widgets da tela de bloqueio (`noctalia/config.toml`, e apague a seção `[lockscreen_widgets]` do `~/.local/state/noctalia/settings.toml`). O áudio também muda: confira qual HDMI é cada tela em `pactl -f json list cards` (o `device.product.name` das portas `hdmi-output-N`) e ajuste os nomes no `nvidia-hdmi.conf` |
| No painel de áudio, uma tela some ou aparece com o nome de outra | o perfil próprio liga cada nome a um HDMI da placa (`nvidia-hdmi.conf`), e a ordem muda com a troca de cabos ou de conector. Confira como na linha acima. Depois de editar: `chezmoi apply` e `systemctl --user restart wireplumber` (o som corta um instante) |
| O som não vai para a TV ao ligá-la (ou não volta ao Monitor ao desligar) | quem decide é a prioridade das saídas, mas uma saída escolhida no painel passa à frente dela. `wpctl status` mostra a escolha guardada em "Default Configured Devices"; `wpctl clear-default` a apaga. Confira também se a placa vê a TV: `grep monitor_present '/proc/asound/card0/eld#0.0'` (1 com ela ligada no Hyprland) |
| A TV ficou com os workspaces depois de acordar o PC | `hyprctl reload`, que leva tudo de volta ao monitor |
| A TV liga em 4K@60 com um aviso, ou fica sem sinal | o PC ligou com a TV desligada, e o driver da NVIDIA só ofereceu até 4K@60. Com a TV ligada, tire e recoloque o cabo HDMI e aperte SUPER+ALT+O de novo. Reler a porta pelo kernel (`echo detect \| sudo tee /sys/class/drm/card1-HDMI-A-1/status`) não resolve (testado em 2026-11-10). Para conferir: `hyprctl monitors all -j \| jq -r '.[] \| select(.name=="HDMI-A-1") \| .availableModes[]' \| grep 3840x2160` deve listar o 143.98 ou 143.99 |
| Uma sessão do tmux que você matou voltou | o retrato salvo era anterior ao kill: mate de novo e aperte **Ctrl+Space Ctrl+s** |
| O `chezmoi diff` está vazio, mas há mudanças | o `diff` só compara o repositório com os arquivos em `~`. Commits sem push aparecem em `chezmoi git -- status` (`ahead N`) |

---
