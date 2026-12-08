#!/bin/sh
# Aplicativos padrão do xdg-open. Grava no ~/.config/mimeapps.list, que outros
# apps também editam (por isso o arquivo não fica no chezmoi): só as linhas
# daqui são trocadas. Roda de novo quando esta lista muda.
command -v xdg-mime >/dev/null 2>&1 || exit 0
xdg-mime default yazi-ghostty.desktop inode/directory # pastas: yazi no Ghostty
# vídeos: mpv, em todos os tipos video/* que ele declara (as gravações do
# Screen Recorder, os replays, mp4, mkv, webm...). Sem o mpv instalado, pula
MPV=/usr/share/applications/mpv.desktop
if [ -f "$MPV" ]; then
	sed -n 's/^MimeType=//p' "$MPV" | tr ';' '\n' | grep '^video/' |
		xargs -r xdg-mime default mpv.desktop
fi
exit 0
