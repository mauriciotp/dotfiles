# Apps opcionais

Apps que não vêm dos pacotes e se instalam à mão.

[← Índice](../README.md)

## Bruno

Cliente de APIs (bruno.com), em AppImage fora do repositório. O atalho de menu só aparece com o arquivo no lugar. O AppImage precisa do `fuse2` (lista de pacotes acima):

```sh
mkdir -p ~/Applications
mv ~/Downloads/bruno_*_x86_64_linux.AppImage ~/Applications/bruno.AppImage
chmod +x ~/Applications/bruno.AppImage

# ícones: extraídos do próprio AppImage (SquashFS), sem executá-lo
for s in 16 24 32 48 64 128 256 512; do
  7z e ~/Applications/bruno.AppImage "usr/share/icons/hicolor/${s}x${s}/apps/bruno.png" \
    -o"$HOME/.local/share/icons/hicolor/${s}x${s}/apps"
done
```

Para atualizar, baixe a versão nova por cima do `bruno.AppImage`. O atalho abre o Bruno no Wayland, o padrão desde a versão 4.4.0 (Electron 43, testado em 2026-12-18). Até a 4.3.0 ele precisava de `--ozone-platform=x11`, porque no Wayland a janela não abria com a placa NVIDIA; se isso voltar, ponha a flag de volta no `Exec` do `bruno.desktop.tmpl`.
