-- SQLite / bancos de dados dentro do Neovim (estilo cliente SQL de IDE).
-- :DBUI abre o gerenciador (adicionar conexão SQLite: sqlite:/caminho/para/arquivo.db).
-- Autocomplete SQL aparece em buffers .sql e em buffers do DBUI.

return {
  {
    "kristijanhusak/vim-dadbod-ui",
    dependencies = {
      { "tpope/vim-dadbod", lazy = true },
      {
        "kristijanhusak/vim-dadbod-completion",
        ft = { "sql", "mysql", "plsql" },
        lazy = true,
      },
    },
    cmd = { "DBUI", "DBUIToggle", "DBUIAddConnection", "DBUIFindBuffer" },
    keys = {
      { "<leader>D", "<cmd>DBUIToggle<cr>", desc = "Database (DBUI)" },
    },
    init = function()
      vim.g.db_ui_use_nerd_fonts = 1
      vim.g.db_ui_save_location = vim.fn.stdpath("data") .. "/db_ui"
      vim.g.db_ui_execute_on_save = 0
    end,
  },

  -- Registra a fonte de autocomplete do dadbod no blink.cmp (usado pelo LazyVim).
  {
    "saghen/blink.cmp",
    optional = true,
    opts = {
      sources = {
        per_filetype = {
          sql = { inherit_defaults = true, "dadbod" },
          mysql = { inherit_defaults = true, "dadbod" },
          plsql = { inherit_defaults = true, "dadbod" },
        },
        providers = {
          dadbod = { name = "Dadbod", module = "vim_dadbod_completion.blink", score_offset = 85 },
        },
      },
    },
  },

  -- Ícone/grupo no which-key
  {
    "folke/which-key.nvim",
    optional = true,
    opts = {
      spec = {
        { "<leader>D", group = "Database" },
      },
    },
  },
}
