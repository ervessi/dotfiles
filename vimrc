" ~/.vimrc: for the Vim that ships with macOS (9.1). No plugins to download.
" Uses fzf, fd, ripgrep and bat from Homebrew for searching.
" Leader is Space. Press Space ? for a list of the shortcuts below.

unlet! skip_defaults_vim
source $VIMRUNTIME/defaults.vim

" --- Files ------------------------------------------------------------------
set encoding=utf-8
set hidden                      " switch files without saving first
set autoread                    " pick up changes made outside Vim
set nomodeline                  " don't let files change editor settings
for s:dir in ['undo', 'swap']
  call mkdir($HOME .. '/.vim/' .. s:dir, 'p', 0o700)
endfor
set undofile undodir=~/.vim/undo//    " undo still works after reopening a file
set directory=~/.vim/swap//           " keep swap files out of your projects

" --- Display ----------------------------------------------------------------
set number relativenumber
set cursorline
set signcolumn=number
set laststatus=2
set noshowmode
set shortmess+=Ic
set scrolloff=5 sidescrolloff=8
set linebreak breakindent       " wrap long lines between words
set list listchars=tab:›\ ,trail:·,nbsp:␣
set splitright splitbelow splitkeep=screen
set updatetime=300
set ttimeoutlen=10              " no delay after Esc
set belloff=all
if $COLORTERM =~# 'truecolor\|24bit'
  set termguicolors
endif
set background=dark
silent! colorscheme habamax

" Thin cursor while inserting, block otherwise.
let &t_SI = "\e[6 q"
let &t_SR = "\e[4 q"
let &t_EI = "\e[2 q"

" --- Editing ----------------------------------------------------------------
set expandtab shiftwidth=4 softtabstop=4 shiftround
set autoindent
set mouse=a
set ignorecase smartcase hlsearch incsearch
set diffopt+=vertical,linematch:60
set wildignorecase wildoptions=pum,fuzzy

" Bundled with Vim: gcc comments a line, .editorconfig support, % jumps between
" matching tags, yanked text flashes, search highlighting clears by itself.
packadd! comment
packadd! editorconfig
packadd! matchit
packadd! hlyank
packadd! nohlsearch

" --- Completion -------------------------------------------------------------
" Suggestions appear as you type, from open files and the language's keywords.
set complete=.,w,b,o
set completeopt=menuone,noselect,popup,fuzzy
set pumheight=12
if exists('+autocomplete')
  set autocomplete
endif
inoremap <expr> <Tab>   pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"

" Suggestions for : commands as well.
if exists('*wildtrigger')
  set wildmode=noselect:lastused,full
  cnoremap <expr> <Up>   wildmenumode() ? "\<C-e>\<Up>"   : "\<Up>"
  cnoremap <expr> <Down> wildmenumode() ? "\<C-e>\<Down>" : "\<Down>"
endif

" --- Status line ------------------------------------------------------------
function! s:UpdateBranch() abort
  let b:git_branch = ''
  if &buftype ==# '' && isdirectory(expand('%:p:h'))
    let l:out = systemlist('git -C ' .. shellescape(expand('%:p:h')) .. ' branch --show-current 2>/dev/null')
    let b:git_branch = empty(l:out) ? '' : ' (' .. l:out[0] .. ')'
  endif
endfunction
set statusline=\ %f%{get(b:,'git_branch','')}\ %m%r%=%{&filetype}\ \ %l:%c\ \ %p%%\ 

" --- Search with fzf and ripgrep --------------------------------------------
for s:dir in ['/opt/homebrew/opt/fzf', '/usr/local/opt/fzf']
  if isdirectory(s:dir)
    execute 'set runtimepath+=' .. s:dir
  endif
endfor
let g:fzf_layout = {'window': {'width': 0.9, 'height': 0.8}}

if executable('rg')
  set grepprg=rg\ --vimgrep\ --smart-case grepformat=%f:%l:%c:%m
endif

" The git repo that holds the current file, or the current folder.
function! s:Root() abort
  let l:dir = &buftype ==# '' && isdirectory(expand('%:p:h')) ? expand('%:p:h') : getcwd()
  let l:out = systemlist('git -C ' .. shellescape(l:dir) .. ' rev-parse --show-toplevel 2>/dev/null')
  return v:shell_error || empty(l:out) ? getcwd() : l:out[0]
endfunction

let s:preview = executable('bat') ? 'bat --color=always --style=numbers' : 'cat'

function! s:Files() abort
  let l:source = executable('fd') ? 'fd --type f --hidden --exclude .git' : 'find . -type f'
  call fzf#run(fzf#wrap({'source': l:source, 'dir': s:Root(),
        \ 'options': ['--prompt', 'Files> ', '--preview', s:preview .. ' {}']}))
endfunction

function! s:Recent() abort
  let l:files = filter(copy(v:oldfiles), 'filereadable(fnamemodify(v:val, ":p"))')
  call fzf#run(fzf#wrap({'source': map(l:files, 'fnamemodify(v:val, ":~")'),
        \ 'options': ['--prompt', 'Recent> ']}))
endfunction

function! s:Buffers() abort
  let l:names = map(getbufinfo({'buflisted': 1}), 'fnamemodify(v:val.name, ":~:.")')
  call fzf#run(fzf#wrap({'source': filter(l:names, 'v:val !=# ""'),
        \ 'options': ['--prompt', 'Open files> ']}))
endfunction

function! s:OpenMatch(root, line) abort
  let l:m = matchlist(a:line, '^\(.\{-}\):\(\d\+\):\(\d\+\):')
  if empty(l:m) | return | endif
  execute 'edit' fnameescape(a:root .. '/' .. l:m[1])
  call cursor(l:m[2], l:m[3])
  normal! zz
endfunction

function! s:Grep() abort
  let l:root = s:Root()
  let l:rg = '[ -n {q} ] && rg --column --line-number --no-heading --color=always --smart-case -- {q} || true'
  call fzf#run(fzf#wrap({'source': 'true', 'dir': l:root,
        \ 'sink': function('s:OpenMatch', [l:root]),
        \ 'options': ['--ansi', '--disabled', '--prompt', 'Search> ', '--delimiter', ':',
        \   '--bind', 'change:reload:' .. l:rg,
        \   '--preview', s:preview .. (executable('bat') ? ' --highlight-line {2} {1}' : ' {1}'),
        \   '--preview-window', '+{2}-/2']}))
endfunction

" Every use of the word under the cursor, in the quickfix list.
function! s:GrepWord() abort
  let l:word = expand('<cword>')
  if l:word ==# '' | return | endif
  execute 'silent grep! --fixed-strings --word-regexp --'
        \ escape(shellescape(l:word, 1), '|') escape(shellescape(s:Root(), 1), '|')
  redraw!
endfunction

" --- Git --------------------------------------------------------------------
" Who last changed this line.
function! s:Blame() abort
  let l:out = systemlist('git -C ' .. shellescape(expand('%:p:h')) .. ' log -1 --format="%h  %an, %ar%n%s" -s -L '
        \ .. line('.') .. ',' .. line('.') .. ':' .. shellescape(expand('%:t')) .. ' 2>/dev/null')
  call popup_atcursor(v:shell_error || empty(l:out) ? 'No history for this line' : l:out,
        \ {'padding': [0, 1, 0, 1], 'border': []})
endfunction

" Compare this file with the last commit. Close the left window when done.
function! s:DiffHead() abort
  let l:type = &filetype
  let l:old = systemlist('git -C ' .. shellescape(expand('%:p:h')) .. ' show HEAD:./' .. shellescape(expand('%:t')))
  if v:shell_error | echo 'Not in the last commit' | return | endif
  diffthis
  leftabove vnew
  call setline(1, l:old)
  setlocal buftype=nofile bufhidden=wipe noswapfile nomodifiable
  let &l:filetype = l:type
  diffthis
  autocmd BufWipeout <buffer> diffoff!
  wincmd p
endfunction

" --- Format -----------------------------------------------------------------
" Whether this file's folder, or one above it, contains a:name. Vim's findfile()
" isn't used because it runs any `command` that appears in a folder name.
function! s:InParents(name) abort
  let l:dir = expand('%:p:h')
  while !filereadable(l:dir .. '/' .. a:name)
    let l:parent = fnamemodify(l:dir, ':h')
    if l:parent ==# l:dir | return 0 | endif
    let l:dir = l:parent
  endwhile
  return 1
endfunction

function! s:Format() abort
  if &filetype ==# 'swift'
    let l:cmd = 'swift format --assume-filename ' .. shellescape(expand('%:p'))
    if !s:InParents('.swift-format')
      let l:cmd ..= ' --configuration ' .. shellescape('{"version":1,"indentation":{"spaces":4}}')
    endif
    let l:cmd ..= ' -'
  elseif &filetype ==# 'json'
    let l:cmd = 'jq --indent 2 .'
  else
    echo 'No formatter for this file type. gg=G re-indents the file.'
    return
  endif
  let l:err = tempname()
  let l:new = systemlist(l:cmd .. ' 2>' .. shellescape(l:err), getline(1, '$'))
  if v:shell_error || empty(l:new)
    echohl ErrorMsg | echo 'Not formatted: ' .. get(readfile(l:err), 0, 'unknown error') | echohl None
  elseif l:new !=# getline(1, '$')
    let l:view = winsaveview()
    call setline(1, l:new)
    silent! call deletebufline('%', len(l:new) + 1, '$')
    call winrestview(l:view)
  endif
  call delete(l:err)
endfunction

" --- Build ------------------------------------------------------------------
" Like :make, but shows only the errors and warnings, not the whole log.
function! s:Make() abort
  let l:cmd = expandcmd(&makeprg)
  silent! wall
  echo 'Running' l:cmd '...'
  redraw
  let l:out = systemlist(l:cmd .. ' 2>&1')
  let l:failed = v:shell_error
  call setqflist([], ' ', {'title': l:cmd, 'lines': l:out, 'efm': &errorformat})
  call filter(l:out, 'v:val !~# "^\\s*$"')
  cwindow
  redraw!
  if l:failed
    echohl ErrorMsg | echo 'Build failed.' get(l:out, -1, '')[: &columns - 20] | echohl None
  else
    echo 'Build succeeded.'
  endif
endfunction

" --- Shortcuts --------------------------------------------------------------
let mapleader = ' '
nnoremap <Space> <Nop>

let s:help = []
function! s:Map(key, rhs, about) abort
  execute 'nnoremap <silent> <leader>' .. a:key a:rhs
  call add(s:help, printf('Space %-3s %s', a:key, a:about))
endfunction

call s:Map('f', ':call <SID>Files()<CR>',    'find a file by name')
call s:Map('/', ':call <SID>Grep()<CR>',     'search text in the project')
call s:Map('*', ':call <SID>GrepWord()<CR>', 'list every use of the word under the cursor')
call s:Map('r', ':call <SID>Recent()<CR>',   'recent files')
call s:Map('b', ':call <SID>Buffers()<CR>',  'open files')
call s:Map('e', ':Lexplore<CR>',             'show or hide the file tree')
call s:Map('=', ':call <SID>Format()<CR>',   'format the file (Swift, JSON)')
call s:Map('m', ':call <SID>Make()<CR>',     'build, and list any errors')
call s:Map('gb', ':call <SID>Blame()<CR>',   'who last changed this line')
call s:Map('gd', ':call <SID>DiffHead()<CR>', 'compare with the last commit')
call s:Map('t', ':botright terminal ++rows=12<CR>', 'open a terminal below')
call s:Map('w', ':write<CR>',                'save')
call s:Map('q', ':quit<CR>',                 'close the window')
call s:Map('y', '"+y',                       'copy to the Mac clipboard (yy for a line)')
call s:Map('p', '"+p',                       'paste from the Mac clipboard')
call s:Map('?', ':call <SID>Help()<CR>',     'show this list')
nnoremap <leader>yy "+yy
xnoremap <leader>y "+y
xnoremap <leader>p "+p

let s:help += ['', 'gcc       comment or uncomment a line (gc on a selection)',
      \ ']q [q     next / previous search result or build error',
      \ ']b [b     next / previous open file',
      \ 'Ctrl-hjkl move between windows']
function! s:HelpKey(id, key) abort
  " Vim's internal events also arrive here, starting with these two bytes.
  if strpart(a:key, 0, 2) ==# "\x80\xfd"
    return 0
  endif
  call popup_close(a:id)
  return 1
endfunction
function! s:Help() abort
  call popup_create(s:help, {'title': ' Shortcuts (any key closes) ', 'border': [], 'padding': [1, 2, 1, 2],
        \ 'mapping': 0, 'filter': function('s:HelpKey')})
endfunction

nnoremap <silent> ]q :cnext<CR>zz
nnoremap <silent> [q :cprevious<CR>zz
nnoremap <silent> ]b :bnext<CR>
nnoremap <silent> [b :bprevious<CR>
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l
" Keep the selection after indenting.
xnoremap < <gv
xnoremap > >gv

" File tree
let g:netrw_banner = 0
let g:netrw_liststyle = 3
let g:netrw_winsize = 25
let g:netrw_dirhistmax = 0

" --- Automatic behaviour ----------------------------------------------------
augroup vimrc
  autocmd!
  autocmd FileType html,css,scss,javascript,javascriptreact,typescript,typescriptreact,json,yaml,ruby,sh,zsh,vim
        \ setlocal shiftwidth=2 softtabstop=2
  autocmd FileType go,make setlocal noexpandtab shiftwidth=0 softtabstop=0 tabstop=4
  autocmd FileType swift setlocal commentstring=//\ %s makeprg=NO_COLOR=1\ swift\ build
        \ errorformat=%f:%l:%c:\ %trror:\ %m,%f:%l:%c:\ %tarning:\ %m,%-G%.%#
  autocmd FileType markdown,text,gitcommit setlocal spell
  if exists('+autocomplete')
    autocmd FileType markdown,text,gitcommit setlocal noautocomplete
  endif
  if exists('*wildtrigger')
    " Stops at shell characters: completing `command` would run it before Enter
    " is pressed, and :! would search every program on the Mac.
    autocmd CmdlineChanged : if getcmdline() !~# '[!`$(){};|]' | call wildtrigger() | endif
  endif
  autocmd BufEnter,FocusGained,BufWritePost * call s:UpdateBranch()
  autocmd FocusGained,BufEnter * if mode() !=# 'c' && getcmdwintype() ==# '' | silent! checktime | endif
  autocmd QuickFixCmdPost grep cwindow
  " Don't leave copies of secrets or temporary files in ~/.vim.
  autocmd BufNewFile,BufReadPre .env*,*.pem,*.key,/tmp/*,/private/tmp/* setlocal noundofile noswapfile
augroup END
