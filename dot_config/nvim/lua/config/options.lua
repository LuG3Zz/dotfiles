-- Options are automatically loaded before lazy.nvim startup
-- Default options: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua

-- ====== 个人偏好（LazyVim 默认之外的增量）======

-- y/p 直接读写系统剪贴板（Wayland 走 wl-copy）
vim.opt.clipboard = "unnamedplus"

-- 中文编码自动检测
-- 0.13 起 vim.opt 支持表赋值，列表类选项直接写成表
vim.opt.fileencodings = { "utf-8", "gbk", "gb2312", "gb18030", "big5", "latin1" }

-- 键序列超时（which-key 弹出与映射等待的平衡；500 太钝，300 更跟手）
vim.opt.timeoutlen = 300
vim.opt.updatetime = 300

-- 滚动上下文
vim.opt.scrolloff = 10
vim.opt.sidescrolloff = 8

-- 可视块可移出文本末尾
vim.opt.virtualedit = "block"

-- 破折号视为单词一部分
vim.opt.iskeyword:append("-")
-- gf 可搜索整个项目
vim.opt.path:append("**")

-- 大文件截断语法高亮
vim.opt.synmaxcol = 300

-- 折叠交给 nvim-ufo（默认全展开）
vim.opt.foldlevel = 99

-- matchparen 的默认等待偏长，退格/输入时会有可感知停顿，10ms 足够
vim.g.matchparen_timeout = 10
vim.g.matchparen_insert_timeout = 10
