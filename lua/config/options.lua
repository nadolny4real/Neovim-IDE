-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Mantém o código exatamente como foi escrito: nada de formatar ao salvar.
-- O LazyVim liga a formatação automática por padrão e, em C/C++, o clangd
-- aplica o clang-format no estilo LLVM a cada :w (o runner salva os buffers
-- antes de compilar). Isso reindenta de 4 para 2 espaços, muda o estilo das
-- chaves e quebra linhas longas em 80 colunas.
-- Para formatar um arquivo manualmente, use <leader>cf.
-- Para religar/desligar o formato automático em tempo de execução, use <leader>uf.
vim.g.autoformat = false
