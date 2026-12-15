-- Leader keys must be set before lazy.nvim loads
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

vim.opt.number = true
vim.opt.cursorline = true
vim.opt.wrap = false
vim.opt.signcolumn = "yes" -- always reserve the sign column so text never shifts

vim.keymap.set("n", "<leader>s", "<cmd>write<cr>", { desc = "Save file" })
-- Jumplist back/forward on the home-row-friendly g prefix (overrides built-in go / gi)
vim.keymap.set("n", "go", "<C-o>", { desc = "Jump back" })
vim.keymap.set("n", "gi", "<C-i>", { desc = "Jump forward" })

-- <Space>w is the window prefix, same as Ctrl-W (e.g. <Space>w v splits vertically)
vim.keymap.set("n", "<leader>w", "<C-w>", { desc = "Window" })

-- Toggle comments with Neovim's built-in gc operator
vim.keymap.set("n", "<leader>c", "gcc", { remap = true, desc = "Toggle comment line" })
vim.keymap.set("x", "<leader>c", "gc", { remap = true, desc = "Toggle comment selection" })

-- Backspace is a second prefix key with its own which-key menu
vim.keymap.set("n", "<BS>q", "<cmd>q!<cr>", { desc = "Quit window without saving" })
vim.keymap.set("n", "<BS>c", "<cmd>edit $MYVIMRC<cr>", { desc = "Open config" })
vim.keymap.set("n", "<BS>r", function()
  vim.cmd("source $MYVIMRC")
  vim.notify("Config reloaded")
end, { desc = "Reload config" })
vim.keymap.set("n", "<leader>Q", "<cmd>qa!<cr>", { desc = "Quit all without saving" })

-- Directory browser on fzf-lua: Enter on a dir descends into it, on a file opens it
function _G.browse_dir(dir)
  local entries = { "../" }
  local dirs, files = {}, {}
  for name, type in vim.fs.dir(dir) do
    if type == "directory" or (type == "link" and vim.fn.isdirectory(dir .. "/" .. name) == 1) then
      dirs[#dirs + 1] = name .. "/"
    else
      files[#files + 1] = name
    end
  end
  table.sort(dirs)
  table.sort(files)
  vim.list_extend(entries, dirs)
  vim.list_extend(entries, files)

  require("fzf-lua").fzf_exec(entries, {
    prompt = vim.fn.fnamemodify(dir, ":~") .. "/ > ",
    actions = {
      ["default"] = function(sel)
        if not sel or not sel[1] then return end
        local path = vim.uv.fs_realpath(dir .. "/" .. sel[1])
        if not path then return end
        if vim.fn.isdirectory(path) == 1 then
          _G.browse_dir(path)
        else
          vim.cmd.edit(vim.fn.fnameescape(path))
        end
      end,
    },
  })
end

vim.keymap.set("n", "<leader>d", function() require("fzf-lua").diagnostics_document() end, { desc = "Diagnostics picker (file)" })
vim.keymap.set("n", "<leader>D", function() require("fzf-lua").diagnostics_workspace() end, { desc = "Diagnostics picker (all files)" })
vim.keymap.set("n", "<leader>e", function()
  if not vim.diagnostic.open_float({ scope = "line", border = "rounded" }) then
    vim.notify("No diagnostics on this line")
  end
end, { desc = "Line diagnostics float" })

-- Always show the current line's diagnostics in a floating window once the cursor rests
vim.opt.updatetime = 250
vim.api.nvim_create_autocmd("CursorHold", {
  group = vim.api.nvim_create_augroup("auto_diag_float", { clear = true }),
  callback = function()
    vim.diagnostic.open_float(nil, { scope = "line", focus = false, border = "rounded" })
  end,
})

-- LSP: servers come from nvim-lspconfig; enable the ones installed on this machine
vim.lsp.enable({ "ts_ls", "rust_analyzer" })

-- Free the `gr` prefix so plain `gr` fires immediately (rename and code action live on <leader> instead)
for _, k in ipairs({ "grr", "gri", "grt", "grn", "gra", "grx" }) do
  pcall(vim.keymap.del, "n", k)
end
pcall(vim.keymap.del, "x", "gra")

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
    end
    map("gd", vim.lsp.buf.definition, "Go to definition")
    map("gD", vim.lsp.buf.declaration, "Go to declaration")
    map("gr", function() require("fzf-lua").lsp_references() end, "References (usages)")
    map("<leader>rn", vim.lsp.buf.rename, "Rename symbol")
    map("<leader>a", vim.lsp.buf.code_action, "Code action")
  end,
})

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local out = vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({ { "Failed to clone lazy.nvim:\n" .. out, "ErrorMsg" } }, true, {})
    return
  end
end
vim.opt.rtp:prepend(lazypath)

if vim.g.lazy_setup_done then return end
vim.g.lazy_setup_done = true

require("lazy").setup({
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      delay = function(ctx) return ctx.plugin and 0 or 400 end,
      spec = { { "<BS>", group = "config / quit" } },
    },
    keys = {
      {
        "<leader>?",
        function() require("which-key").show({ global = false }) end,
        desc = "Buffer Local Keymaps (which-key)",
      },
    },
  },
  {
    "kylechui/nvim-surround",
    version = "*",
    event = "VeryLazy",
    opts = {},
  },
  {
    "ibhagwan/fzf-lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = "FzfLua",
    opts = {},
    keys = {
      { "<leader>f", function() require("fzf-lua").files({ cwd = vim.fn.getcwd(-1, -1) }) end, desc = "Find files" },
      { "<leader><cr>", function() _G.browse_dir(vim.fn.getcwd(-1, -1)) end, desc = "Browse directories" },
    },
  },
  { "neovim/nvim-lspconfig" },
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "night",
      on_highlights = function(hl, _)
        hl.CursorLine = { bg = "#000000" }
      end,
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight")
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    event = "VeryLazy",
    opts = {
      options = {
        theme = "auto",
        globalstatus = true,
        section_separators = "",
        component_separators = "|",
      },
      sections = {
        lualine_c = { { "filename", path = 1 } },
        lualine_x = { { "filetype", icons_enabled = false } },
      },
    },
  },
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {},
  },
})
