# Aliases. Os de arquivos, pastas e ferramentas seguem o bash do Omarchy
# (default/bash/aliases), traduzidos para o zsh.

# eza: ls já em lista longa, com tamanhos legíveis (Omarchy); lt é a árvore
# de dois níveis com o status do git. ll, la e tree ficam como antes
alias ls='eza -lh --group-directories-first --icons=auto'
alias lsa='ls -a'
alias lt='eza --tree --level=2 --long --icons=auto --git'
alias lta='lt -a'
alias ll='eza -l --icons=auto --git --group-directories-first'
alias la='eza -la --icons=auto --git --group-directories-first'
alias tree='eza --tree --icons=auto'

alias cat='bat --paging=never'
alias v='nvim'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias g='git'
alias d='docker'
# t: entra na sessão main do tmux (a mesma do SUPER+ALT+Enter) ou cria
alias t='tmux new-session -A -s main'
# mise up sem esperar a idade mínima das versões novas (Omarchy)
alias mup='MISE_MINIMUM_RELEASE_AGE=0 mise up'

# cd com o zoxide (Omarchy, zd): sem argumento vai para a home; uma pasta que
# existe, entra; senão, pergunta ao zoxide e mostra para onde foi. O "z" do
# zoxide continua valendo
alias cd='zd'
function zd() {
	if (( $# == 0 )); then
		builtin cd ~
	elif [[ -d $1 || $1 == -* ]]; then
		builtin cd "$@"
	else
		# nf-md-folder_marker_outline, escapado para o arquivo ler sem Nerd Font
		z "$@" && print -r -- $'\U000F17A9 '"$PWD"
	fi
}

# n: Neovim; sem argumento, abre a pasta atual (Omarchy)
function n() {
	if (( $# == 0 )); then nvim .; else nvim "$@"; fi
}

# open: abre com o app padrão (xdg-open) sem prender o terminal nem sujar a
# tela com o log do app (Omarchy)
function open() {
	xdg-open "$@" >/dev/null 2>&1 &!
}

# ff: escolhe um arquivo no fzf, com prévia do bat; eff abre o escolhido no
# editor (Omarchy). O Ctrl+T do fzf continua para inserir o caminho na linha
alias ff="fzf --preview 'bat --style=numbers --color=always {}'"
function eff() {
	local file
	file=$(ff) && [[ -n $file ]] && ${EDITOR:-nvim} "$file" "$@"
}

# y: abre o yazi e, ao sair com q, o shell fica na pasta onde o yazi estava
# (Q sai sem mudar). Função do Quick Start do yazi.
function y() {
	local tmp cwd
	tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
	command yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd"
	command rm -f -- "$tmp"
}

# tdl: layout de trabalho no tmux (função tdl do Omarchy). Neovim à esquerda,
# a IA à direita (30%), um terminal embaixo (15%).
# Uso: tdl [comando da IA, padrão claude] [segunda IA, embaixo da primeira]
function tdl() {
	[[ -z $TMUX ]] && { echo "tdl: run it inside tmux." >&2; return 1; }
	local ai="${1:-claude}" ai2="$2" dir="$PWD" editor="$TMUX_PANE" ai_pane ai2_pane
	tmux rename-window -t "$editor" "${dir:t}"
	tmux split-window -v -l 15% -t "$editor" -c "$dir"
	ai_pane=$(tmux split-window -h -l 30% -t "$editor" -c "$dir" -P -F '#{pane_id}')
	if [[ -n $ai2 ]]; then
		ai2_pane=$(tmux split-window -v -t "$ai_pane" -c "$dir" -P -F '#{pane_id}')
		tmux send-keys -t "$ai2_pane" "$ai2" C-m
	fi
	tmux send-keys -t "$ai_pane" "$ai" C-m
	tmux send-keys -t "$editor" "${EDITOR:-nvim} ." C-m
	# o Omarchy seleciona "$opencode_pane", que não existe nessa função; aqui é o editor
	tmux select-pane -t "$editor"
}

# tds [ia]: layout "quadrado" no tmux (função tds do Omarchy): Neovim em cima
# à esquerda, lazygit em cima à direita (para ver o que muda enquanto a IA
# trabalha; o Omarchy usa o "hunk diff --watch"), terminal embaixo à esquerda e
# a IA embaixo à direita (padrão claude; o Omarchy usa o opencode).
function tds() {
	[[ -z $TMUX ]] && { echo "tds: run it inside tmux." >&2; return 1; }
	local ai="${1:-claude}" dir="$PWD" editor="$TMUX_PANE" terminal diff ai_pane
	tmux rename-window -t "$editor" "${dir:t}"
	terminal=$(tmux split-window -v -l 50% -t "$editor" -c "$dir" -P -F '#{pane_id}')
	diff=$(tmux split-window -h -l 50% -t "$editor" -c "$dir" -P -F '#{pane_id}')
	ai_pane=$(tmux split-window -h -l 50% -t "$terminal" -c "$dir" -P -F '#{pane_id}')
	tmux send-keys -t "$editor" "${EDITOR:-nvim} ." C-m
	tmux send-keys -t "$diff" "lazygit" C-m
	tmux send-keys -t "$ai_pane" "$ai" C-m
	tmux select-pane -t "$editor"
}

# tdw [ia] [ia2]: o tdl em todas as worktrees do repositório (as do ga), cada
# uma na sua janela do tmux, para vários agentes trabalharem em paralelo sem
# mexer nos arquivos uns dos outros. A janela atual fica com a worktree
# principal (se ela ainda for um painel só; senão, a principal ganha janela
# nova). Worktree que já tem um painel aberto na sessão é pulada: rodar de novo
# só abre as novas. Adaptação do tdlm do Omarchy (default/bash/fns/tmux), que
# faz o mesmo por subpasta.
function tdw() {
	[[ -z $TMUX ]] && { echo "tdw: run it inside tmux." >&2; return 1; }
	local -a wts open
	local main wt pane here=0 cmd="tdl ${(j: :)${(q)@}}"
	# a primeira worktree da lista é sempre a principal
	wts=(${(f)"$(git worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p')"})
	(( ${#wts} )) || { echo "tdw: not inside a git repository." >&2; return 1; }
	main=$wts[1]
	# pastas abertas nos outros painéis da sessão (este painel vai mudar de pasta)
	open=(${(f)"$(tmux list-panes -s -F '#{pane_id} #{pane_current_path}' | sed -n "/^${TMUX_PANE} /!s/^[^ ]* //p")"})
	for wt in $wts; do
		[[ -d $wt ]] || continue
		# aberta: um painel na worktree ou numa subpasta dela
		[[ -n ${(M)open:#${(b)wt}(|/*)} ]] && continue
		if [[ $wt == "$main" && $(tmux display -p -t "$TMUX_PANE" '#{window_panes}') == 1 ]]; then
			here=1
			continue
		fi
		# -d: cria a janela sem trocar para ela
		pane=$(tmux new-window -d -c "$wt" -P -F '#{pane_id}')
		tmux send-keys -t "$pane" "$cmd" C-m
	done
	(( here )) && builtin cd -- "$main" && tdl "$@"
	return 0
}

# ga <branch>: cria uma worktree da branch numa pasta irmã do repositório
# principal (gobid → gobid--feat-login) e entra nela. Se a branch já existe,
# abre ela; senão, cria a partir do HEAD atual. Ideia do Omarchy
# (default/bash/fns/worktrees), com a pasta calculada a partir do repositório
# principal, e não da pasta atual: funciona de uma subpasta ou de outra worktree.
function ga() {
	local branch="$1" main wt
	[[ -z $branch ]] && { echo "Usage: ga <branch>" >&2; return 1; }
	# a primeira worktree da lista é sempre a principal
	main=$(git worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')
	[[ -z $main ]] && { echo "ga: not inside a git repository." >&2; return 1; }
	wt="${main:h}/${main:t}--${branch//\//-}"
	if git show-ref --verify --quiet "refs/heads/$branch"; then
		git worktree add "$wt" "$branch" || return 1
	elif git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
		# só no remoto: segue a origin/<branch>, em vez de criar do HEAD atual
		git worktree add --track -b "$branch" "$wt" "origin/$branch" || return 1
	else
		git worktree add -b "$branch" "$wt" || return 1
	fi
	# o mise só confia no mise.toml de uma pasta nova depois do trust
	[[ -f $wt/mise.toml || -f $wt/.mise.toml ]] && mise trust "$wt"
	builtin cd -- "$wt"
}

# gd [-f]: dentro de uma worktree, volta ao repositório principal, apaga a
# worktree e a branch dela. Sem -f, o git recusa se houver mudanças não
# commitadas (worktree remove) ou commits não mesclados (branch -d), e nada
# se perde; com -f, força os dois. Recusa rodar no repositório principal.
function gd() {
	local force=0 wt main branch
	[[ $1 == -f ]] && force=1
	wt=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "gd: not inside a git repository." >&2; return 1; }
	main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
	[[ $wt == "$main" ]] && { echo "gd: this is the main worktree, not a linked one." >&2; return 1; }
	branch=$(git -C "$wt" branch --show-current)
	read -q "?Remove worktree ${wt:t}${branch:+ and branch $branch}? [y/N] " || { echo; return 1; }
	echo
	builtin cd -- "$main" || return 1
	if (( force )); then
		git worktree remove --force "$wt" || return 1
		[[ -n $branch ]] && git branch -D "$branch"
	else
		git worktree remove "$wt" || { echo "gd: use gd -f to discard the changes." >&2; return 1; }
		[[ -n $branch ]] && { git branch -d "$branch" || echo "gd: branch kept (not merged); delete it with git branch -D $branch." >&2; }
	fi
}
