-- Obsidian: notas em markdown no vault, sem app gráfico.
-- O caminho pode ser trocado em outra máquina/clone com TFMA_OBSIDIAN_VAULT.
local vault = vim.env.TFMA_OBSIDIAN_VAULT
if not vault or vault == "" then
  vault = "~/Anotacoes-com-Obsidian"
end
vault = vim.fn.expand(vault)

return {
  {
    "obsidian-nvim/obsidian.nvim",
    ft = { "markdown" },
    keys = {
      { "<leader>oo", "<cmd>ObsidianQuickSwitch<cr>", desc = "Obsidian: abrir nota" },
      { "<leader>os", "<cmd>ObsidianSearch<cr>", desc = "Obsidian: buscar notas" },
      { "<leader>ot", "<cmd>ObsidianToday<cr>", desc = "Obsidian: nota de hoje" },
      { "<leader>ol", "<cmd>ObsidianLink<cr>", desc = "Obsidian: inserir link" },
    },
    opts = {
      workspaces = {
        { name = "anotacoes", path = vault },
      },
      -- Sem callbacks externos: o vault é texto puro.
      ui = { check_callbacks = false },
    },
  },
}
