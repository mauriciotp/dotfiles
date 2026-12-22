#!/bin/bash
# Testes de regressão dos jogos e launchers do Hyprland (hypr/hyprland/games/),
# num Hyprland aninhado e isolado: nada toca a sessão real.
#
# Uso: tests/hypr-jogos.sh   (dentro de uma sessão do Hyprland)
#
# Como funciona:
#   - a config é a da fonte do chezmoi (chezmoi archive), com uma entrada
#     própria (test.lua) que carrega só o que os jogos usam: sem execs, sem
#     monitors.lua, sem atalhos;
#   - o estado dos workspaces vai para uma pasta temporária (F.runtime_file e
#     XDG_STATE_HOME trocados), e não para os arquivos da sessão real;
#   - as telas são headless com os nomes do variables.lua (DP-3, DP-2,
#     HDMI-A-1), e as janelas de teste são do Ghostty, com classes inventadas
#     (o Ghostty exige ponto na classe; por isso os launchers de teste,
#     com.teste.launcher e com.teste.gamelauncher, entram no catálogo só aqui).
#
# Rodar antes e depois de mexer em games/, apps/steam.lua ou utils/workspaces.lua.
set -uo pipefail

readonly TIMEOUT=8 # segundos esperando uma janela abrir ou fechar

WORK=$(mktemp -d "${TMPDIR:-/tmp}/hypr-jogos.XXXXXX")
HYPR_PID=""
INSTANCE=""
WL=""
FAILS=0
PASSES=0

cleanup() {
    if [[ -n ${HYPR_PID} ]]; then
        kill "${HYPR_PID}" 2>/dev/null
        wait "${HYPR_PID}" 2>/dev/null
    fi
    # a pasta da instância (sockets) fica para trás quando o Hyprland é morto
    [[ -n ${INSTANCE} ]] && rm -rf "${XDG_RUNTIME_DIR:?}/hypr/${INSTANCE}"
    pkill -f -- "--class=com\.teste\." 2>/dev/null
    rm -rf "${WORK}"
}
trap cleanup EXIT

die() {
    echo "$*" >&2
    exit 2
}

hc() { hyprctl -i "${INSTANCE}" "$@"; }

# ===== A instância de teste =====

start_hyprland() {
    command -v ghostty >/dev/null || die "ghostty not found: the test windows need it."
    [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || die "Run this inside a Hyprland session."

    chezmoi archive --format tar "${HOME}/.config/hypr" | tar x -m -C "${WORK}" ||
        die "chezmoi archive failed."
    local cfg="${WORK}/.config/hypr" modules
    modules=$(game_modules) || exit 2
    mkdir -p "${WORK}/state"
    cat >"${cfg}/test.lua" <<EOF
-- Entrada dos testes (tests/hypr-jogos.sh): só o que os jogos usam
-- o foco não segue o mouse: o mouse real, passando sobre a janela do
-- aninhado (WAYLAND-1), mudaria a tela em foco no meio de um cenário
hl.config({
	misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
	input = { follow_mouse = 0, mouse_refocus = false },
})
local F = require("utils.functions")
-- estado isolado da sessão real
F.runtime_file = function(name)
	return "${WORK}/state/" .. name
end
-- launchers de teste no catálogo, antes das regras (o Ghostty exige ponto na
-- classe): um só launcher, e um launcher que também é jogo, como o gamescope
local catalog = require("hyprland.games.catalog")
table.insert(catalog.launchers, "^com\\\\.teste\\\\.launcher\$")
table.insert(catalog.games, "^com\\\\.teste\\\\.gamelauncher\$")
table.insert(catalog.launchers, "^com\\\\.teste\\\\.gamelauncher\$")
require("utils.workspaces")
require("hyprland.rules")
${modules}
require("hyprland.tags")
EOF

    local before
    before=$(hyprctl instances -j | jq -r '.[].instance')
    env -u HYPRLAND_INSTANCE_SIGNATURE XDG_STATE_HOME="${WORK}/state" \
        Hyprland -c "${cfg}/test.lua" >"${WORK}/hyprland.out" 2>&1 &
    HYPR_PID=$!

    local try
    for ((try = 0; try < TIMEOUT * 4; try++)); do
        INSTANCE=$(hyprctl instances -j | jq -r --arg before "${before}" \
            '.[] | select(.instance as $i | ($before | split("\n") | index($i)) | not) | .instance' | head -n 1)
        [[ -n ${INSTANCE} ]] && hc monitors -j >/dev/null 2>&1 && break
        sleep 0.25
    done
    [[ -n ${INSTANCE} ]] || die "The nested Hyprland did not start (log: ${WORK}/hyprland.out)."
    WL=$(hyprctl instances -j | jq -r --arg i "${INSTANCE}" '.[] | select(.instance == $i) | .wl_socket')

    local errors
    errors=$(hc configerrors)
    [[ -z ${errors//[[:space:]]/} ]] || die "Config errors in the test instance: ${errors}"

    # as três telas do variables.lua: QHD 1–10, vertical 11–20, TV 21–30
    hc output create headless DP-3 >/dev/null
    hc output create headless DP-2 >/dev/null
    hc output create headless HDMI-A-1 >/dev/null
    sleep 1
    # sem a saída da janela do aninhado (WAYLAND-1): o mouse real, passando
    # por cima dela, mexia o cursor e o foco do aninhado no meio de um cenário
    # (o jogo ia para o 40, o bloco dela). Só as três telas headless ficam
    hc output remove WAYLAND-1 >/dev/null
    sleep 1
    hc monitors -j | jq -e 'length == 3' >/dev/null || die "Expected only the three headless screens."
}

# Os módulos dos jogos e dos apps, na ordem do hyprland.lua (as listas GAMES,
# da pasta games/, e APPS, da pasta apps/). As linhas são juntadas antes: o
# StyLua quebra a lista em uma linha por item quando ela passa de 120 colunas.
# Lista vazia ou não achada para o teste, em vez de rodar sem os módulos dela
game_modules() {
    local cfg="${WORK}/.config/hypr" pair list dir names name
    for pair in GAMES:games APPS:apps; do
        list=${pair%%:*} dir=${pair#*:}
        names=$(tr '\n' ' ' <"${cfg}/hyprland.lua" | grep -o "local ${list} = {[^}]*}" | grep -o '"[^"]*"' | tr -d '"')
        [[ -n ${names} ]] || die "List ${list} not found in hyprland.lua."
        for name in ${names}; do
            [[ -f ${cfg}/hyprland/${dir}/${name}.lua ]] && echo "require(\"hyprland.${dir}.${name}\")"
        done
    done
    return 0
}

# ===== Janelas =====

# open <classe> [VAR=valor...]: abre uma janela de teste e espera ela aparecer
open() {
    local class=$1
    shift
    env "$@" WAYLAND_DISPLAY="${WL}" DISPLAY= setsid -f ghostty --class="${class}" >/dev/null 2>&1
    wait_for "${class}" 1 || echo "  (window ${class} did not open)"
}

close() {
    hc dispatch "hl.dsp.window.close({ window = 'class:$1' })" >/dev/null
    wait_for "$1" 0
}

# wait_for <classe> <1|0>: espera a janela existir (1) ou sumir (0)
wait_for() {
    local try n
    for ((try = 0; try < TIMEOUT * 4; try++)); do
        n=$(hc clients -j | jq --arg c "$1" '[.[] | select(.class == $c)] | length')
        if [[ $2 == 1 && ${n} -gt 0 ]] || [[ $2 == 0 && ${n} -eq 0 ]]; then
            sleep 0.5 # os eventos (F.later) terminam
            return 0
        fi
        sleep 0.25
    done
    return 1
}

# field <classe> <expressão jq sobre o cliente>
field() { hc clients -j | jq -r --arg c "$1" "[.[] | select(.class == \$c)][0] | $2"; }

ws_of() { field "$1" '.workspace.id'; }
tags_of() { field "$1" '.tags | sort | join(",")'; }
fullscreen_of() { field "$1" '.fullscreen'; }
active_class() { hc activewindow -j | jq -r '.class // ""'; }
focus_monitor() {
    hc dispatch "hl.dsp.focus({ monitor = '$1' })" >/dev/null
    sleep 0.3
}
focused_monitor() { hc monitors -j | jq -r '.[] | select(.focused) | .name'; }
# a tela onde o cursor está, pelas coordenadas (tamanho lógico de cada tela)
cursor_monitor() {
    local x y
    IFS=', ' read -r x y <<<"$(hc cursorpos)"
    hc monitors -j | jq -r --argjson x "${x}" --argjson y "${y}" '.[]
        | select($x >= .x and $x < .x + .width / .scale and $y >= .y and $y < .y + .height / .scale) | .name'
}
# move_cursor_to <tela>: o cursor no centro da tela, como o warp de um jogo
move_cursor_to() {
    local xy
    xy=$(hc monitors -j | jq -r --arg m "$1" '.[] | select(.name == $m) | "x = \(.x + .width / .scale / 2 | floor), y = \(.y + .height / .scale / 2 | floor)"')
    hc dispatch "hl.dsp.cursor.move({ ${xy} })" >/dev/null
    sleep 0.3
}
monitor_name_of() { hc monitors -j | jq -r --argjson id "$(field "$1" '.monitor')" '.[] | select(.id == $id) | .name'; }

# O 10 de cada tela (blocos do variables.lua)
games_ws_of() {
    case $1 in
        DP-3) echo 10 ;;
        DP-2) echo 20 ;;
        HDMI-A-1) echo 30 ;;
        *) echo "?" ;;
    esac
}

check() {
    local name=$1 got=$2 want=$3
    if [[ ${got} == "${want}" ]]; then
        PASSES=$((PASSES + 1))
        echo "  ok    ${name}"
    else
        FAILS=$((FAILS + 1))
        echo "  FAIL  ${name}: got '${got}', want '${want}'"
    fi
}

# ===== Cenários =====

scenario_classes() {
    echo "Games by class (on the QHD, after a normal window had focus)"
    focus_monitor DP-3
    open com.teste.janela
    open com.teste.exe
    check "class game gets the rule tags" "$(tags_of com.teste.exe)" "game*,wine*"
    check "class game opens on the QHD 10" "$(ws_of com.teste.exe)" 10
    close com.teste.exe

    open com.teste.setup.exe
    check "installer .exe is not a game" "$(tags_of com.teste.setup.exe)" "wine*"
    close com.teste.setup.exe
}

scenario_steam_native() {
    echo "Native Steam games (SteamGameId)"
    hc dispatch "hl.dsp.focus({ window = 'class:com.teste.janela' })" >/dev/null
    open com.teste.nativo SteamGameId=730
    check "store game gets the tag" "$(tags_of com.teste.nativo)" "game"
    check "store game opens on the QHD 10" "$(ws_of com.teste.nativo)" 10

    hc reload >/dev/null
    sleep 1.5
    check "the tag survives a reload" "$(tags_of com.teste.nativo)" "game"
    check "no config errors after the reload" "$(hc configerrors | tr -d '[:space:]')" ""
    close com.teste.nativo

    hc dispatch "hl.dsp.focus({ window = 'class:com.teste.janela' })" >/dev/null
    open com.teste.atalho SteamGameId=14023878694687211520
    check "non-Steam shortcut is not a game" "$(tags_of com.teste.atalho)" ""
    close com.teste.atalho

    # instalador aberto pela Steam: herda o SteamGameId, e a tag wine (que os
    # not_games não tiram) impede que vire jogo nativo
    hc dispatch "hl.dsp.focus({ window = 'class:com.teste.janela' })" >/dev/null
    open com.teste.setup.exe SteamGameId=730
    check "Steam-launched installer is not a native game" "$(tags_of com.teste.setup.exe)" "wine*"
    close com.teste.setup.exe
}

scenario_screen_off() {
    echo "The remembered screen turns off (the TV)"
    focus_monitor HDMI-A-1
    open com.teste.tv
    close com.teste.tv
    hc output remove HDMI-A-1 >/dev/null
    sleep 1
    local focused
    focused=$(focused_monitor)
    open com.teste.exe
    check "game opens on the 10 of the focused screen (${focused})" "$(ws_of com.teste.exe)" "$(games_ws_of "${focused}")"
    close com.teste.exe
    hc output create headless HDMI-A-1 >/dev/null
    sleep 1
}

scenario_launchers() {
    echo "Launchers"
    focus_monitor DP-2
    open com.teste.launcher
    check "launcher opens fullscreen" "$(fullscreen_of com.teste.launcher)" 2

    hc dispatch "hl.dsp.window.move({ window = 'class:com.teste.launcher', workspace = '20', follow = true })" >/dev/null
    sleep 1
    check "launcher moved to the 10 goes to the 9" "$(ws_of com.teste.launcher)" 19
    check "and stays fullscreen" "$(fullscreen_of com.teste.launcher)" 2

    hc dispatch "hl.dsp.focus({ window = 'class:com.teste.janela' })" >/dev/null
    sleep 0.3
    open com.teste.exe
    check "game goes to the 10 of the launcher's screen" "$(ws_of com.teste.exe)" 20
    close com.teste.exe
    sleep 0.5
    check "closing the game brings the launcher back" "$(active_class)" com.teste.launcher
    check "fullscreen again" "$(fullscreen_of com.teste.launcher)" 2
    close com.teste.launcher

    # launcher que também é jogo (como o gamescope): os efeitos de jogo, mas
    # abre onde você está, e não no 10 (de onde iria para o 9)
    hc dispatch "hl.dsp.focus({ workspace = '3' })" >/dev/null
    sleep 0.3
    open com.teste.gamelauncher
    check "game launcher has both tags" "$(tags_of com.teste.gamelauncher)" "game*,launcher*"
    check "game launcher opens where you are" "$(ws_of com.teste.gamelauncher)" 3
    close com.teste.gamelauncher
}

# O jogo do Wine leva o cursor ao (0,0) do X11, o canto do vertical, ao abrir
# (captura da sessão real, 2026-12-22): o games/cursor.lua o traz de volta à
# janela quando ela entra em tela cheia. O warp da abertura não se reproduz
# aqui; o cursor vai à outra tela pelo dispatcher, depois da abertura
scenario_cursor() {
    echo "Cursor pulled to another screen by a Wine game"
    focus_monitor DP-3
    hc dispatch "hl.dsp.focus({ window = 'class:com.teste.janela' })" >/dev/null
    open com.teste.exe
    local home
    home=$(monitor_name_of com.teste.exe)
    move_cursor_to DP-2
    check "the cursor starts on the other screen" "$(cursor_monitor)" DP-2
    hc dispatch "hl.dsp.window.fullscreen({ mode = 'fullscreen', action = 'set', window = 'class:com.teste.exe' })" >/dev/null
    sleep 0.5
    check "fullscreen game brings the cursor back (${home})" "$(cursor_monitor)" "${home}"
    close com.teste.exe

    # o instalador (wine, sem game) não puxa o cursor
    hc dispatch "hl.dsp.focus({ window = 'class:com.teste.janela' })" >/dev/null
    open com.teste.setup.exe
    move_cursor_to DP-2
    hc dispatch "hl.dsp.window.fullscreen({ mode = 'fullscreen', action = 'set', window = 'class:com.teste.setup.exe' })" >/dev/null
    sleep 0.5
    check "an installer does not move the cursor" "$(cursor_monitor)" DP-2
    close com.teste.setup.exe
}

# Regex inválida numa regra (um erro de digitação no catálogo): o Hyprland não
# acusa no configerrors nem no --verify-config; a regra só nunca casa
# (RegexMatchEngine.cpp do Hyprland 0.57: a RE2 não é conferida). O único
# sinal é a linha do re2 na saída do processo. No fim, para pegar também as do
# reload
scenario_regexes() {
    echo "Rule regexes"
    local bad
    bad=$(grep -o "Error parsing '[^']*'" "${WORK}/hyprland.out" | sort -u | paste -sd ' ')
    check "every rule regex compiles" "${bad}" ""
}

main() {
    start_hyprland
    scenario_classes
    scenario_steam_native
    scenario_screen_off
    scenario_launchers
    scenario_cursor
    scenario_regexes
    echo
    echo "${PASSES} passed, ${FAILS} failed"
    ((FAILS == 0))
}

main "$@"
