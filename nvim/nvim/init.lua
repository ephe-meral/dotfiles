-- Leader key: SPACE
--   1-99         go to buffer by number
--   b + b/m/n/s  buffers: search, recent files, new, scratch
--   g + b/d/h    git: blame, diff, open on GitHub
--   h/j/k/l      go to window left/down/up/right
--   p + p/g/w    find: file, text in files, open file under cursor
--   s + s/t      vertical split: same file, terminal
--   t + t        terminal
--   x + f/n      format file, toggle file tree
-- Tab completes words, ESC ESC leaves terminal mode, + and - resize windows
-- Built in: Q or Ctrl-click add cursors, Ctrl-L removes them, gcc comments a line
-- Plugins: update with :packupdate, then :w to accept. Versions are in nvim-pack-lock.json

if vim.fn.has("nvim-0.12") == 0 then
  error("This config needs nvim 0.12 or newer")
end

vim.g.mapleader = " "
vim.g.loaded_netrw = 1 -- the file tree replaces it
vim.g.loaded_netrwPlugin = 1

-- Options
vim.o.number = true
vim.o.mouse = "a"
vim.o.expandtab = true
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.shiftround = true
vim.o.splitright = true
vim.o.writebackup = false
vim.o.swapfile = false
vim.o.list = true
vim.opt.listchars = { tab = "  ", trail = "·" }
vim.opt.fillchars = { vert = "┃" }
vim.opt.complete:append("o") -- also complete from language servers
vim.opt.completeopt = { "menuone", "noselect", "popup" }

-- Colors, the theme only knows the 256 color palette
vim.o.termguicolors = false
vim.cmd.colorscheme("256_noir")
vim.cmd.highlight("WinSeparator ctermfg=DarkGray ctermbg=NONE cterm=NONE")

-- Plugins
vim.pack.add({
  "https://github.com/nvim-tree/nvim-tree.lua", -- file tree
  "https://github.com/ibhagwan/fzf-lua", -- search files and text
  "https://github.com/lewis6991/gitsigns.nvim", -- changed lines, blame, diff
  "https://github.com/tpope/vim-sleuth", -- detect indentation of existing files
})

local function map(keys, action, desc, mode)
  vim.keymap.set(mode or "n", keys, action, { silent = true, desc = desc })
end

-- File tree, without icons as they need a special font
local tree = require("nvim-tree.api")
require("nvim-tree").setup({
  hijack_directories = { enable = false }, -- handled below
  filesystem_watchers = { enable = false }, -- crashed nvim on macOS when deleting a big folder
  update_focused_file = { enable = true },
  filters = { custom = { "^\\.git$" } },
  renderer = {
    highlight_git = "name",
    icons = {
      show = { file = false, folder = false, git = false },
      glyphs = { folder = { arrow_closed = "▸", arrow_open = "▾" } },
    },
  },
  on_attach = function(buf)
    tree.map.on_attach.default(buf)
    vim.schedule(function() vim.wo[vim.fn.bufwinid(buf)].statusline = " files" end)
    -- "d" moves to the trash instead of deleting for good
    vim.keymap.set({ "n", "x" }, "d", tree.fs.trash, { buffer = buf })
    -- Open with a single click, but not when dragging the border
    vim.keymap.set("n", "<LeftRelease>", function()
      local pos = vim.fn.getmousepos()
      if pos.winid == vim.api.nvim_get_current_win() and pos.line > 0 and pos.wincol <= vim.fn.winwidth(0) then
        tree.node.open.edit()
      end
    end, { buffer = buf })
  end,
})
map("<leader>xn", tree.tree.toggle, "Toggle file tree")
-- Pick up changes made by other programs: every second, compare the change times
-- of the open folders, and only reload the tree if one of them is different
local last = ""
local function check_tree()
  if not tree.tree.is_visible() then return end
  local times = {}
  local function add(folder)
    local stat = vim.uv.fs_stat(folder.absolute_path)
    if stat then table.insert(times, folder.absolute_path .. stat.mtime.sec .. "." .. stat.mtime.nsec) end
    for _, node in ipairs(folder.nodes or {}) do
      if node.open then add(node) end
    end
  end
  add(tree.tree.get_nodes())
  local now = table.concat(times, "\n")
  if now ~= last then
    last = now
    tree.tree.reload()
  end
end
vim.uv.new_timer():start(1000, 1000, vim.schedule_wrap(check_tree))

-- Show the tree on start, except for single-purpose edits like commit messages
local stdin = false
vim.api.nvim_create_autocmd("StdinReadPre", { callback = function() stdin = true end })
vim.api.nvim_create_autocmd("VimEnter", {
  callback = function(ev)
    local skip = vim.bo[ev.buf].filetype:match("^git") or ev.file:match("/pass%.[^/]+/")
    if stdin or skip or vim.o.diff then return end
    if vim.fn.isdirectory(ev.file) == 1 then -- "nvim ." or another folder
      vim.cmd.cd(ev.file)
      vim.cmd("enew | bwipeout #")
      ev.file = ""
    end
    tree.tree.toggle({ focus = ev.file == "" })
  end,
})
-- Quit when the tree is the only window left
vim.api.nvim_create_autocmd("BufEnter", {
  nested = true,
  callback = function()
    if vim.bo.filetype == "NvimTree" and #vim.api.nvim_tabpage_list_wins(0) == 1 then vim.cmd("confirm quit") end
  end,
})

-- Passwords edited with "pass edit" must not end up in nvim's history files
vim.api.nvim_create_autocmd({ "BufNewFile", "BufReadPre" }, {
  pattern = "*/pass.*/*",
  callback = function()
    vim.o.shada = ""
    vim.bo.undofile = false
  end,
})

-- Search
local fzf = require("fzf-lua")
fzf.setup({ defaults = { file_icons = false, git_icons = false } })
map("<leader>pp", fzf.files, "Find file")
map("<leader>pg", fzf.live_grep, "Find text in files")
map("<leader>pw", "gF", "Open file under cursor, also file:line")
map("<leader>bb", fzf.buffers, "Find buffer")
map("<leader>bm", fzf.oldfiles, "Recent files")

-- Git
local git = require("gitsigns")
map("<leader>gb", git.blame, "Blame")
map("<leader>gd", git.diffthis, "Diff")
map("<leader>gh", function()
  vim.system({ "gh", "browse", vim.fn.expand("%:.") .. ":" .. vim.fn.line(".") })
end, "Open on GitHub")
vim.o.statusline = "%{get(b:, 'gitsigns_head', '')} " .. vim.o.statusline

-- Buffers
map("<leader>bn", vim.cmd.enew, "New buffer")
map("<leader>bs", function()
  vim.cmd("topleft vsplit")
  local buf = vim.fn.bufnr("^scratch$")
  if buf > 0 then return vim.cmd.buffer(buf) end
  vim.cmd("enew | setlocal buftype=nofile bufhidden=hide | file scratch")
end, "Scratch buffer")
for i = 1, 99 do
  map("<leader>" .. i, "<cmd>" .. i .. "b<cr>")
end

-- Windows and terminals
map("<leader>ss", vim.cmd.vsplit, "Split")
map("<leader>st", "<cmd>vsplit | terminal<cr>i", "Terminal in split")
map("<leader>tt", "<cmd>terminal<cr>i", "Terminal")
map("<esc><esc>", "<C-\\><C-n>", "Leave terminal mode", "t")
map("+", "<C-w>+", "Taller window")
map("-", "<C-w>-", "Smaller window")
for _, key in ipairs({ "h", "j", "k", "l" }) do
  map("<leader>" .. key, "<C-w>" .. key)
  map("<A-" .. key .. ">", "<C-w>" .. key) -- not on a Mac with a German keyboard
  map("<A-" .. key .. ">", "<C-\\><C-n><C-w>" .. key, nil, "t")
end

-- Tab completes after a word, otherwise indents
vim.keymap.set("i", "<Tab>", function()
  if vim.fn.pumvisible() == 1 then return "<C-n>" end
  local before = vim.api.nvim_get_current_line():sub(1, vim.fn.col(".") - 1)
  return before:match("[%w_]$") and "<C-n>" or "<Tab>"
end, { expr = true })
vim.keymap.set("i", "<S-Tab>", function()
  return vim.fn.pumvisible() == 1 and "<C-p>" or "<S-Tab>"
end, { expr = true })

-- Language servers: errors, go to definition (Ctrl-]), docs (K). Only used if installed
vim.lsp.config("ruff", { cmd = { "ruff", "server" }, filetypes = { "python" }, root_markers = { "pyproject.toml", ".git" } })
vim.lsp.config("clangd", { cmd = { "clangd" }, filetypes = { "c", "cpp" }, root_markers = { "compile_commands.json", ".git" } })
for _, server in ipairs({ "ruff", "clangd" }) do
  if vim.fn.executable(server) == 1 then vim.lsp.enable(server) end
end
vim.diagnostic.config({ virtual_text = true })
map("<leader>xf", vim.lsp.buf.format, "Format file")
