# dotfiles

Configuração do meu Arch Linux com Hyprland, gerenciada pelo [chezmoi](https://www.chezmoi.io/).

O ambiente: Hyprland 0.57 (config em Lua) com o shell gráfico Noctalia, Ghostty, tmux, zsh e Neovim, numa placa NVIDIA com um monitor QHD, um Full HD na vertical e uma TV LG C4 para jogar. Os detalhes estão em [O ambiente](manual/01-ambiente.md).

A documentação tem dois tipos de nota, como no [Omarchy](https://github.com/omacom/omarchy):

- **[Manual](#manual)**: como usar o ambiente no dia a dia.
- **[Docs](#docs)**: como o repositório funciona e como mantê-lo.

Se estiver perdido, comece pelo [ciclo básico do chezmoi](docs/chezmoi.md#o-ciclo-básico).

## Manual

**Começando**

1. [O ambiente](manual/01-ambiente.md): os programas de cada camada e o hardware
2. [Instalação numa máquina nova](manual/02-instalacao.md): pacotes, aplicar os dotfiles, zsh, primeira abertura

**O desktop**

3. [Atalhos](manual/03-atalhos.md): Hyprland, tmux e terminal
4. [Workspaces e monitores](manual/04-workspaces-e-monitores.md): blocos de 10 por tela, especiais, a TV
5. [Temas](manual/05-temas.md): Catppuccin Mocha, Noctalia, troca de tema e de papel de parede
6. [Tela de bloqueio e tela de login](manual/06-bloqueio-e-login.md): widgets e o Noctalia Greeter

**Jogos e apps**

7. [Jogos](manual/07-jogos.md): launchers, o workspace 10, HDR, Lichii, ES-DE, recomps, métricas e FPS
8. [Apps opcionais](manual/08-apps.md): Bruno
9. [Scripts em ~/.local/bin](manual/09-scripts.md): os scripts e as extensões do Chrome

**Quando algo dá errado**

10. [Problemas comuns](manual/10-problemas.md)

## Docs

- [Mapa do repositório](docs/mapa-do-repositorio.md): o que cada arquivo configura e para onde vai
- [chezmoi](docs/chezmoi.md): como ele pensa, o ciclo básico, os comandos e os prefixos dos nomes
- [Receitas](docs/receitas.md): mudar uma config, adicionar um script ou atalho, desfazer uma mudança...
- [Push e atualizações](docs/push-e-atualizacoes.md): a checagem antes de cada push e a atualização de programas
- [O que fica fora do repositório](docs/fora-do-repositorio.md)

O repositório é **público**: antes de cada push, rode a [checagem](docs/push-e-atualizacoes.md#antes-de-cada-push).
