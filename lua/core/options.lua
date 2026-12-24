vim.opt.wrap = false
vim.opt.linebreak = true
vim.opt.breakindent = true
vim.opt.autoread = true
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
vim.g.doge_doc_standard_python = "google"
vim.g.doge_mapping = "<leader>cd"
vim.opt.guicursor = "n-v-c:block,i-ci-ve:ver25,r-cr-o:hor20,a:blinkwait500-blinkoff500-blinkon500-Cursor"
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.autoindent = true
vim.opt.hlsearch = false
vim.opt.incsearch = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.updatetime = 250
vim.opt.laststatus = 2
vim.opt.showmode = false
vim.opt.colorcolumn = "80"
vim.opt.signcolumn = "yes"
vim.opt.title = true
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true

local undo_dir = vim.fn.stdpath("state") .. "/undo"
vim.opt.undodir = undo_dir
vim.fn.mkdir(undo_dir, "p")
vim.opt.undofile = true

vim.opt.termguicolors = true
vim.cmd.filetype("indent plugin on")
