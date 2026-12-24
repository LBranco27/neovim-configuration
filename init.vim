" Leader must be set before lazy.nvim loads
let mapleader = ' '
let maplocalleader = ' '

lua require('core.options')
lua require('core.plugins')
lua require('core.keymaps')
lua require('core.autocmds')
lua require('core.sessions')

" C-z scrolling
nnoremap <C-u> <C-u>zz
nnoremap <C-d> <C-d>zz

" Colors: {{{
augroup ColorschemePreferences
  autocmd!
  autocmd ColorScheme * highlight Normal     ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight SignColumn ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight WinBar     ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight WinBarNC   ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight Todo       ctermbg=NONE guibg=NONE
augroup END

set background=dark
silent! colorscheme gruvbox
" }}}
