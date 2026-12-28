-- Leader key: SPACE
--   1-99         go to buffer by number
--   b + b/m/n/s  buffers: search, recent files, new, scratch
--   g + b/d/h    git: blame, diff, open on GitHub
--   h/j/k/l      go to window left/down/up/right
--   p + p/g/w    find: file, text in files, open file under cursor
--   s + s/t      vertical split: same file, terminal
--   t + t        terminal
--   x + d/f/m/n  compare with disk, format file, formatted markdown, file tree
-- Tab completes words, ESC ESC leaves terminal mode, + and - resize windows
-- Built in: Q or Ctrl-click add cursors, Ctrl-L removes them, gcc comments a line
-- Plugins: update with :packupdate, then :w to accept. Versions are in nvim-pack-lock.json

if vim.fn.has("nvim-0.12") == 0 then
  error("This config needs nvim 0.12 or newer")
end

vim.g.mapleader = " "
vim.g.loaded_netrw = 1 -- the file tree replaces nvim's own folder browsers
vim.g.loaded_netrwPlugin = 1
vim.g.loaded_nvim_dir_plugin = true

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
vim.opt.fillchars = { vert = "│", eob = " " } -- no ~ after the end of a file
vim.opt.complete:append("o") -- also complete from language servers
vim.opt.completeopt = { "menuone", "noselect", "popup" }

-- Colors, the theme only knows the 256 color palette
vim.o.termguicolors = false
vim.cmd.colorscheme("256_noir")
vim.cmd.highlight("WinSeparator ctermfg=238 ctermbg=NONE cterm=NONE")

-- One quiet status line for all windows, only the mode has a color
vim.o.laststatus = 3
vim.o.showmode = false
vim.cmd.highlight("StatusLine ctermfg=250 ctermbg=235 cterm=NONE")
local modes = {
  n = { "NORMAL", 110 }, i = { "INSERT", 150 }, v = { "VISUAL", 180 }, V = { "V-LINE", 180 }, ["\22"] = { "V-BLOCK", 180 },
  s = { "SELECT", 180 }, R = { "REPLACE", 174 }, c = { "COMMAND", 250 }, t = { "TERMINAL", 150 },
}
function _G.status_line()
  local name, color = unpack(modes[vim.fn.mode()] or modes.n)
  vim.api.nvim_set_hl(0, "StatusMode", { ctermfg = color, ctermbg = 235, cterm = { bold = true } })
  local file = vim.bo.filetype == "NvimTree" and "files" or "%{get(b:, 'gitsigns_head', '')}  %f %m%r %{get(b:, 'disk', '')}"
  return "%#StatusMode# " .. name .. " %* " .. file .. "%=" .. vim.diagnostic.status() .. "  %l:%c  %P "
end
vim.o.statusline = "%{%v:lua.status_line()%}"

-- Plugins
vim.g.rainbow_active = 1
vim.g.rainbow_conf = { ctermfgs = { "red", "green", "blue" } }
vim.pack.add({
  "https://github.com/nvim-tree/nvim-tree.lua", -- file tree
  "https://github.com/ibhagwan/fzf-lua", -- search files and text
  "https://github.com/lewis6991/gitsigns.nvim", -- changed lines, blame, diff
  "https://github.com/tpope/vim-sleuth", -- detect indentation of existing files
  "https://github.com/luochen1990/rainbow", -- colored brackets
  "https://github.com/MeanderingProgrammer/render-markdown.nvim", -- formatted markdown
})

local function map(keys, action, desc, mode)
  vim.keymap.set(mode or "n", keys, action, { silent = true, desc = desc })
end

-- Colored brackets need the classic highlighting, which nvim replaces for Lua
vim.api.nvim_create_autocmd("FileType", { pattern = "lua", callback = function() vim.treesitter.stop() end })

-- Markdown is shown formatted, except for the line with the cursor and while typing.
-- SPACE x m switches between that and the plain text. No icons that need a special font
for level, style in ipairs({
  { ctermfg = 231, bold = true, underline = true }, { ctermfg = 231, bold = true }, { ctermfg = 180, bold = true },
  { ctermfg = 180 }, { ctermfg = 245, bold = true }, { ctermfg = 245 },
}) do
  vim.api.nvim_set_hl(0, "@markup.heading." .. level .. ".markdown", style)
end
for name, style in pairs({
  Code = { ctermbg = 235 }, CodeInline = { ctermfg = 180, ctermbg = 235 }, Quote = { ctermfg = 245 },
  Bullet = { ctermfg = 110 }, Unchecked = { ctermfg = 245 }, Checked = { ctermfg = 150 }, Todo = { ctermfg = 180 },
  TableHead = { ctermfg = 240 }, TableRow = { ctermfg = 240 }, Dash = { ctermfg = 240 },
  Info = { ctermfg = 110 }, Hint = { ctermfg = 110 }, Success = { ctermfg = 150 }, Warn = { ctermfg = 180 }, Error = { ctermfg = 174 },
}) do
  vim.api.nvim_set_hl(0, "RenderMarkdown" .. name, style)
end
require("render-markdown").setup({
  heading = { icons = { "" }, position = "inline", backgrounds = {} },
  code = { language = false, border = "thick" },
  checkbox = {
    unchecked = { icon = "☐ " },
    checked = { icon = "✔ " },
    custom = { todo = { rendered = "◐ " } },
  },
  callout = { -- as long as "[!WARNING]", so that it is covered completely
    note = { rendered = "Note      " }, tip = { rendered = "Tip       " }, important = { rendered = "Important   " },
    warning = { rendered = "Warning   " }, caution = { rendered = "Caution   " },
  },
  link = { enabled = false },
  sign = { enabled = false },
})
map("<leader>xm", "<cmd>RenderMarkdown toggle<cr>", "Toggle formatted markdown")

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
-- Quit when the tree is the only window left. If something is unsaved, nvim asks,
-- and "Cancel" shows the unsaved text
vim.api.nvim_create_autocmd("BufEnter", {
  callback = vim.schedule_wrap(function()
    if vim.bo.filetype ~= "NvimTree" or #vim.api.nvim_tabpage_list_wins(0) > 1 then return end
    pcall(vim.cmd, "confirm quit")
  end),
})

-- Files changed by other programs reload by themselves, "u" brings the old text back.
-- With unsaved edits in the same file nothing is reloaded or asked, the status line
-- says "changed on disk" instead. Then: SPACE x d compares, :e! takes the version on disk
vim.api.nvim_create_autocmd("FileChangedShell", {
  callback = function(ev)
    vim.v.fcs_choice = ""
    vim.b[ev.buf].disk = vim.v.fcs_reason == "deleted" and "deleted on disk" or "changed on disk"
    vim.cmd.redrawstatus()
  end,
})
vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, { callback = function(ev) vim.b[ev.buf].disk = nil end })
vim.uv.new_timer():start(1000, 1000, vim.schedule_wrap(function()
  if vim.fn.mode() ~= "c" and vim.fn.getcmdwintype() == "" then vim.cmd("silent! checktime") end
end))
map("<leader>xd", function()
  local file, filetype = vim.fn.expand("%:p"), vim.bo.filetype
  vim.cmd("diffthis | vertical new | setlocal buftype=nofile bufhidden=wipe noswapfile")
  vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.fn.readfile(file))
  vim.bo.filetype = filetype
  vim.bo.modifiable = false
  vim.cmd("diffthis | wincmd p")
end, "Compare with the version on disk")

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

-- Language servers, used if installed: "uv tool install ty" and "uv tool install ruff"
--   gd or right click  go to definition, Ctrl-O goes back
--   K                  show documentation
--   grr / grn / gra    find uses / rename everywhere / quick fixes
local python_root = { "pyproject.toml", "ty.toml", ".venv", ".git" }
vim.lsp.config("ty", { cmd = { "ty", "server" }, filetypes = { "python" }, root_markers = python_root })
vim.lsp.config("ruff", { cmd = { "ruff", "server" }, filetypes = { "python" }, root_markers = python_root })
vim.lsp.config("clangd", { cmd = { "clangd" }, filetypes = { "c", "cpp" }, root_markers = { "compile_commands.json", ".git" } })
for _, server in ipairs({ "ty", "ruff", "clangd" }) do
  if vim.fn.executable(server) == 1 then vim.lsp.enable(server) end
end
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf, desc = "Go to definition" })
    -- Suggest while typing, for example after a dot
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})
vim.diagnostic.config({ virtual_text = true })
map("<leader>xf", vim.lsp.buf.format, "Format file")
