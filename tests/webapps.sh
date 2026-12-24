#!/bin/bash
# Testes de regressão dos scripts de webapps (webapp-install, webapp-bind,
# webapp-icons e webapp-remove), isolados: nada toca a sessão real nem ~.
#
# Uso: tests/webapps.sh
#
# Como funciona:
#   - cada grupo tem um HOME temporário, com uma cópia da fonte do chezmoi e só
#     a pasta do Hyprland e os scripts aplicados;
#   - o hyprctl é falso: os atalhos vêm do keybinds.lua da cópia, e o
#     configerrors, do Hyprland --verify-config sobre ela;
#   - os ícones vêm de um site local (python -m http.server), sem internet;
#   - os grupos rodam ao mesmo tempo, cada um na sua pasta.
set -uo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
readonly REPO
readonly STYLUA="${HOME}/.local/share/nvim/mason/bin/stylua"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/webapps.XXXXXX")
trap 'rm -rf "${WORK}"' EXIT

# ===== O ambiente de um grupo =====

# setup <grupo>: HOME próprio, com os scripts e o hypr aplicados pelo chezmoi
setup() {
    export HOME="${WORK}/$1"
    export XDG_CONFIG_HOME="${HOME}/.config" XDG_DATA_HOME="${HOME}/.local/share"
    export XDG_CACHE_HOME="${HOME}/.cache" XDG_STATE_HOME="${HOME}/.local/state"
    unset HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY DISPLAY
    SOURCE="${XDG_DATA_HOME}/chezmoi"
    BIN="${HOME}/.local/bin"
    KEYBINDS="${XDG_CONFIG_HOME}/hypr/hyprland/keybinds.lua"
    VARIABLES="${XDG_CONFIG_HOME}/hypr/variables.lua"
    mkdir -p "${SOURCE}" "${XDG_CONFIG_HOME}/hypr" "${BIN}" "${HOME}/fake"
    cp -r "${REPO}/dot_config" "${REPO}/private_dot_local" "${SOURCE}/"
    rm -rf "${SOURCE}/private_dot_local/private_share"
    chezmoi apply --force "${XDG_CONFIG_HOME}/hypr" "${BIN}" || exit 2

    cat >"${HOME}/fake/hyprctl" <<'EOF'
#!/bin/bash
case $1 in
binds) lua "$HOME/fake/binds.lua" ;;
reload) echo ok ;;
configerrors)
    # broken: erro se a config tem o trecho; needs: erro se não tem
    [[ -e $HOME/fake/needs ]] && ! grep -q "$(<"$HOME/fake/needs")" "$HOME/.config/hypr/hyprland/keybinds.lua" && echo "boom"
    [[ -e $HOME/fake/broken ]] && grep -q "$(<"$HOME/fake/broken")" "$HOME/.config/hypr/hyprland/keybinds.lua" && echo "boom"
    exit 0
    ;;
esac
EOF
    # as teclas escritas no keybinds.lua, no formato do hyprctl binds -j
    cat >"${HOME}/fake/binds.lua" <<'EOF'
local out = {}
local BITS = { SUPER = 64, CTRL = 4, ALT = 8, SHIFT = 1 }
for line in io.lines(os.getenv("HOME") .. "/.config/hypr/hyprland/keybinds.lua") do
	local keys, desc = line:match('^\t?bind%("([^"]+)", "([^"]+)"')
	if keys then
		local mask, key = 0, nil
		for part in keys:gmatch("[^%s+]+") do
			if BITS[part] then mask = mask + BITS[part] else key = part end
		end
		out[#out + 1] = ('{"modmask":%d,"key":"%s","submap":"","description":"%s"}'):format(mask, key, desc)
	end
end
print("[" .. table.concat(out, ",") .. "]")
EOF
    chmod +x "${HOME}/fake/hyprctl"
    export PATH="${HOME}/fake:${BIN}:${PATH}"
}

check() {
    if [[ $2 == "$3" ]]; then
        echo "  ok    $1"
    else
        echo "  FAIL  $1: got '$2', want '$3'"
    fi
}

# has <nome> <arquivo> <linha exata>
has() { check "$1" "$(grep -cFx -- "$3" "$2")" 1; }

# fails <nome> <trecho do erro> <comando...>
fails() {
    local name=$1 want=$2 out
    shift 2
    if out=$("$@" 2>&1); then
        check "${name}" "exit 0" "an error"
    elif [[ ${out} == *"${want}"* ]]; then
        check "${name}" ok ok
    else
        check "${name}" "${out}" "...${want}..."
    fi
}

hypr_sum() { cat "${KEYBINDS}" "${VARIABLES}" "${SOURCE}"/dot_config/hypr/{variables,hyprland/keybinds}.lua | md5sum; }

# a config editada: aplicada, no formato do StyLua e aceita pelo Hyprland
config_ok() {
    check "$1: source and target match" "$(chezmoi verify "${XDG_CONFIG_HOME}/hypr" && echo yes)" yes
    [[ -x ${STYLUA} ]] && check "$1: StyLua format" "$("${STYLUA}" --check "${XDG_CONFIG_HOME}/hypr" 2>&1)" ""
    check "$1: Hyprland accepts it" "$(Hyprland --verify-config -c "${XDG_CONFIG_HOME}/hypr/hyprland.lua" 2>&1 | grep -c 'config ok')" 1
}

# ===== Grupos =====

group_bind() {
    local before
    before=$(hypr_sum)
    webapp-bind --add Notion https://notion.so chrome-notion.so__-Default "SUPER + SHIFT + C" >/dev/null
    has "app entry" "${VARIABLES}" $'\t\tnotion = { classes = { "chrome-notion.so__-Default" }, command = "webapp-launch https://notion.so" },'
    has "bind line" "${KEYBINDS}" $'\tbind("SUPER + SHIFT + C", "Apps: Notion (web app)", open_app("notion"))'
    config_ok "add"
    webapp-bind --add Notion https://notion.so chrome-notion.so__-Default "super+shift+alt+e" >/dev/null
    has "changing the key replaces the line" "${KEYBINDS}" $'\tbind("SUPER + SHIFT + ALT + E", "Apps: Notion (web app)", open_app("notion"))'
    check "only one bind for the app" "$(grep -c 'open_app("notion")' "${KEYBINDS}")" 1
    check "--list gives the window class" "$(webapp-bind --list | grep -c $'^SUPER+ALT+SHIFT+E\tApps: Notion (web app)\tchrome-notion.so__-Default$')" 1
    webapp-bind --remove Notion >/dev/null
    check "remove undoes the add byte by byte" "$(hypr_sum)" "${before}"
    webapp-bind --add YouTube https://youtube.com chrome-youtube.com__-Default "SUPER + SHIFT + Y" >/dev/null
    check "adding what exists changes nothing" "$(hypr_sum)" "${before}"
}

group_bind_text() {
    webapp-bind --add 'Say "Olá" \ Ação' 'https://example.com/?a=1&b=$x;c' chrome-example.com__-Default "SUPER + SHIFT + E" >/dev/null
    has "URL with shell characters is quoted" "${VARIABLES}" $'\t\tsay_ola_acao = {'
    has "quoted command" "${VARIABLES}" $'\t\t\tcommand = "webapp-launch \'https://example.com/?a=1&b=$x;c\'",'
    webapp-bind --add '微信' https://wx.qq.com chrome-wx.qq.com__-Default "SUPER + SHIFT + C" >/dev/null
    check "name without latin letters uses the host" "$(grep -c '^		wx_qq_com = {' "${VARIABLES}")" 1
    webapp-bind --add 'End' https://end.dev chrome-end.dev__-Default "SUPER + SHIFT + A" >/dev/null
    check "reserved word gets a prefix" "$(grep -c '^		app_end = {' "${VARIABLES}")" 1
    webapp-bind --add '1Password' https://1password.com chrome-1password.com__-Default "SUPER + SHIFT + Z" >/dev/null
    check "leading digit gets a prefix" "$(grep -c '^		app_1password = {' "${VARIABLES}")" 1
    config_ok "odd names"
}

# nomes de todo tamanho em volta das 120 colunas: a quebra é a do StyLua
group_bind_width() {
    local name="A Rather Long Web App Name That Goes On" letter n=0
    for letter in A C E U V Z; do
        n=$((n + 1))
        webapp-bind --add "${name}${letter}" "https://long-name-${letter,,}.example.com/x${letter}" \
            "chrome-long-name-${letter,,}.example.com__x${letter}-Default" "SUPER + SHIFT + ${letter}" >/dev/null
        name+=xx
    done
    check "wide entries were added" "$(grep -c '^		a_rather_long' "${VARIABLES}")" "${n}"
    local pad=""
    for letter in A C D E F I; do
        webapp-bind --add "Pad${letter}${pad}" "https://p${letter,,}.example.com/${pad}" \
            "chrome-p${letter,,}.example.com__${pad}-Default" "SUPER + SHIFT + ALT + ${letter}" >/dev/null
        pad+="yyyyyy"
    done
    config_ok "wide lines"
}

group_bind_errors() {
    local before notion=(Notion https://notion.so chrome-notion.so__-Default)
    before=$(hypr_sum)
    fails "taken key" "already in use: Apps: Telegram" webapp-bind --add "${notion[@]}" "SUPER + SHIFT + T"
    fails "key outside the convention" "the shortcut must be" webapp-bind --add "${notion[@]}" "SUPER + C"
    fails "name of another app" "already another app" webapp-bind --add Discord https://discord.com chrome-discord.com__-Default "SUPER + SHIFT + C"
    fails "remove what does not exist" "no web app shortcut" webapp-bind --remove Notion
    echo 'open_app("notion")' >"${HOME}/fake/broken"
    fails "config error" "nothing changed: boom" webapp-bind --add "${notion[@]}" "SUPER + SHIFT + C"
    check "config error is undone, source and target" "$(hypr_sum)" "${before}"
    echo "-- pendente" >>"${KEYBINDS}"
    fails "target edited by hand" "differs from the chezmoi source" webapp-bind --add "${notion[@]}" "SUPER + SHIFT + C"
    check "the hand edit is still there" "$(tail -n 1 "${KEYBINDS}")" "-- pendente"
}

group_remove() {
    webapp-bind --remove YouTube >/dev/null
    check "youtube bind is gone" "$(grep -c 'open_app("youtube")' "${KEYBINDS}")" 0
    check "youtube app stays (media keys use it)" "$(grep -c '^		youtube = ' "${VARIABLES}")" 1
    webapp-bind --remove whatsapp >/dev/null
    check "the comment of the bind goes with it" "$(grep -c 'M de mensagem' "${KEYBINDS}")" 0
    check "multi-line app entry is gone" "$(grep -c 'whatsapp' "${VARIABLES}")" 0
    config_ok "remove"
}

group_install() {
    local apps="${XDG_DATA_HOME}/applications" icon="${HOME}/icon.png"
    magick -size 64x64 xc:red "${icon}"
    webapp-install --bind "SUPER + SHIFT + C" "Notion Calendar" 'calendar.notion.so/a?x=1&y=%20$z' "${icon}" >/dev/null
    check "Exec is quoted and escaped" "$(grep ^Exec= "${apps}/webapp-notion-calendar.desktop")" \
        "Exec=${BIN}/webapp-launch \"https://calendar.notion.so/a?x=1&y=%%20\\\\\$z\""
    check "desktop file is valid" "$(desktop-file-validate "${apps}/webapp-notion-calendar.desktop" 2>&1)" ""
    check "icon copied" "$(file -b --mime-type "${XDG_DATA_HOME}"/icons/hicolor/256x256/apps/webapp-notion-calendar.*.png)" image/png
    check "bind created" "$(grep -c 'open_app("notion_calendar")' "${KEYBINDS}")" 1
    fails "taken key stops the install" "already in use" webapp-install --bind "SUPER + SHIFT + T" Other other.com "${icon}"
    check "and leaves no launcher" "$(ls "${apps}" | grep -c other)" 0
    fails "javascript: URL" "must be http" webapp-install X 'javascript:alert(1)'
    fails "file: URL" "must be http" webapp-install X file:///etc/passwd
    fails "URL with a space" "must be http" webapp-install X 'https://a.com/b c'
    fails "name with only symbols" "needs a letter" webapp-install '...' a.com
    check "local server with a port" "$(webapp-install --class localhost:3000)" "chrome-localhost__-Default"
    check "webapp-remove --list" "$(webapp-remove --list)" \
        $'webapp-notion-calendar\tNotion Calendar\t'"$(echo "${XDG_DATA_HOME}"/icons/hicolor/256x256/apps/webapp-notion-calendar.*.png)"$'\tchrome-calendar.notion.so__a-Default\thttps://calendar.notion.so/a?x=1&y=%20$z'
    echo 'open_app("youtube")' >"${HOME}/fake/broken"
    fails "an error from before is not ours" "already has an error" webapp-remove "Notion Calendar"
    rm "${HOME}/fake/broken"
    echo 'open_app("notion_calendar")' >"${HOME}/fake/needs"
    fails "config error stops the removal" "nothing changed" webapp-remove "Notion Calendar"
    rm "${HOME}/fake/needs"
    check "and the web app is whole" "$(ls "${apps}" | grep -c notion):$(grep -c 'open_app("notion_calendar")' "${KEYBINDS}")" 1:1
    printf '[Desktop Entry]\nName=Notion Calendar\n' >"${apps}/tui-notion-calendar.desktop"
    webapp-remove webapp-notion-calendar >/dev/null
    check "remove by id: launcher, icon and only them" "$(ls "${apps}" "${XDG_DATA_HOME}/icons/hicolor/256x256/apps" | grep notion)" tui-notion-calendar.desktop
    check "the shortcut goes with it" "$(cat "${KEYBINDS}" "${VARIABLES}" | grep -c notion)" 0
    webapp-install "Plain" plain.com "${icon}" >/dev/null
    echo "-- pendente" >>"${KEYBINDS}"
    check "without a shortcut, the dotfiles don't matter" "$(webapp-remove Plain)" "Removed webapp-plain"
    fails "unknown name" "no web app or TUI" webapp-remove Nada
}

# recriar, renomear e falhar no meio
group_reinstall() {
    local apps="${XDG_DATA_HOME}/applications" icons="${XDG_DATA_HOME}/icons/hicolor/256x256/apps" sum
    magick -size 64x64 xc:red "${HOME}/red.png"
    magick -size 64x64 xc:blue "${HOME}/blue.png"
    echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 9 9"><circle cx="4" cy="4" r="4" fill="#08f"/></svg>' >"${HOME}/dot.svg"
    webapp-install Notes notes.com "${HOME}/red.png" >/dev/null
    sum=$(md5sum <"$(echo "${icons}"/webapp-notes.*)")
    fails "taken key on a reinstall" "already in use" webapp-install --bind "SUPER + SHIFT + T" Notes notes.com "${HOME}/blue.png"
    check "keeps the old icon" "$(md5sum <"$(echo "${icons}"/webapp-notes.*)")" "${sum}"
    fails "taken key on a new one" "already in use" webapp-install --bind "SUPER + SHIFT + T" Other other.com "${HOME}/blue.png"
    check "leaves no icon behind" "$(ls "${icons}" | sed "s/\.[0-9a-f]\{8\}\././")" webapp-notes.png
    fails "same name, another site" "already have a web app named" webapp-install Notes another.com "${HOME}/blue.png"
    check "the first one is untouched" "$(grep -c 'https://notes.com' "${apps}/webapp-notes.desktop"):$(md5sum <"$(echo "${icons}"/webapp-notes.*)")" "1:${sum}"
    webapp-install Notes notes.com "${HOME}/dot.svg" >/dev/null
    check "an SVG becomes a PNG, one file only" "$(cd "${icons}" && file -b --mime-type -- *)" image/png
    webapp-install "My Notes" notes.com "$(basename "${icons}"/webapp-notes.* .png)" >/dev/null
    check "renaming replaces the launcher" "$(ls "${apps}")" webapp-my-notes.desktop
    check "and keeps the icon it uses" "$(ls "${icons}" | sed "s/\.[0-9a-f]\{8\}\././")" webapp-notes.png
    webapp-remove "My Notes" >/dev/null
    check "removing takes the icon with another name" "$(ls "${icons}")" ""
    webapp-install "Tab A" "notes.com/?tab=a" >/dev/null
    webapp-install "Tab B" "notes.com/?tab=b" >/dev/null
    check "two addresses of one site can coexist" "$(ls "${apps}" | wc -l)" 2
    webapp-install Paint paint.com "${HOME}/red.png" >/dev/null
    sum=$(ls "${icons}")
    webapp-install Paint paint.com "${HOME}/blue.png" >/dev/null
    check "another icon gets another file name" "$([[ $(ls "${icons}") != "${sum}" ]] && ls "${icons}" | wc -l)" 1
    check "IPv6 class" "$(webapp-install --class 'http://[::1]:8080/x')" "chrome-[::1]__x-Default"
}

# editar: --replace e --no-bind
group_edit() {
    local apps="${XDG_DATA_HOME}/applications" icons="${XDG_DATA_HOME}/icons/hicolor/256x256/apps" keys="SUPER + SHIFT + C"
    magick -size 64x64 xc:red "${HOME}/red.png"
    webapp-install --bind "${keys}" Notes notes.com "${HOME}/red.png" >/dev/null
    webapp-install Other other.com >/dev/null
    webapp-install --bind "${keys}" --replace webapp-notes "My Notes" app.notes.com "$(echo "${icons}"/webapp-notes.*)" >/dev/null
    check "another name and site: one launcher" "$(cd "${apps}" && echo webapp-*)" "webapp-my-notes.desktop webapp-other.desktop"
    check "one icon" "$(ls "${icons}" | wc -l)" 1
    check "the shortcut moved" "$(webapp-bind --list | grep -P '\tchrome-(app\.)?notes')" $'SUPER+SHIFT+C\tApps: My Notes (web app)\tchrome-app.notes.com__-Default'
    check "the old window is gone" "$(grep -c 'chrome-notes.com' "${VARIABLES}")" 0
    fails "a name in use" "already have a web app named" webapp-install --replace webapp-my-notes Other app.notes.com
    fails "the address of another web app" "already opens that address" webapp-install --replace webapp-my-notes "My Notes" other.com/
    check "and the other one stays" "$(ls "${apps}" | grep -c other)" 1
    fails "nothing to replace" "no web app" webapp-install --replace webapp-nope Nope nope.com
    webapp-install --no-bind --replace webapp-my-notes "My Notes" app.notes.com >/dev/null
    check "--no-bind removes the shortcut" "$(grep -c 'notes.com' "${VARIABLES}"):$(webapp-bind --list | grep -c "My Notes")" 0:0
    check "and keeps the web app" "$(ls "${apps}" | wc -l)" 2
}

# o ambiente em volta: avisos no stderr e locale C
group_environment() {
    local real
    real=$(command -v chezmoi)
    printf '#!/bin/bash\necho "chezmoi: warning: config file template has changed" >&2\nexec %s "$@"\n' "${real}" >"${HOME}/fake/chezmoi"
    chmod +x "${HOME}/fake/chezmoi"
    LC_ALL=C webapp-bind --add "Ação" https://acao.com chrome-acao.com__-Default "SUPER + SHIFT + C" >/dev/null
    check "chezmoi warnings and the C locale" "$(grep -c '^		acao = {' "${VARIABLES}")" 1
    cat >>"${HOME}/fake/hyprctl" <<<'[[ $1 == reload ]] && echo x >>"$HOME/reloads"'
    webapp-bind --add "Ação" https://acao.com chrome-acao.com__-Default "SUPER + SHIFT + C" >/dev/null
    check "no change, no reload" "$(cat "${HOME}/reloads" 2>/dev/null)" ""
}

# um servidor que manda um byte por segundo não passa do prazo
group_slow() {
    local port server start
    cat >"${HOME}/slow.py" <<'EOF'
import socket, threading, time
s = socket.create_server(("127.0.0.1", 0)); print(s.getsockname()[1], flush=True)
def drip(c):
    try:
        c.recv(999); c.sendall(b"HTTP/1.0 200 OK\r\n\r\n")
        while True: c.sendall(b" "); time.sleep(1)
    except OSError: pass
while True: threading.Thread(target=drip, args=(s.accept()[0],), daemon=True).start()
EOF
    python3 "${HOME}/slow.py" >"${HOME}/port" &
    server=$!
    until port=$(grep . "${HOME}/port"); do sleep 0.1; done
    start=${SECONDS}
    WEBAPP_ICONS_DEADLINE=2 timeout 10 webapp-icons "http://127.0.0.1:${port}" >/dev/null
    check "a dripping site respects the deadline" "$?:$((SECONDS - start <= 4))" 0:1
    kill "${server}"
}

group_icons() {
    local site="${HOME}/site" port out server
    mkdir -p "${site}/img"
    magick -size 180x180 radial-gradient:red-blue "${site}/img/touch.png"
    magick -size 90x90 radial-gradient:red-blue "${site}/img/same.png"
    magick -size 512x512 radial-gradient:yellow-green "${site}/img/manifest.png"
    magick -size 32x32 xc:orange -size 16x16 xc:orange "${site}/favicon.ico"
    magick -size 64x64 xc:none "${site}/img/empty.png"
    echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"><circle cx="5" cy="5" r="5" fill="#08f"/></svg>' >"${site}/img/icon.svg"
    echo '{"short_name": "Local App", "icons": [{"src": "img/manifest.png"}, {"src": 3}, "x"]}' >"${site}/app.webmanifest"
    cat >"${site}/index.html" <<'EOF'
<html><head><title>Local App: a very long title | x</title>
<link href="img/touch.png" rel="apple-touch-icon"><link rel="icon" href="img/same.png">
<link rel=icon href=img/icon.svg><link rel="icon" href="img/empty.png"><link rel="icon" href="index.html">
<link rel="icon" href="file:///usr/share/pixmaps/archlinux-logo.png"><link rel="icon" href="http://[bad">
<link rel="manifest" href="app.webmanifest"></head></html>
EOF
    python3 -u -m http.server --bind 127.0.0.1 --directory "${site}" 0 >"${HOME}/server.out" 2>/dev/null &
    server=$!
    until port=$(grep -oP 'port \K\d+' "${HOME}/server.out"); do sleep 0.1; done
    # sem internet: um proxy que não existe para tudo que não é local
    export https_proxy=http://127.0.0.1:9 no_proxy=127.0.0.1
    out=$(webapp-icons "http://127.0.0.1:${port}")
    check "name comes from the manifest" "$(grep ^title <<<"${out}")" $'title\tLocal App'
    check "manifest, touch, svg and ico; no duplicate, empty, html or file:" "$(grep -c ^icon <<<"${out}")" 4
    check "largest first" "$(grep -m1 ^icon <<<"${out}" | cut -f4 | awk '{ print ($1 >= 128) }')" 1
    check "all are square PNGs" "$(cut -f2 <<<"$(grep ^icon <<<"${out}")" | xargs magick identify -format '%m %[fx:w==h] ')" "PNG 1 PNG 1 PNG 1 PNG 1 "
    check "a local file" "$(webapp-icons --ref "${site}/img/icon.svg" | cut -f1,3)" $'icon\tcustom'
    check "an image URL" "$(webapp-icons --ref "http://127.0.0.1:${port}/img/touch.png" | cut -f4)" 180
    fails "not an image" "no image found" webapp-icons --ref "http://127.0.0.1:${port}/index.html"
    fails "bad URL" "not a valid" webapp-icons 'http://[::1'
    fails "bad port" "not a valid" webapp-icons 'javascript:alert(1)'
    out=$(webapp-icons "http://127.0.0.1:9/") # site fora do ar
    check "site down: no icons, no error" "$?:${out}" "0:"
    kill "${server}"
}

# ===== Execução =====

main() {
    local group pids=() fails
    for group in bind bind_text bind_width bind_errors remove install reinstall edit environment slow icons; do
        (setup "${group}" && "group_${group}") >"${WORK}/${group}.log" 2>&1 &
        pids+=("$!")
    done
    wait "${pids[@]}"
    for group in bind bind_text bind_width bind_errors remove install reinstall edit environment slow icons; do
        echo "${group}"
        cat "${WORK}/${group}.log"
    done
    fails=$(cat "${WORK}"/*.log | grep -vc '^  ok ')
    echo
    echo "$(cat "${WORK}"/*.log | grep -c '^  ok ') passed, ${fails} failed or unexpected lines"
    ((fails == 0))
}

main
