# Workspaces e monitores

Como os workspaces se dividem pelas telas, os workspaces especiais e a TV. Os jogos têm o [manual deles](07-jogos.md).

[← Índice](../README.md)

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
- **A TV começa desligada no Hyprland** porque, em espera, ela continua "conectada" pelo HDMI. **SUPER+ALT+O** (`tv-toggle`) a liga e desliga; ela é uma tela como as outras. Ao desligar, os workspaces dela com janelas viram os próximos números livres do monitor, depois dos que ele já usa (o 3 da TV vira o 6), e voltam ao número antigo quando ela religa (Omarchy). Sem número livre (1 a 9 ocupados), ficam como "TV 3" e voltam do mesmo jeito. Um reload da config não a desliga. O som vai junto: ao ligar, a saída da TV aparece no painel de áudio e vira a padrão (o que já tocava muda também); ao desligar, ela some e o som volta ao Monitor.
- **Áudio pelas telas:** no painel de áudio do Noctalia (SUPER+CTRL+A) ficam **Monitor** (o QHD), **Vertical Monitor** e **Analog** (a placa-mãe), e a **TV** só enquanto ela está ligada no Hyprland. O padrão de fábrica da placa HDMI da NVIDIA dá uma tela por vez (um perfil por saída), e escolher outra exigia o pavucontrol. Aqui há dois perfis próprios, sem e com a TV (`alsa-card-profile/mixer/profile-sets/nvidia-hdmi.conf`; os nomes em `wireplumber/wireplumber.conf.d/51-nvidia-hdmi.conf`), e o `audio-screens-sync` troca entre eles pelos eventos de tela do Hyprland (`hyprland/monitors.lua`): vale para qualquer jeito de ligar a TV. A TV em espera continua "conectada" pelo HDMI, por isso quem decide é o Hyprland, e não a placa. A saída padrão só muda junto com o perfil: uma saída escolhida no painel continua até a TV ligar ou desligar.

- **Telas:** o QHD no meio, o Full HD na vertical à esquerda (`transform = 1`; de cabeça para baixo, troque por 3) e a TV centrada em cima do QHD. As posições e as contas ficam no topo de `hyprland/monitors.lua`.

**Numa máquina com outras telas, edite `screens` no `variables.lua` e os modos em `hyprland/monitors.lua`.** Os nomes das conexões aparecem em `hyprctl monitors all`. Os scripts (`tv-toggle`, `hdr`, `steam-bigpicture`) não têm o nome da TV escrito: o `monitors.lua` grava o nome dela em `$XDG_RUNTIME_DIR/hypr-screens.env` a cada carga da config, e eles leem dali. A posição e a escala da TV ligada também ficam no `monitors.lua` (`tv_on`), usado pelo `tv-toggle`.
