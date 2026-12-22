# Temas: Catppuccin Mocha e Noctalia

Como o tema e o papel de parede são trocados e como cada programa os segue.

[← Índice](../README.md)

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
- **Atenção:** os arquivos `modify_` (`starship.toml`, `lazygit/config.yml` e `btop/btop.conf`) só se editam pelo repositório, com `chezmoi edit`. O `chezmoi re-add` **não funciona** neles. Veja [Editar um arquivo modify_](../docs/receitas.md#editar-um-arquivo-modify_).

**tmux:** segue o tema por um template próprio, e não pelo comunitário "tmux" (que reescreve o `tmux.conf` em `~` e troca o visual da barra).
- O `noctalia/templates/tmux.conf` (entrada `[theme.templates.user.tmux]`) gera `~/.local/state/noctalia/tmux.conf`, só com as cores (`@thm_bg`, `@thm_accent`...): as do terminal e o `secondary` como destaque (o peach, no Catppuccin).
- O `tmux/theme.conf` define o Mocha, lê esse arquivo se existir (`source-file -q`) e monta os estilos (bordas, popups, mensagens). A barra, no `tmux.conf`, só usa as `@thm_*`.
- Na troca de tema, o hook do template recarrega só o `theme.conf` nos tmux abertos, sem rodar o TPM. Sem o Noctalia: Catppuccin Mocha.

**Neovim:** segue o tema do sistema com o **plugin do mesmo tema** (catppuccin, gruvbox, kanagawa, nord, rose-pine, tokyonight, dracula, ayu, eldritch), na variante clara ou escura. Os templates comunitários do Noctalia para o Neovim pintam o código com só 3 tons; os plugins dos temas, não.
- O `lua/config/theme.lua` pergunta o tema ao Noctalia (`noctalia msg color-scheme-get`) e lê o modo em `~/.local/state/noctalia/nvim.lua`, gerado pelo template próprio `noctalia/templates/nvim.lua` (entrada `[theme.templates.user.nvim]` do `config.toml`).
- Na troca de tema, o hook do template manda `SIGUSR1` aos Neovim abertos, que trocam junto.
- Tema sem plugin (o "Noctalia", paletas da comunidade ou do papel de parede, tema só escuro no modo claro): `noctalia-base16` (`colors/noctalia-base16.lua`), com as cores do terminal do tema. Sem o Noctalia: Catppuccin Mocha.
- Fundo transparente em tudo e em todos os temas, pelo **transparent.nvim** (`lua/plugins/transparent.lua`), para o vidro do Ghostty aparecer (célula com cor de fundo explícita fica opaca): editor, janelas flutuantes, picker, grep, explorer e abas. A aba ativa é marcada pelo nome em negrito e pela barrinha na cor de destaque do tema. A statusline (como a do Omarchy) só tem as pílulas do modo e da hora: o tema `auto` da lualine sem o fundo das seções b, c, x e y. Ficam sólidos a seleção, a linha do cursor e o menu de completar. **`:TransparentToggle`** liga e desliga na hora; ao abrir, começa sempre ligado.
