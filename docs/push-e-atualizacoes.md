# Push e atualizações

O que conferir antes de enviar ao GitHub (o repositório é público) e como atualizar programas e plugins.

[← Índice](../README.md)

## Antes de cada push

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

## Atualizar programas e plugins

| O quê | Como | Depois |
|---|---|---|
| Sistema | `paru` (atualiza pacman + AUR), ou o widget de atualizações da barra (plugin `yuuto/arch-updater`: aparece com o número de pacotes quando há o que atualizar, confere a cada 3 h; o clique abre o painel, e **Update** roda o `paru` num terminal) | se o Hyprland atualizou, confira `hyprctl configerrors` |
| Plugins do Neovim | `:Lazy update` no nvim | `chezmoi re-add ~/.config/nvim/lazy-lock.json` e commit (fixa as versões novas) |
| Plugins do tmux | **Ctrl+Space U** | nada: os plugins não ficam no repositório |
| TPM | sozinho a cada 4 semanas no `chezmoi apply`, ou `chezmoi apply -R` | — |
| GE-Proton | `update-ge-proton` | reinicie a Steam e escolha a versão nova no jogo |
| Vodka | baixar e trocar a pasta à mão ([veja](../manual/07-jogos.md#recomps)) | abrir o launcher; apagar a pasta `vodka-vX.Y.Z` antiga quando a nova estiver boa |
| Go / Node | `mise upgrade` | — |
| Tema | **SUPER+CTRL+T** (ou `theme-set <Tema>`) | nada: os arquivos de tema não geram diff |
