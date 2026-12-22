# O que fica fora do repositório

O que não é versionado aqui, e por quê.

[← Índice](../README.md)

| O quê | Por quê |
|---|---|
| `~/.config/gh/`, `~/.kube/`, `~/.ssh/` | credenciais |
| `~/.local/state/noctalia/` | estado do Noctalia: o que a interface grava (tem prioridade sobre o `config.toml`), o catálogo de templates. Inclui dados pessoais que não vão para um repositório público: a cidade do clima (`[location]`) e o caminho do avatar (`[shell] avatar_path`). E a cópia dos widgets da tela de bloqueio que o Noctalia salva ao bloquear ([veja](../manual/06-bloqueio-e-login.md)) |
| `/var/lib/noctalia-greeter/` | estado da tela de login: o `greeter.toml` instalado do repositório (`system/`) e o que o Sync copia (`sync.toml`, papéis de parede) |
| `/var/lib/AccountsService/icons/` | a foto do usuário que a tela de login mostra (cópia do avatar) |
| temas do GTK, OBS, Heroic e Obsidian | gerados pelo Noctalia e nunca estiveram no repositório |
| plugins do tmux e do Neovim | baixados pelo TPM e pelo lazy.nvim |
| `/etc`, boot, lista de pacotes | fora do `~`; a lista de pacotes está documentada na [Instalação](../manual/02-instalacao.md#1-pacotes) |
| `~/.config/vodka/` | as escolhas do launcher do Vodka, com o caminho da sua extração do jogo ([veja](../manual/07-jogos.md#recomps)) |
| AppImages e jogos | grandes e binários; veja a [instalação do Lichii](../manual/07-jogos.md#emulador-lichii), a dos [recomps](../manual/07-jogos.md#recomps) e a do [Bruno](../manual/08-apps.md#bruno). Os jogos dos recomps são gerados da sua cópia e nunca podem ir para um repositório público |
