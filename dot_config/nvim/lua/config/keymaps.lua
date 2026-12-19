-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- 这里只放个人习惯；LazyVim 已覆盖的（补全回车、quickfix <leader>xq、
-- grug-far <leader>sr、拼写 <leader>us 等）不用重复定义。
-- 与插件绑定的按键一律写在对应插件 spec 的 keys 里（懒加载入口与声明合一），
-- 不要在这里重复。
-- 例外：覆盖 LazyVim 默认 keymaps 的入口（如 <leader>ft）写在这里，本文件
-- 在 LazyVim keymaps 之后加载，直接覆盖即可。

local map = vim.keymap.set

-- ====== 翻译 ======
map({ "n", "x" }, "<leader>kd", function()
  require("config.translate").show()
end, { desc = "Translate word" })

-- ====== 内置多光标（Neovim 0.13）======
-- 原生按键：Q 开关光标、q= follow 模式、<C-L> 清除、gQ 恢复、zq{motion} 批量放置
-- <C-n> 延续 vim-visual-multi 时代的肌肉记忆，等价于强制添加一个光标
map("n", "<C-n>", "1Q", { remap = false, desc = "Multi-cursor: add cursor here" })
map("x", "<C-n>", "Q", { remap = false, desc = "Multi-cursor: cursor per line" })

-- ====== 浮动终端：居中悬浮，定位到当前文件所在目录 ======
-- 覆盖 LazyVim 默认的 <leader>ft（底部 + 项目根目录）
map("n", "<leader>ft", function()
  local buf = vim.api.nvim_get_current_buf()
  local file = vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) or ""
  local dir = file ~= "" and vim.fs.dirname(file) or ""
  Snacks.terminal(nil, {
    cwd = dir ~= "" and dir or LazyVim.root(),
    win = { position = "float", width = 0.8, height = 0.8, border = "rounded" },
  })
end, { desc = "Terminal (float, file dir)" })

-- ====== 主题切换（持久化：gruvbox → catppuccin → base46-gruvbox）======
map("n", "<leader>uC", function()
  require("config.theme").toggle()
end, { desc = "Toggle theme" })

-- ====== 折叠导航（nvim-ufo）======
map("n", "zv", "zMzvzz", { desc = "Close folds except current" })
map("n", "zj", "zcjzOzz", { desc = "Open next fold" })
map("n", "zk", "zckzOzz", { desc = "Open previous fold" })

-- ====== 细胞自动机 ======
map("n", "<leader>zr", "<cmd>CellularAutomaton make_it_rain<CR>", { desc = "Cellular: rain" })
map("n", "<leader>zg", "<cmd>CellularAutomaton game_of_life<CR>", { desc = "Cellular: game of life" })
map("n", "<leader>zs", "<cmd>CellularAutomaton scramble<CR>", { desc = "Cellular: scramble" })

-- ====== 终端模式窗口导航 ======
map("t", "<C-h>", "<cmd>wincmd h<CR>", { desc = "Terminal: left window" })
map("t", "<C-j>", "<cmd>wincmd j<CR>", { desc = "Terminal: lower window" })
map("t", "<C-k>", "<cmd>wincmd k<CR>", { desc = "Terminal: upper window" })
map("t", "<C-l>", "<cmd>wincmd l<CR>", { desc = "Terminal: right window" })
-- 用 <C-\><C-\> 退出终端模式（避免与 Zsh vi-mode 的 <Esc> 冲突）
map("t", "<C-\\><C-\\>", "<C-\\><C-n>", { desc = "Terminal: normal mode" })

-- ====== insert 模式自然停顿处分段 undo ======
map("i", ",", ",<c-g>u")
map("i", ".", ".<c-g>u")
map("i", ";", ";<c-g>u")
