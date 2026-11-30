-- Carrega o tema atual gerado pelo Omarchy.
-- Antes este arquivo era um symlink direto para
-- ~/.local/state/omarchy/current/theme/neovim.lua; quando o alvo ainda não
-- existia (fora do Omarchy ou antes do primeiro "omarchy theme set"), o
-- LazyVim falhava ao carregar `plugins.theme`. Lendo o caminho dinamicamente,
-- o tema continua acompanhando o Omarchy e o nvim inicia sem erro.
local theme = vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")
if vim.fn.filereadable(theme) == 1 then
  return dofile(theme)
end
return {}
