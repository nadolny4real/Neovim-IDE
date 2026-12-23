-- IDE Java: complementa o extra lazyvim.plugins.extras.lang.java.
-- O extra já configura jdtls (nvim-jdtls), treesitter, DAP (java-debug-adapter)
-- e testes (java-test). Aqui deixamos o projeto "pronto de fábrica":
-- ferramentas instaladas via Mason, root_dir amplo, e ajustes do jdtls para
-- autocomplete/diagnósticos com contexto real do projeto.

local jdtls_filetypes = { "java" }

local root_markers = {
  -- Maven / Gradle (wrappers primeiro: indicam a raiz real do projeto)
  "mvnw",
  "gradlew",
  "pom.xml",
  "build.gradle",
  "build.gradle.kts",
  "settings.gradle",
  "settings.gradle.kts",
  -- Multi-módulo / Eclipse / projeto solto
  ".git",
}

local function java_root(fname)
  local root = vim.fs.root(fname, root_markers)
  if root and root ~= "" then
    return root
  end
  -- Fallback: arquivo Java isolado (sem projeto) ainda ganha LSP básico.
  return vim.fs.dirname(fname)
end

return {
  -- Garante as ferramentas Java e utilitários no Mason.
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, {
        "jdtls",
        "java-debug-adapter",
        "java-test",
        "google-java-format",
        "stylua",
        "shfmt",
        "shellcheck",
      })
    end,
  },

  -- Parser de árvores para Java e formatos comuns de projetos Java.
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, {
        "java",
        "xml",
        "groovy",
        "sql",
        "properties",
        "json",
        "yaml",
        "markdown",
        "markdown_inline",
      })
    end,
  },

  -- Ajustes do jdtls: raiz do projeto, imports, completion e code lenses.
  {
    "mfussenegger/nvim-jdtls",
    opts = function(_, opts)
      opts.root_dir = java_root

      opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
        java = {
          signatureHelp = { enabled = true },
          contentProvider = { preferred = "fernflower" },
          completion = {
            favoriteStaticMembers = {
              "org.junit.Assert.*",
              "org.junit.Assume.*",
              "org.junit.jupiter.api.Assertions.*",
              "org.junit.jupiter.api.Assumptions.*",
              "org.junit.jupiter.api.DynamicContainer.*",
              "org.junit.jupiter.api.DynamicTest.*",
              "org.mockito.Mockito.*",
              "org.mockito.ArgumentMatchers.*",
              "org.mockito.Answers.*",
            },
            filteredTypes = {
              "com.sun.*",
              "io.micrometer.shaded.*",
              "java.awt.*",
              "jdk.*",
              "sun.*",
            },
            importOrder = { "java", "javax", "jakarta", "org", "com", "" },
          },
          sources = {
            organizeImports = {
              starThreshold = 9999,
              staticStarThreshold = 9999,
            },
          },
          codeGeneration = {
            toString = {
              template = "${object.className}{${member.name()}=${member.value}, ${otherMembers}}",
            },
            useBlocks = true,
          },
          configuration = {
            updateBuildConfiguration = "interactive",
          },
          eclipse = { downloadSources = true },
          maven = { downloadSources = true },
          referencesCodeLens = { enabled = true },
          implementationsCodeLens = { enabled = true },
          inlayHints = {
            parameterNames = { enabled = "all" },
          },
        },
      })

      -- Garante code actions de refatoração extra no attach.
      local on_attach = opts.on_attach
      opts.on_attach = function(args)
        if on_attach then
          on_attach(args)
        end
        local ok, jdtls = pcall(require, "jdtls")
        if ok then
          jdtls.setup_dap({ hotcodereplace = "auto" })
          local jdtls_setup = require("jdtls.setup")
          pcall(jdtls_setup.add_commands)
        end
      end

      return opts
    end,
  },

  -- Facilita abrir projetos Java: detecta raiz também pelo rooter global.
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        jdtls = {},
      },
      setup = {
        jdtls = function()
          return true -- nvim-jdtls assume o attach (feito pelo extra)
        end,
      },
    },
  },
}
