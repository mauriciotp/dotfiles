#!/bin/sh
# Aplicativos padrão do xdg-open. Grava no ~/.config/mimeapps.list, que outros
# apps também editam (por isso o arquivo não fica no chezmoi): só as linhas
# daqui são trocadas. Roda de novo quando esta lista muda.
command -v xdg-mime >/dev/null 2>&1 || exit 0

# pastas: Luciole, o gerenciador gráfico do Noctalia. Sem ele instalado, o yazi
# no Ghostty. Só as pastas: ele também declara zip, tar etc.
if [ -f /usr/share/applications/dev.noctalia.luciole.desktop ]; then
	xdg-mime default dev.noctalia.luciole.desktop inode/directory
else
	xdg-mime default yazi-ghostty.desktop inode/directory
fi

# O app vira o padrão de todos os tipos que o .desktop dele declara e que
# casam com a regex. Sem o app instalado, pula
# $1: o .desktop em /usr/share/applications; $2: regex do tipo (^video/)
default_for() {
	desktop=/usr/share/applications/$1
	[ -f "$desktop" ] || return 0
	sed -n 's/^MimeType=//p' "$desktop" | tr ';' '\n' | grep -- "$2" |
		xargs -r xdg-mime default "$1"
}

# navegador: Google Chrome (desde 2026-12-18; antes o Firefox), para links e
# páginas. O xdg-settings da Chrome grava as mesmas linhas, mas o Firefox
# também se oferece como padrão: daqui o Chrome fica no apply
if [ -f /usr/share/applications/google-chrome.desktop ]; then
	xdg-mime default google-chrome.desktop text/html application/xhtml+xml \
		x-scheme-handler/http x-scheme-handler/https
fi

# vídeos: mpv, em todos os tipos video/* que ele declara (as gravações do
# Screen Recorder, os replays, mp4, mkv, webm...)
default_for mpv.desktop '^video/'
# imagens: imv, o visualizador leve e de teclado que a comunidade do Hyprland
# usa (o Omarchy tem o Omaview, só dele)
default_for imv.desktop '^image/'
# PDF e outros documentos: zathura com o mupdf (teclas do vim); o .desktop do
# plugin é o que declara os tipos
default_for org.pwmt.zathura-pdf-mupdf.desktop '^application/'
exit 0
