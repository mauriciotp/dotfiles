# Receitas

Passo a passo para as situações comuns de manutenção.

[← Índice](../README.md)

## Mudar uma config qualquer
```sh
chezmoi edit --apply ~/.config/ghostty/config.ghostty
# testa → commit
```

## Editei direto em ~ (sem chezmoi edit)
```sh
chezmoi diff                 # o diff aparece "ao contrário": o apply DESFARIA sua edição
chezmoi re-add ~/.config/ghostty/config.ghostty
chezmoi diff                 # agora vazio
```

## Editar um arquivo `modify_`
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

## Começar a controlar um programa novo
```sh
chezmoi add ~/.config/programa/config.toml
chezmoi git -- add -A && chezmoi git -- commit -m "programa: add config"
```
Antes de adicionar, confira que o arquivo **não tem senha, token nem caminho pessoal**: o repositório é público. Se o caminho tiver o seu home, use um template com `{{ .chezmoi.homeDir }}`.

## Adicionar um script em ~/.local/bin
```sh
chezmoi add ~/.local/bin/meu-script      # se ele já for executável, entra como executable_
```

## Adicionar um atalho no Hyprland
1. `chezmoi edit --apply ~/.config/hypr/hyprland/keybinds.lua`, no bloco certo.
2. Copie uma linha `bind(...)` existente. A descrição em inglês é o que aparece no SUPER+F1.
3. Valide **antes** de recarregar:
   ```sh
   Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
   ```
4. O Hyprland recarrega sozinho ao gravar a config; à força, `hyprctl reload`. A TV ligada continua ligada (o `monitors.lua` mantém o modo de agora).
5. Confira se não sobrou erro: `hyprctl configerrors`.

## Checar o código Lua do Hyprland
Além do `--verify-config`, que roda a config, dá para checar o formato e os tipos sem rodar nada (o StyLua e o LuaLS vêm do Mason do Neovim):
```sh
cd ~/.config/hypr
~/.local/share/nvim/mason/bin/stylua --check .
~/.local/share/nvim/mason/bin/lua-language-server --check="$PWD" --configpath=.luarc.json --checklevel=Information
```
O LuaLS usa os stubs da API `hl` (`/usr/share/hypr/stubs`) e deve terminar em "no problems found".

## Fazer um app flutuar, ou abrir num especial
Descubra a classe da janela com `hyprctl clients` (campo `class:`). As regras diferenciam maiúsculas de minúsculas.
- **Flutuar:** acrescente a classe numa das listas de tag do `hypr/hyprland/rules.lua` (`float`, `float_60_70`...). O que cada tag faz está em `hypr/hyprland/tags.lua`.
- **App com janelas extras sem janela-pai** (configurações, chat), como a Steam e o Obsidian: no `hypr/hyprland/apps/<app>.lua`, `F.tagged_rule("float", ...)` (ou uma tag de tamanho, como a `float_60_70` do Obsidian) para todas as janelas e `F.tagged_rule("tile", ...)` para a principal, pelo título inicial (se outra janela do app abre com o mesmo título, a regra não basta: veja a Steam).
- **Num especial** (só app de olhar e fechar, como música e btop): acrescente o app na tabela `toggles` do `hypr/variables.lua`. App de trabalhar junto com outras janelas fica num workspace normal, com uma tecla de `launch-or-focus`: acrescente o app na tabela `apps` do `hypr/variables.lua` (classes e comando) e uma linha `bind(..., open_app("<nome>"))` no `keybinds.lua`. As regras do app usam a mesma classe com `F.app_class("<nome>")`.
- **Regra só daquele app** (workspace fixo, foco, tamanho): crie `hypr/hyprland/apps/<app>.lua` com `F.window(...)` e ponha o nome na lista do `hypr/hyprland.lua`.

## Trocar o app padrão de um tipo de arquivo
O `xdg-open` (usado pelos apps em "abrir pasta", "abrir com o padrão" etc.) lê o `~/.config/mimeapps.list`. Esse arquivo fica fora do chezmoi, porque outros apps também o editam; as escolhas ficam no script `run_onchange_after_mime-defaults.sh`, uma linha `xdg-mime default <app>.desktop <tipo>` por tipo, ou `default_for <app>.desktop <regex>` para todos os tipos que o app declara:

```sh
xdg-mime query filetype ARQUIVO            # o tipo (ex.: image/png)
xdg-mime query default image/png           # quem abre hoje
"$EDITOR" "$(chezmoi source-path)/run_onchange_after_mime-defaults.sh"   # script não tem destino: o chezmoi edit não o aceita
chezmoi apply                              # o script roda de novo porque mudou
```

Hoje ele define as pastas e os vídeos. Pastas (`inode/directory`): o Luciole ou, sem ele instalado, o `yazi-ghostty.desktop`, que abre o yazi dentro do Ghostty. Vídeos: o `mpv.desktop` em todos os tipos `video/*` que ele declara (gravações e replays do Screen Recorder incluídos), se o mpv estiver instalado; para trocar de player, mude o script, e não o `xdg-mime` à mão, que o próximo `apply` do script desfaz. Apps de terminal (`Terminal=true`, como o `yazi.desktop` do pacote) não funcionam direto no `xdg-open`: ele os roda sem terminal. O launcher do Noctalia não tem esse problema, porque põe esses apps no `$TERMINAL` sozinho.

## Parar de controlar um arquivo
```sh
chezmoi forget ~/.config/programa/config.toml   # fica no disco, sai do repo
```

## Trazer mudanças feitas em outra máquina
```sh
chezmoi update -v
```

## Desfazer uma mudança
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
