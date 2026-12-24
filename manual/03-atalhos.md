# Atalhos

Os atalhos principais do Hyprland, do tmux e do terminal. A lista completa abre no SUPER+F1.

[← Índice](../README.md)

A lista completa está sempre a um **SUPER+F1** de distância, porque ela é gerada a partir das descrições do `hypr/hyprland/keybinds.lua`. Ela abre no painel do plugin local `mauriciotp/keybinds` (`~/.local/share/noctalia/plugins/keybinds`): três colunas (duas no monitor vertical, mais estreito que o painel) com as categorias na ordem do `keybinds.lua`, as teclas à esquerda em pílulas coloridas pelo tipo (Super, Ctrl, Shift e Alt cada um com uma cor do tema; números, mouse e mídia em tons suaves, como no [kenn/keybind-cheatsheet](https://github.com/noctalia-dev/community-plugins/tree/main/keybind-cheatsheet)), a mesma ação com várias teclas numa linha só e os atalhos numerados juntos ("Go to N", Super 1–0). As colunas são equilibradas na ordem de leitura: uma categoria longa continua na coluna seguinte ("cont."), com pelo menos três linhas de cada lado. As descrições quebram linha em vez de serem cortadas. A busca filtra por categoria, ação e teclas, e Esc fecha. A lista vem do `keybinds --tsv`, relida a cada abertura, então um atalho novo aparece sem reiniciar o Noctalia. No terminal, `keybinds` mostra a mesma lista num fzf.

**Hyprland** (SUPER = tecla Windows)

| Atalho | Ação |
|---|---|
| SUPER+Return | terminal (Ghostty) na pasta pessoal. Para abrir na pasta do terminal em foco: **Ctrl+Shift+N** dentro do Ghostty (no tmux, os splits e o `c` já herdam a pasta do painel). Um script como o do Omarchy no SUPER+Return erraria a pasta aqui: todas as janelas do Ghostty são um único processo |
| SUPER+ALT+Return | terminal já no tmux (sessão `main`) |
| SUPER+Space | launcher do Noctalia |
| SUPER+SHIFT+B / F / N | navegador (sempre janela nova) / arquivos (Luciole) / Neovim |
| SUPER+S / M | especiais: scratchpad / Spotify (veja [Workspaces](04-workspaces-e-monitores.md)); SUPER+ALT+S manda a janela para o scratchpad, SUPER+SHIFT+S a tira do especial |
| SUPER+SHIFT+D / O | Discord / Obsidian (abre ou vai até a janela) |
| SUPER+SHIFT+I / M / X / T / Y | Instagram / WhatsApp / X / Telegram / YouTube, como webapps do Chrome (abre ou vai até a janela). Com SUPER+SHIFT+ALT: T TikTok, F Fluxer. Outro webapp com atalho: SUPER+CTRL+U |
| SUPER+CTRL+U | **criar ou remover um webapp**: painel do plugin local `mauriciotp/webapps`. A aba Installed lista os que existem, para editar (nome, ícone e tecla) ou remover, com o atalho junto. Na aba New: Digite a URL: ele busca os ícones e o nome do site e sugere uma tecla livre; troque o que quiser e Ctrl+Enter cria. O ícone também pode vir de uma URL, de um arquivo ou de um nome do [dashboardicons.com](https://dashboardicons.com). As teclas apagadas já têm dono (o nome aparece ao passar o mouse). O atalho é escrito na fonte do chezmoi (`variables.lua` e `keybinds.lua`) e aplicado; o commit fica para você |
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
| SUPER+\\ | layout do workspace em foco: dwindle (divide ao meio) ↔ scrolling (colunas lado a lado, de 0,49 da tela como no Omarchy: duas cabem e uma faixa da próxima aparece na borda; com só duas, elas passam para 0,5 e enchem a tela, se nenhuma teve a largura mudada à mão; as que não cabem ficam fora da tela, e o foco desliza até elas). No vertical, a fita do scrolling rola para baixo: cada janela com a largura toda, duas empilhadas, e as medidas abaixo valem para a altura. A escolha fica salva por tela e número em `~/.local/state/hypr/workspace-layouts` e volta depois de reiniciar. No scrolling, SUPER+; e SUPER+' estreitam e alargam a coluna em 10%, e SUPER+Y alterna a largura entre 1/3, 1/2, 2/3 e quase a tela inteira (0,98, com a mesma faixa da próxima); no dwindle, são a proporção e a direção da divisão, e não fazem nada com uma janela só (antes davam erro) |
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
