# chezmoi: como funciona e o dia a dia

O modelo do chezmoi, o ciclo de editar, aplicar e commitar, os comandos e os prefixos dos nomes de arquivo.

[← Índice](../README.md)

## Como o chezmoi pensa

Existem **duas cópias** de cada arquivo:

```
  FONTE (o repositório)                         DESTINO (o que os programas leem)
  ~/.local/share/chezmoi/dot_config/tmux/tmux.conf   ──apply──▶   ~/.config/tmux/tmux.conf
                                                ◀──re-add──
```

- A **fonte** é a verdade: é ela que vai para o git e para o GitHub.
- O **destino** é só uma cópia. Se você editar `~/.config/tmux/tmux.conf` direto e não fizer nada, a próxima `chezmoi apply` **desfaz** a sua edição.
- Por isso, toda mudança termina na fonte. Há dois caminhos:
  - **(A) editar na fonte e aplicar:** `chezmoi edit` → `chezmoi apply`. É o caminho recomendado;
  - **(B) editar no destino e trazer de volta:** edita em `~` → `chezmoi re-add`.

O git é só o histórico da fonte. O chezmoi não faz commit sozinho.

## O ciclo básico

Toda mudança segue os mesmos passos:

```sh
# 1. editar (abre a FONTE no $EDITOR; ao salvar e fechar, aplica: --apply)
chezmoi edit --apply ~/.config/tmux/tmux.conf

# 2. testar o programa (recarregar o tmux: Ctrl+Space r)

# 3. ver o que mudou no repositório
chezmoi git -- status
chezmoi git -- diff

# 4. commit (mensagem em português, "Área: o que mudou"; um commit por mudança)
chezmoi git -- add -A
chezmoi git -- commit -m "tmux: descreva a mudança"

# 5. enviar para o GitHub (depois da busca de segredos, em push-e-atualizacoes.md)
chezmoi git -- push
```

`chezmoi git -- <comando>` é o próprio `git` rodando dentro da fonte. O mesmo vale para `chezmoi cd` seguido de `git` normal.

## Comandos do dia a dia

**Ver o estado**

| Comando | O que faz |
|---|---|
| `chezmoi status` | lista os arquivos em que fonte e destino diferem. Vazio quer dizer tudo em ordem. A 1ª letra é o que mudou desde o último apply; a 2ª, o que o `apply` faria (`M` modificar, `A` adicionar, `D` apagar, `R` rodar script) |
| `chezmoi diff` | mostra **exatamente** o que o `apply` mudaria em `~`. Rode sempre antes de um `apply` em que você não confia |
| `chezmoi managed` | lista todos os arquivos que o chezmoi controla |
| `chezmoi unmanaged` | lista o que está em `~` e o chezmoi **não** controla (útil para achar config que esqueceu de adicionar) |
| `chezmoi source-path ~/.config/tmux/tmux.conf` | mostra onde está a fonte de um arquivo |
| `chezmoi cat ~/.config/starship.toml` | mostra o conteúdo que o chezmoi geraria para o arquivo (útil para os templates) |
| `chezmoi doctor` | confere se a instalação do chezmoi está saudável |

**Mudar arquivos**

| Comando | O que faz |
|---|---|
| `chezmoi edit ARQUIVO` | abre a **fonte** do arquivo no editor; não aplica |
| `chezmoi edit --apply ARQUIVO` | igual, e aplica ao fechar o editor |
| `chezmoi apply` | copia tudo da fonte para `~` e roda os scripts |
| `chezmoi apply -v` | igual, listando cada arquivo |
| `chezmoi apply --dry-run -v` | mostra o que faria, sem fazer |
| `chezmoi apply ARQUIVO` | aplica só aquele arquivo |
| `chezmoi re-add` | traz para a fonte as edições feitas direto em `~` (em todos os arquivos já controlados) |
| `chezmoi re-add ARQUIVO` | igual, só para um arquivo |
| `chezmoi merge ARQUIVO` | quando fonte e destino mudaram os dois: abre um merge de 3 vias |

**Adicionar e remover**

| Comando | O que faz |
|---|---|
| `chezmoi add ~/.config/x/config` | começa a controlar um arquivo: copia de `~` para a fonte |
| `chezmoi add --create ARQUIVO` | adiciona como `create_`: só é criado se não existir |
| `chezmoi add --template ARQUIVO` | adiciona como template (`.tmpl`) |
| `chezmoi forget ARQUIVO` | para de controlar. **O arquivo continua em `~`**; sai só da fonte |
| `chezmoi destroy ARQUIVO` | para de controlar **e apaga** de `~` (cuidado) |

**Repositório e outras máquinas**

| Comando | O que faz |
|---|---|
| `chezmoi cd` | abre um shell dentro da fonte (`exit` para voltar) |
| `chezmoi git -- ...` | roda `git` na fonte sem sair de onde você está |
| `chezmoi update` | `git pull` na fonte e `apply`. É como trazer mudanças feitas em outra máquina |
| `chezmoi apply -R` | aplica e força a atualização dos externos (o TPM) |

## Prefixos dos nomes de arquivo

O nome do arquivo na fonte é a "configuração" do chezmoi:

| Prefixo/sufixo | Significado | Exemplo aqui |
|---|---|---|
| `dot_` | vira `.` | `dot_config/` → `~/.config/` |
| `private_` | permissão só para o seu usuário (700/600) | `private_dot_local/` |
| `executable_` | arquivo executável | `executable_tv-toggle` |
| `create_` | cria só se não existir; depois não mexe | os temas do Noctalia |
| `modify_` | um template recebe o arquivo atual e devolve o novo | `modify_starship.toml` |
| `run_onchange_after_` | script que roda depois do apply, quando o conteúdo dele muda | `run_onchange_after_bat-cache.sh.tmpl` |
| `.tmpl` | template: aceita variáveis como `{{ .chezmoi.homeDir }}` | o atalho do Lichii |
| `.chezmoi*` na raiz | arquivos especiais do chezmoi (não vão para `~`) | `.chezmoiexternal.toml`, `.chezmoiignore` |

**Não renomeie** um arquivo da fonte sem saber o que o prefixo faz. Para mudar só o prefixo, há `chezmoi chattr`, por exemplo `chezmoi chattr +executable ~/.local/bin/x`.
