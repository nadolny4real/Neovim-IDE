-- Compilar e executar arquivos/projetos com um atalho só.
-- <F5> e <F6> abrem o resultado num terminal flutuante (snacks),
-- que permanece aberto depois que o programa termina.

-- Borda branca do terminal flutuante do runner. O grupo é recriado
-- após troca de tema para continuar branco independente do colorscheme.
local function set_runner_border_hl()
  vim.api.nvim_set_hl(0, "CodeRunnerBorder", { fg = "#ffffff" })
end
set_runner_border_hl()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_runner_border_hl })

-- O code_runner abre o terminal com Snacks.terminal.open(cmd, { auto_close = false }).
-- Envolvemos essa função para colocar a borda só nesse terminal, sem afetar
-- outros terminais do snacks (lazygit, etc.).
local function install_runner_border()
  local ok, snacks = pcall(require, "snacks.terminal")
  if not ok or snacks.__code_runner_border then
    return
  end

  local open = snacks.open
  snacks.open = function(cmd, opts)
    if opts and opts.auto_close == false then
      opts = vim.tbl_deep_extend("force", {
        win = {
          border = "rounded", -- troque por "single" para uma borda reta
          wo = { winhighlight = "FloatBorder:CodeRunnerBorder" },
        },
      }, opts)
    end
    return open(cmd, opts)
  end
  snacks.__code_runner_border = true
end

-- Salva todos os buffers antes de executar, para não compilar um
-- arquivo desatualizado (evita erros como "undefined reference to main").
local function save_all()
  vim.cmd("silent! wall")
end

local function run_smart()
  save_all()
  -- Projetos CMake usam o cmake-tools (build + run + debug).
  if vim.fs.root(0, { "CMakeLists.txt", "CMakePresets.json" }) then
    require("lazy").load({ plugins = { "cmake-tools.nvim" } })
    vim.cmd("CMakeRun")
    return
  end
  -- Projeto com Makefile: compila e executa.
  -- Se existir alvo "run", usa "make run"; senão compila e roda ./programa
  -- (padrão comum em trabalhos da faculdade, como este T3).
  local make_root = vim.fs.root(0, { "Makefile", "makefile", "GNUmakefile" })
  if make_root then
    local root = vim.fn.shellescape(make_root)
    local cmd = "cd " .. root
      .. " && make"
      .. " && if make -n run >/dev/null 2>&1; then make run;"
      .. " elif [ -x ./programa ]; then ./programa;"
      .. " else echo 'Build concluído (nenhum alvo run/./programa encontrado).'; fi"
    local ok, snacks = pcall(require, "snacks.terminal")
    if ok then
      snacks.open(cmd, { auto_close = false })
      return
    end
  end

  -- Projetos Java (Maven/Gradle): usa o wrapper quando existir.
  local mvn_root = vim.fs.root(0, { "mvnw", "pom.xml" })
  if mvn_root then
    local root = vim.fn.shellescape(mvn_root)
    local mvn = vim.fn.filereadable(mvn_root .. "/mvnw") == 1 and "./mvnw" or "mvn"
    local cmd = "cd " .. root .. " && " .. mvn .. " -q -DskipTests compile exec:java"
    local ok, snacks = pcall(require, "snacks.terminal")
    if ok then
      snacks.open(cmd, { auto_close = false })
      return
    end
  end
  local gradle_root = vim.fs.root(0, { "gradlew", "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" })
  if gradle_root then
    local root = vim.fn.shellescape(gradle_root)
    local gradle = vim.fn.filereadable(gradle_root .. "/gradlew") == 1 and "./gradlew" or "gradle"
    local cmd = "cd " .. root .. " && " .. gradle .. " run"
    local ok, snacks = pcall(require, "snacks.terminal")
    if ok then
      snacks.open(cmd, { auto_close = false })
      return
    end
  end
  -- Qualquer outro caso: detecta projeto (package.json, ...)
  -- ou simplesmente compila/executa o arquivo atual.
  require("code_runner").run_code()
end

local function run_file()
  save_all()
  require("code_runner").run_filetype()
end

local function run_code()
  save_all()
  require("code_runner").run_code()
end

local function run_project()
  save_all()
  require("code_runner").run_project()
end

return {
  {
    "CRAG666/code_runner.nvim",
    cmd = { "RunCode", "RunFile", "RunProject", "RunClose", "CRFiletype", "CRProjects" },
    keys = {
      { "<F5>", run_smart, desc = "Compilar/Executar (projeto ou arquivo)" },
      { "<F6>", run_file, desc = "Executar o arquivo atual" },
      { "<leader>rr", run_code, desc = "Executar (projeto ou arquivo)" },
      { "<leader>rf", run_file, desc = "Executar o arquivo atual" },
      { "<leader>rp", run_project, desc = "Executar o projeto" },
      { "<leader>rx", "<cmd>RunClose<cr>", desc = "Fechar o runner" },
    },
    opts = {
      mode = "snacks",
      focus = true,
      -- Também salva quando os comandos :RunFile/:RunCode forem usados direto.
      before_run_filetype = save_all,
      filetype = {
        sql = "echo 'Abra o DBUI (<leader>D) para executar SQL no banco conectado.'",
        c = "cd $dir && gcc $fileName -o $fileNameWithoutExt -Wall -Wextra -g -lm && ./$fileNameWithoutExt",
        cpp = "cd $dir && g++ $fileName -o $fileNameWithoutExt -Wall -Wextra -g -lm && ./$fileNameWithoutExt",
        python = "python3 -u",
        javascript = "node",
        typescript = "deno run",
        java = function()
          local root = vim.fs.root(0, { "mvnw", "pom.xml", "gradlew", "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" })
          if root then
            -- Projeto gerenciado: delega para o runner de projeto (Maven/Gradle).
            return "cd " .. vim.fn.shellescape(root) .. " && echo 'Projeto Java detectado: use <F5> (run projeto) ou :RunProject'"
          end
          return "cd $dir && javac $fileName && java $fileNameWithoutExt"
        end,
        sh = "bash",
        ruby = "ruby",
        rust = "cd $dir && rustc $fileName -o $fileNameWithoutExt && ./$fileNameWithoutExt",
      },
    },
    config = function(_, opts)
      require("code_runner").setup(opts)
      install_runner_border()
    end,
  },

  -- Nomes dos grupos no which-key
  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        { "<leader>r", group = "Executar" },
        { "<leader>m", group = "CMake" },
      },
    },
  },
}
