-- Própria: a curva começa rápido e assenta suave; as janelas surgem do
-- centro (popin)
hl.curve("smooth", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.0 } } })

-- speed em décimos de segundo (4 = 0,4 s)
hl.animation({ leaf = "global", enabled = true, speed = 6, bezier = "smooth" })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "smooth", style = "popin 80%" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "smooth" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "smooth", style = "slide" })
-- o workspace que sai também some enquanto desliza: no scrolling, as colunas
-- fora da tela passavam inteiras pelo workspace de destino (contorno do FI3EI2,
-- hyprwm/Hyprland, discussão 15612)
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 3, bezier = "smooth", style = "slidefade 100%" })
-- workspaces especiais (scratchpad, música) descem por cima da tela
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "smooth", style = "slidevert" })
