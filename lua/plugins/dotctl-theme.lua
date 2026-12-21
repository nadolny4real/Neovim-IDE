-- O Neovim segue o tema publicado pelo dotctl (o mesmo do Hyprland/Waybar/kitty).
-- Fonte: ~/.config/hypr/current-theme (ou sway) com nord|gruvbox|catppuccin|solitude.
-- TFMA_NVIM_THEME força um colorscheme (ex.: catppuccin-mocha) sem mexer no resto.
local mapping = {
  catppuccin = "catppuccin-mocha",
  gruvbox = "gruvbox",
  nord = "nordfox",
  solitude = "ashen",
}

local theme_files = {
  vim.fn.expand("~/.config/hypr/current-theme"),
  vim.fn.expand("~/.config/sway/current-theme"),
}

local function read_theme()
  local override = vim.env.TFMA_NVIM_THEME
  if override and override ~= "" then
    return override
  end
  for _, path in ipairs(theme_files) do
    local file = io.open(path, "r")
    if file then
      local name = vim.trim(file:read("*l") or "")
      file:close()
      if mapping[name] then
        return mapping[name]
      end
    end
  end
  return "catppuccin-mocha"
end

local applied = read_theme()

local function sync_theme()
  local wanted = read_theme()
  if wanted == applied then
    return
  end
  applied = wanted
  -- Fora do contexto do autocmd: estes não são aninhados e o ColorSchemePre
  -- do lazy.nvim precisa rodar para carregar o plugin do colorscheme.
  vim.schedule(function()
    local ok, err = pcall(vim.cmd.colorscheme, wanted)
    if not ok then
      vim.notify("dotctl-theme: falha ao aplicar " .. wanted .. ": " .. tostring(err), vim.log.levels.WARN)
    end
  end)
end

return {
  {
    "LazyVim/LazyVim",
    opts = function(_, opts)
      opts.colorscheme = applied
      local group = vim.api.nvim_create_augroup("DotctlTheme", { clear = true })
      vim.api.nvim_create_autocmd({ "FocusGained", "VimResume" }, {
        group = group,
        callback = sync_theme,
      })
      vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "LazyReload",
        callback = function()
          -- Força reaplicar mesmo que o nome não tenha mudado.
          applied = nil
          vim.schedule(sync_theme)
        end,
      })
      return opts
    end,
  },
}
