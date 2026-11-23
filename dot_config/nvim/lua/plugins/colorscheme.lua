-- Tema do Noctalia: o template comunitário "lazyvim" gera
-- ~/.config/nvim/colors/noctalia.lua a cada troca de tema do sistema, e o
-- Neovim aberto recarrega sozinho.
--
-- Fundo transparente: o Ghostty só aplica o background-opacity (e o blur do
-- Hyprland atrás dele) ao fundo padrão do terminal; célula com cor de fundo
-- explícita fica opaca. O tema não tem opção para isso, então o fundo sai
-- depois que ele carrega. Janelas flutuantes e statusline continuam sólidas.
return {
  {
    "LazyVim/LazyVim",
    init = function()
      vim.api.nvim_create_autocmd("ColorScheme", {
        pattern = "noctalia",
        callback = function()
          for _, group in ipairs({ "Normal", "NormalNC" }) do
            local hl = vim.api.nvim_get_hl(0, { name = group })
            hl.bg = nil
            vim.api.nvim_set_hl(0, group, hl)
          end
        end,
      })
    end,
    opts = { colorscheme = "noctalia" },
  },
}
