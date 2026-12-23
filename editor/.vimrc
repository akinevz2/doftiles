" .vimrc — the editor keymap, ported from the VSCode-vim keybindings
" (deployed as the dots `editor` stow package; ~/.config/nvim/init.lua
" forwards here when nvim replaces vim).
"
" The two load-bearing muscle-memory binds from Code/User/keybindings.json:
"   1. ESCAPE SAVES — their ctrl+s (insert -> <Esc>:w) habit distilled to
"      the muscle memory "leaving command mode saves": in NORMAL mode
"      escape runs :update (writes ONLY when modified — never clobbers,
"      never rewrites unchanged buffers)
"   2. ctrl+a = shift-A — append at end-of-line, enter insert (vscode
"      muscle memory; vim's count-increment semantics are given up)

" ────────────────────────── sane base ──────────────────────────
set nocompatible
filetype plugin indent on
syntax on
set background=dark
set encoding=utf-8
set ruler
set hidden                  " buffer nav without the :enforce-write dance
set splitright
set scrolloff=3
set showcmd
set wildmenu

" ────────────────────────── save / exit ──────────────────────────
" normal-mode escape saves (the #1 habit). Visual mode keeps native
" escape (nnoremap touches normal mode only).
nnoremap <silent> <Esc> :silent! update<CR>
" insert-mode ctrl+s: the original vscode bind (Esc, then :w)
inoremap <silent> <C-s> <Esc>:silent! update<CR>
" normal-mode ctrl+s too (identical to escape-save, for direct pressing)
nnoremap <silent> <C-s> :silent! update<CR>
" :q on a modified buffer still warns (the safety is unchanged)

" ────────────────────────── ctrl+a = shift-A ──────────────────────────
" append at EOL in insert mode; the vim count-increment is remapped away
nnoremap <C-a> A
xnoremap <C-a> A        " visual: append after every selected line's end

" ────────────────────────── buffers (ctrl+j / ctrl+k) ──────────────────
" vscode: previous/next editor in group
nnoremap <C-j> :bprevious<CR>
nnoremap <C-k> :bnext<CR>
" close buffer: <leader>w (the vscode ctrl+w close lives here — ctrl+w
" keeps the native window-mode prefix in vim)
nnoremap <leader>w :bdelete<CR>

" ────────────────────────── quick open / explorer ──────────────────────
" vscode ctrl+o (quick open) + ctrl+g (file explorer), leader-spelled —
" vim's native ctrl+o (jumplist backward) keeps its own job.
nnoremap <leader>o :find *
nnoremap <leader>g :Explore<CR>
" terminal toggle (vscode ctrl+' / ctrl+b): leader-t
nnoremap <leader>t :split +terminal<CR>
tnoremap <Esc> <C-\><C-n>   " escape leaves terminal mode first

" ────────────────────────── search/comment ──────────────────────────
" vscode ctrl+/ comment toggle: gcc if nvim's native comment op exists
" (nvim >= 0.10), else a commentstring-driven line toggle for vim
if has('nvim-0.10')
    nmap <silent> <C-_> gcc
    xmap <silent> <C-_> gc
else
    function! s:ToggleComment() abort
        let l:raw = &l:commentstring
        if empty(l:raw) | return | endif
        let l:pre = trim(split(l:raw, '%s')[0])
        if empty(l:pre) | return | endif
        let l:esc = escape(l:pre, '\/.*~[]^$')
        if getline('.') =~# '^\s*\V' . l:esc
            execute 's/\V' . l:esc . ' //'
        else
            execute 's/^\(\s*\)/\1' . l:esc . ' /'
        endif
    endfunction
    nnoremap <silent> <C-_> :call <SID>ToggleComment()<CR>
endif

" ────────────────────────── lists/scroll (native) ──────────────────────
" ctrl+y / ctrl+e scroll — native in vim, no maps (vscode mirrored the
" vim defaults here too)
