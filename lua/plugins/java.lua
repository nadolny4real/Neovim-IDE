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
  -- Objetivo: experiência "IDE" (VSCode/IntelliJ) — autocomplete com contexto
  -- do projeto, diagnósticos, navegação, refactors, testes e debug.
  {
    "mfussenegger/nvim-jdtls",
    opts = function(_, opts)
      opts.root_dir = java_root

      -- Habilita recursos estendidos do cliente jdtls (resolve de completion,
      -- classFileContents, etc.) que deixam o autocomplete/navegação mais ricos.
      opts.jdtls = vim.tbl_deep_extend("force", opts.jdtls or {}, {
        init_options = {
          extendedClientCapabilities = (function()
            local ok, ext = pcall(require, "jdtls")
            if not ok then
              return {}
            end
            local caps = ext.extendedClientCapabilities or {}
            caps.resolveAdditionalTextEditsSupport = true
            caps.progressReportProvider = true
            return caps
          end)(),
        },
      })

      opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
        java = {
          autobuild = { enabled = true },
          maxConcurrentBuilds = 1,
          signatureHelp = { enabled = true, description = { enabled = true } },
          contentProvider = { preferred = "fernflower" }, -- decompila .class (go-to-definition em libs)
          saveActions = { organizeImports = false },
          completion = {
            enabled = true,
            guessMethodArguments = "auto",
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
              "org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*",
              "org.springframework.test.web.servlet.result.MockMvcResultMatchers.*",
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
            hashCodeEquals = { useJava7Objects = true },
            useBlocks = true,
          },
          configuration = {
            updateBuildConfiguration = "interactive",
            -- Detecta runtimes instalados (JAVA_HOME / Arch common paths).
            runtimes = (function()
              local runtimes = {}
              local seen = {}
              local function add(name, home)
                if home and home ~= "" and vim.uv.fs_stat(home) and not seen[home] then
                  seen[home] = true
                  table.insert(runtimes, { name = name, path = home })
                end
              end
              local jh = vim.env.JAVA_HOME
              if jh then
                add("JavaSE-21", jh)
                add("JavaSE-17", jh)
              end
              add("JavaSE-21", "/usr/lib/jvm/java-21-openjdk")
              add("JavaSE-17", "/usr/lib/jvm/java-17-openjdk")
              add("JavaSE-11", "/usr/lib/jvm/java-11-openjdk")
              return #runtimes > 0 and runtimes or nil
            end)(),
          },
          eclipse = { downloadSources = true },
          maven = { downloadSources = true, updateSnapshots = true },
          gradle = { enabled = true },
          implementationsCodeLens = { enabled = true },
          referencesCodeLens = { enabled = true },
          references = { includeDecompiledSources = true },
          inlayHints = {
            parameterNames = { enabled = "all" },
          },
          format = {
            enabled = true,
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
          pcall(jdtls.setup_dap, { hotcodereplace = "auto" })
          local jdtls_setup = require("jdtls.setup")
          pcall(jdtls_setup.add_commands)
        end
        -- Mapeamentos úteis de IDE (além dos do extra).
        local map = function(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, desc = desc })
        end
        local okj, jdtls2 = pcall(require, "jdtls")
        if okj then
          map("n", "<leader>co", jdtls2.organize_imports, "Organize Imports")
          map("n", "<leader>cv", jdtls2.extract_variable, "Extract Variable")
          map("n", "<leader>cc", jdtls2.extract_constant, "Extract Constant")
          map("v", "<leader>cv", function() jdtls2.extract_variable(true) end, "Extract Variable")
          map("v", "<leader>cc", function() jdtls2.extract_constant(true) end, "Extract Constant")
          map("v", "<leader>cm", function() jdtls2.extract_method(true) end, "Extract Method")
        end
      end

      -- Diagnósticos no estilo IDE (inline, claros).
      return opts
    end,
  },

  -- Diagnósticos estilo IDE (erros/warnings inline, como VSCode/IntelliJ).
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      opts.diagnostics = vim.tbl_deep_extend("force", opts.diagnostics or {}, {
        underline = true,
        update_in_insert = false,
        virtual_text = { spacing = 2, source = "if_many", prefix = "●" },
        severity_sort = true,
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "E",
            [vim.diagnostic.severity.WARN] = "W",
            [vim.diagnostic.severity.HINT] = "H",
            [vim.diagnostic.severity.INFO] = "I",
          },
        },
      })
      return opts
    end,
  },

  -- Formatação Java (google-java-format) via conform (mesmo fluxo do C/C++).
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters_by_ft = {
        java = { "google-java-format" },
      },
    },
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
