" #############################################################################
" #																PLUGINS																			#
" #############################################################################
call plug#begin('~/.config/nvim/plugins')

" Dependencies for other plugins
Plug 'nvim-lua/plenary.nvim' " required by nvim-telescope
"""""""""""""""""""""""""""""""""""""""""

" Surroundings, to add verbs to delete/change/... surroundings
Plug 'tpope/vim-surround'

" Advanced repeat, to be able to repeat plugins action with .
Plug 'tpope/vim-repeat'

" vim-fugitive, providing git integration
Plug 'tpope/vim-fugitive'

" vim-sleuth, smart indenting depending on state of currentfile
Plug 'tpope/vim-sleuth'
" indent-blankline.nvim, for indentation guide lines
Plug 'lukas-reineke/indent-blankline.nvim'
" mini.indentscope, because indent-blankline cannot show current indent block (shows local vars scope instead)
Plug 'echasnovski/mini.indentscope'


Plug 'romus204/tree-sitter-manager.nvim'

" Terraform plugins, somehow syntax highlighting wasn't good with treesitter alone
Plug 'hashivim/vim-terraform'

" vim-tmux-navigator, navigate vim and tmux panes with the same bindings (ctrl+direction)
Plug 'christoomey/vim-tmux-navigator'

" nvim-tree, replacing netrw for sweet sweet file navigation in a pane
Plug 'nvim-tree/nvim-web-devicons' " optional, for file icons
Plug 'nvim-tree/nvim-tree.lua'

" bufferline, for a nice looking tab line
Plug 'akinsho/bufferline.nvim', { 'tag': '*' }

" lualine, for a nice looking statusline
Plug 'nvim-lualine/lualine.nvim'

" coc-nvim, basically turning vim into an IDE with language servers, linting etc
Plug 'neoclide/coc.nvim', {'branch': 'release'}

" ansible-vim, for better syntax highlighting in ansible files
Plug 'pearofducks/ansible-vim'

" nvim-telescope: fuzzy find in various list (files, tags, commands...)
" Plug 'nvim-telesc ope/telescope.nvim', { 'tag': '0.1.0' }
Plug 'nvim-telescope/telescope.nvim', { 'branch': 'master' }

" telescope-coc: integrate coc lists in telescope, so you can fuzzy search in symbols, commands etc
Plug 'fannheyward/telescope-coc.nvim'

" Built fzf to improve performance in telescope
Plug 'nvim-telescope/telescope-fzf-native.nvim', { 'do': 'cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release && cmake --install build --prefix build' }

" Autosave with a hook: only autosave git committed files
Plug '907th/vim-auto-save'
Plug 'zigius/vim-auto-save-git-hook'

" gc/gb actions to line-comment/block-comment stuff
Plug 'numToStr/Comment.nvim'

" Test wrapper, to run tests in various language with vim commands
Plug 'vim-test/vim-test'

" Vimux, opening a tmux pane from vim to run commands, instead of the defautl :term
Plug 'preservim/vimux'

" nvim-dap, interactive debugger inside nvim
Plug 'mfussenegger/nvim-dap'
" nvim-dap-virtual-text, the variables' values written at the end of their lines while debugging
Plug 'theHamsta/nvim-dap-virtual-text'
" nvim-dap-go, uses Treesitter to be able to debug nearest go test
Plug 'leoluz/nvim-dap-go'
" nvim-dap-vscode-js, nodejs debugger adapter
Plug 'mxsdev/nvim-dap-vscode-js'

" nightfly color theme
Plug 'bluz71/vim-nightfly-colors', { 'as': 'nightfly' }

" Catppuccin zenful themes
Plug 'catppuccin/nvim', { 'as': 'catppuccin' }

" Nightfox themes
Plug 'EdenEast/nightfox.nvim'

call plug#end()

" #############################################################################
" #													GENERAL SETTINGS																	#
" #############################################################################

set termguicolors
" colorscheme nightfly
" colorscheme catppuccin-mocha " catppuccin-latte, catppuccin-frappe, catppuccin-macchiato, catppuccin-mocha
colorscheme nightfox

" Enable spell check for Markdown files, in English and French
augroup markdown_spell
  autocmd!
  autocmd FileType markdown setlocal spell spelllang=en,fr
augroup END

" Set python to system bin explicitly to avoid asdf meddling with nvim
let g:python3_host_prog = '/usr/bin/python3'
let g:python_host_prog = '/usr/bin/python'

" Alias command to source vimrc again
lua << EOF
function _G.ReloadConfig()
  for name,_ in pairs(package.loaded) do
    if name:match('^user') and not name:match('nvim-tree') then
      package.loaded[name] = nil
    end
  end

  vim.cmd("source "..vim.env.MYVIMRC)
  vim.notify("Nvim configuration reloaded!", vim.log.levels.INFO)
end
EOF
command Config :edit ~/.config/nvim/init.vim
command Resource :lua ReloadConfig()
command Rs :Resource

" Floating windows not having this horrible magenta background by default
:hi NormalFloat ctermbg=black

" Errors in Coc Diagnostics not having this horrible gray on red 
:hi ErrorMsg ctermfg=black

" Simple status line
set statusline=%<%f\ %h%m%r%=%-14.(%l,%c%V%)\ %P

" Remap Leader to space key
let mapleader = " "

" Hybrid line numbers
set number
set relativenumber
nnoremap <leader>n :set relativenumber!<CR>

" \ disables the previous search
nnoremap <silent> \ :nohlsearch<CR>

" ###################################### quickfix  list
nnoremap <leader>qo :copen<CR>
nnoremap <leader>qn :cnext<CR>
nnoremap <leader>qp :cprevious<CR>

" ###################################### Splits 
" Ctrl+T open current split in new tab
nnoremap <C-T> <C-W>T
" Ctrl+S saves current split
nnoremap <C-S> :w<CR>
" Ctrl+Q closes current split
nnoremap <C-Q> :q<CR>

" ###################################### Build shortcuts 
" Call make run (the current file, or the project) with leader r
nnoremap <leader>r :VimuxInterruptRunner<CR> :lua MakeTarget("run")<CR>
" Call make test (the current file's tests, or all of them) with leader t
nnoremap <leader>t :VimuxInterruptRunner<CR> :lua MakeTarget("test")<CR>
" Rerun last command with leader p
nnoremap <leader>p :VimuxInterruptRunner<CR> :VimuxRunLastCommand<CR>
lua << EOF
-- Runs `make <target>` with the nearest Makefile up from the current file, passing
-- FILE (the current file's name without extension) and FILEPATH (its path from the Makefile's folder).
-- Each Makefile uses whichever it needs, or none.
function _G.MakeTarget(target)
  local fullpath = vim.fn.expand("%:p")
  local file = vim.fn.expand("%:t:r")
  local path = vim.fn.expand("%:p:h")

  while path ~= "/" do
    if vim.fn.filereadable(path .. "/Makefile") == 1 then
      local filepath = string.sub(fullpath, #path + 2)
      vim.fn.VimuxRunCommand("make -C " .. vim.fn.shellescape(path) .. " " .. target
        .. " FILE=" .. vim.fn.shellescape(file)
        .. " FILEPATH=" .. vim.fn.shellescape(filepath))
      return
    end
    path = vim.fn.fnamemodify(path, ":h")
  end
  print("No Makefile found")
end
EOF

" ###################################### lualine (nice looking statusline)

" We'll show the status only if there's something going on, other than that
" We're not interested, diagnostics are already in lualine
function! CocStatus() 
    let l:cocstat = coc#status()
    if stridx(l:cocstat, "%") >= 0 || stridx(l:cocstat, "starting") >= 0 
        return l:cocstat
    endif
    return ""
endfunction

function! CocCurrentFunction()
    return get(b:, 'coc_current_function', '')
endfunction

lua require('init-lualine')

" ###################################### nvim-tree (file browser)
" Alt+1 opens file side pane and focuses it
noremap <M-1> :NvimTreeToggle<CR>
" Alt+space opens file side pand and focuses the current file
noremap <M-Space> :NvimTreeFindFile<CR>

" Hightlight the cursor line, only in nvim-tree
:hi CursorLine   cterm=NONE ctermbg=gray ctermfg=black
autocmd! BufEnter * call ToggleCursorLineInNvimTree()
function! ToggleCursorLineInNvimTree()
    if (bufname("%") =~ "NvimTree")
        setlocal cursorline
    else
        setlocal nocursorline
    endif
endfunction

" nvim-tree lua config
lua require('init-nvim-tree')

" ###################################### bufferline (used as tabpage line)
lua require('init-bufferline')
nnoremap <leader>gt <cmd>BufferLinePick<CR>

" #############################################################################
" #												     git autosave                                   #
" #############################################################################

let g:auto_save = 1
let g:auto_save_silent = 1
let g:auto_save_events = ["CursorHold"]
let updatetime=4000

" #############################################################################
" #													      Tests                                       #
" #############################################################################

" neovim test strategy => pop tests in a terminal
let test#strategy = 'vimux'

" Leader T => search for test class associated with current class (by
" searching global tags starting with the class name)
nnoremap <Leader>T :execute ':Tags ' . expand('%:t:r') . ' Test'<CR>

" Shortcuts for the test wrapper
nmap <silent> t<C-n> :TestNearest<CR>
nmap <silent> t<C-f> :TestFile<CR>
nmap <silent> t<C-s> :TestSuite<CR>
nmap <silent> t<C-l> :TestLast<CR>
nmap <silent> t<C-g> :TestVisit<CR>

" Typescript customisation => allow .ts files to be test files
let g:test#javascript#ava#file_pattern = '\vtests?/.*\.(js|jsx|ts|tsx|coffee)$'

" #############################################################################
" #													Vim-Fugitive                                      #
" #############################################################################

function! s:ToggleBlame()
    if &l:filetype ==# 'fugitiveblame'
        close
    else
        Git blame
    endif
endfunction

noremap <M-g> :call <SID>ToggleBlame()<CR>

" #############################################################################
" #													indent-blankline                                  #
" #############################################################################

lua << EOF

vim.opt["tabstop"] = 4
vim.opt["shiftwidth"] = 4

require('ibl').setup({
	indent = {
		char = '╎',
	},
	scope = { 
		exclude = { language = {"yaml"} },
	},
})

require('mini.indentscope').setup({
	draw = { delay = 25 },
	options = { indent_at_cursor = false },
	symbol = '╎',
})

EOF

" #############################################################################
" #													Tree-sitter                                       #
" #############################################################################

lua require('init-tree-sitter')

" #############################################################################
" #													ansible-vim                                       #
" #############################################################################

" Configure filetypes matchings for ansible
autocmd BufRead,BufNewFile */ansible/**.y?ml,*/playbooks/**.y?ml,*/inventories/**.y?ml set filetype=yaml.ansible
autocmd BufRead,BufNewFile */inventories/**hosts set filetype=ansible_hosts
let g:ansible_template_syntaxes = { 
      \ '*.ya?ml.j2': 'yaml',
      \ '*.conf.j2': 'conf',
      \ '*.sh.j2': 'sh',
\}

" Necessary for the LSP
let g:coc_filetype_map = {
  \ 'yaml.ansible': 'ansible',
  \ }

" #############################################################################
" #													   Comment                                        #
" #############################################################################

lua require('Comment').setup()

" #############################################################################
" #													LSP servers                                       #
" #############################################################################

let g:coc_global_extensions=[ 
    \ "coc-java",
    \ "coc-json",
    \ "@yaegassy/coc-ansible",
    \ "coc-docker",
    \ "coc-pyright",
    \ "coc-go",
    \ "coc-clangd",
    \ "coc-pairs"
\]

" #############################################################################
" #													Debugger                                          #
" #############################################################################

lua require('init-nvim-dap')

noremap <leader>db :lua require('dap').toggle_breakpoint()<CR>
noremap <leader>dc :lua require('dap').continue()<CR>
noremap <leader>dn :lua require('dap').step_over()<CR>
noremap <leader>di :lua require('dap').step_into()<CR>
noremap <leader>do :lua require('dap').step_out()<CR>
noremap <leader>dq :lua require('dap').terminate()<CR>
noremap <leader>dp :lua require('dap').repl.open()<CR>
" Value of the variable under the cursor, in a hover (a tree to unfold for a struct or a pointer)
noremap <leader>dv :lua require('dap.ui.widgets').hover()<CR>

" nvim-dap's hovers (filetype dap-float) take the cursor and never close by themselves:
" q or Escape closes one, and leaving it closes it too (scheduled, since a window cannot close while being left)
augroup dap_float
  autocmd!
  autocmd FileType dap-float nnoremap <buffer><silent> q <cmd>close<CR>
  autocmd FileType dap-float nnoremap <buffer><silent> <Esc> <cmd>close<CR>
  autocmd FileType dap-float lua local win = vim.api.nvim_get_current_win()
        \ vim.api.nvim_create_autocmd("WinLeave", { buffer = 0, once = true, callback = function()
        \   vim.schedule(function() if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end end)
        \ end })
augroup END

augroup debug_test
  autocmd!
  autocmd FileType go noremap <leader>dt :lua require('dap-go').debug_test()<CR>
augroup END

" #############################################################################
" #													 Coc Nvim                                         #
" #############################################################################

" Some servers have issues with backup files, see #649.
set nobackup
set nowritebackup

" Having longer updatetime (default is 4000 ms = 4 s) leads to noticeable
" delays and poor user experience.
set updatetime=300

" Always show the signcolumn, otherwise it would shift the text each time
" diagnostics appear/become resolved.
set signcolumn=yes

" This can be used to disable coc-pairs for specific filetypes and symbols
" autocmd FileType markdown let b:coc_pairs_disabled = ['`']

" Use tab for trigger completion with characters ahead and navigate.
" NOTE: There's always complete item selected by default, you may want to enable
" no select by `"suggest.noselect": true` in your configuration file.
" NOTE: Use command ':verbose imap <tab>' to make sure tab is not mapped by
" other plugin before putting this into your config.
inoremap <silent><expr> <TAB>
      \ coc#pum#visible() ? coc#pum#next(1) :
      \ CheckBackspace() ? "\<Tab>" :
      \ coc#refresh()
inoremap <expr><S-TAB> coc#pum#visible() ? coc#pum#prev(1) : "\<C-h>"

" Make <CR> to accept selected completion item or notify coc.nvim to format
" <C-g>u breaks current undo, please make your own choice.
inoremap <silent><expr> <CR> coc#pum#visible() ? coc#pum#confirm()
                              \: "\<C-g>u\<CR>\<c-r>=coc#on_enter()\<CR>"

function! CheckBackspace() abort
  let col = col('.') - 1
  return !col || getline('.')[col - 1]  =~# '\s'
endfunction

" Use <c-space> to trigger completion.
if has('nvim')
  inoremap <silent><expr> <c-space> coc#refresh()
else
  inoremap <silent><expr> <c-@> coc#refresh()
endif

" Use `[e` and `]e` to navigate diagnostics
" Use `:CocDiagnostics` to get all diagnostics of current buffer in location list.
nmap <silent> [e <Plug>(coc-diagnostic-prev)
nmap <silent> ]e <Plug>(coc-diagnostic-next)

" GoTo code navigation.
nmap <silent> gd <Plug>(coc-definition)
nmap <silent> gy <Plug>(coc-type-definition)
nmap <silent> gi <Plug>(coc-implementation)
nmap <silent> gr <Plug>(coc-references)

" Use K to show documentation in preview window.
nnoremap <silent> K :call ShowDocumentation()<CR>

function! ShowDocumentation()
  " In C, a symbol of a system header gets its man page in the hover, when it has one
  if &filetype ==# 'c' && v:lua.ShowSystemManPage()
    return
  endif
  if CocAction('hasProvider', 'hover')
    call CocActionAsync('doHover')
  else
    call feedkeys('K', 'in')
  endif
endfunction

lua << EOF
-- Shows in a hover the man page of the symbol under the cursor when it is declared in a system header
-- (/usr/include, or clang's own headers such as stddef.h) and has a page; returns false otherwise.
-- The whole page is shown, 80 columns wide: a second K enters the hover to scroll or search it.
-- The project's own symbols never get a man page, even when a page bears their name (index, log, error...).
-- Among the pages found, the C library's (3) comes first, then system calls (2), then types and constants
-- (3type, 3const, 3head), then any other (POSIX's 3p, OpenSSL's 3ssl...), then a page covering several
-- names (intN_t for uint8_t). man matches names regardless of case: a page whose name differs only by case is skipped.
function _G.ShowSystemManPage()
  local word = vim.fn.expand("<cword>")
  if word == "" then return false end

  local ok, locations = pcall(vim.fn.CocAction, "definitions")
  if not ok or type(locations) ~= "table" or #locations == 0 then return false end
  local uri = locations[1].uri or locations[1].targetUri or ""
  if not (uri:match("^file:///usr/include/") or uri:match("^file:///usr/lib/clang/")) then return false end

  local pages = vim.fn.systemlist({ "man", "-a", "-w", "-S", "3:2", word })
  if vim.v.shell_error ~= 0 then return false end

  local best_name, best_section, best_rank
  for _, page in ipairs(pages) do
    local base = vim.fn.fnamemodify(page, ":t"):gsub("%.gz$", ""):gsub("%.bz2$", ""):gsub("%.xz$", ""):gsub("%.zst$", "")
    local name, section = base:match("^(.*)%.([^.]+)$")
    local rank
    if name == word then
      if section == "3" then rank = 0
      elseif section == "2" then rank = 1
      elseif section == "3type" or section == "3const" or section == "3head" then rank = 2
      else rank = 3 end
    elseif name and name:lower() ~= word:lower() then
      rank = 4
    end
    if rank and (not best_rank or rank < best_rank) then
      best_name, best_section, best_rank = name, section, rank
    end
  end
  if not best_name then return false end

  -- Out of a terminal, man prints plain text, without the pager
  local result = vim.system({ "man", best_section, best_name },
    { env = { MANWIDTH = "80", MANPAGER = "cat" }, text = true }):wait()
  if result.code ~= 0 or not result.stdout or result.stdout == "" then return false end
  local lines = vim.split(result.stdout, "\n")
  while #lines > 0 and lines[#lines]:match("^%s*$") do table.remove(lines) end

  vim.lsp.util.open_floating_preview(lines, "man", {
    focus_id = "system_man_page",
    max_width = 82,
    max_height = math.floor(vim.o.lines * 0.6),
  })
  return true
end
EOF

" Highlight the symbol and its references when holding the cursor.
autocmd CursorHold * silent call CocActionAsync('highlight')

" Symbol renaming.
nmap <leader>rn <Plug>(coc-rename)

" Formatting whole buffer
noremap <M-l> :Format<CR>

" Formatting selected code.
xmap <leader>f  <Plug>(coc-format-selected)
nmap <leader>f  <Plug>(coc-format-selected)

augroup mygroup
  autocmd!
  " Setup formatexpr specified filetype(s).
  autocmd FileType typescript,json setl formatexpr=CocAction('formatSelected')
  " Update signature help on jump placeholder.
  autocmd User CocJumpPlaceholder call CocActionAsync('showSignatureHelp')
augroup end

" Applying codeAction to the selected region.
" Example: `<leader>aap` for current paragraph
xmap <leader>a  <Plug>(coc-codeaction-selected)
nmap <leader>a  <Plug>(coc-codeaction-selected)

" Remap keys for applying codeAction to the current buffer.
nmap <leader>ac  <Plug>(coc-codeaction)
" Apply AutoFix to problem on the current line.
nmap <leader>qf  <Plug>(coc-fix-current)

" Run the Code Lens action on the current line.
nmap <leader>w  <Plug>(coc-codelens-action)

" Map function and class text objects
" NOTE: Requires 'textDocument.documentSymbol' support from the language server.
xmap if <Plug>(coc-funcobj-i)
omap if <Plug>(coc-funcobj-i)
xmap af <Plug>(coc-funcobj-a)
omap af <Plug>(coc-funcobj-a)
xmap ic <Plug>(coc-classobj-i)
omap ic <Plug>(coc-classobj-i)
xmap ac <Plug>(coc-classobj-a)
omap ac <Plug>(coc-classobj-a)

" Remap <C-f> and <C-b> for scroll float windows/popups.
if has('nvim-0.4.0') || has('patch-8.2.0750')
  nnoremap <silent><nowait><expr> <C-f> coc#float#has_scroll() ? coc#float#scroll(1) : "\<C-f>"
  nnoremap <silent><nowait><expr> <C-b> coc#float#has_scroll() ? coc#float#scroll(0) : "\<C-b>"
  inoremap <silent><nowait><expr> <C-f> coc#float#has_scroll() ? "\<c-r>=coc#float#scroll(1)\<cr>" : "\<Right>"
  inoremap <silent><nowait><expr> <C-b> coc#float#has_scroll() ? "\<c-r>=coc#float#scroll(0)\<cr>" : "\<Left>"
  vnoremap <silent><nowait><expr> <C-f> coc#float#has_scroll() ? coc#float#scroll(1) : "\<C-f>"
  vnoremap <silent><nowait><expr> <C-b> coc#float#has_scroll() ? coc#float#scroll(0) : "\<C-b>"
endif

" Use CTRL-S for selections ranges.
" Requires 'textDocument/selectionRange' support of language server.
nmap <silent> <C-s> <Plug>(coc-range-select)
xmap <silent> <C-s> <Plug>(coc-range-select)

" Add `:Format` command to format current buffer.
command! -nargs=0 Format :call CocActionAsync('format')

" Add `:Fold` command to fold current buffer.
command! -nargs=? Fold :call     CocAction('fold', <f-args>)

" Add `:OR` command for organize imports of the current buffer.
command! -nargs=0 OR   :call     CocActionAsync('runCommand', 'editor.action.organizeImport')

" Add (Neo)Vim's native statusline support.
" NOTE: Please see `:h coc-status` for integrations with external plugins that
" provide custom statusline: lightline.vim, vim-airline.
" set statusline^=%{coc#status()}%{get(b:,'coc_current_function','')}

"  Mappings for CoCList => Replaced by telecope-coc bindings below
"" Show all diagnostics.
"nnoremap <silent><nowait> <leader>d  :<C-u>CocList diagnostics<cr>
"" Manage extensions.
"nnoremap <silent><nowait> <leader>e  :<C-u>CocList extensions<cr>
"" Show commands.
"nnoremap <silent><nowait> <leader>a  :<C-u>CocList commands<cr>
"" Find symbol of current document.
"nnoremap <silent><nowait> <leader>u  :<C-u>CocList outline<cr>
"" Search workspace symbols.
"nnoremap <silent><nowait> <leader>s  :<C-u>CocList -I symbols<cr>
"" Do default action for next item.
"nnoremap <silent><nowait> <leader>j  :<C-u>CocNext<CR>
"" Do default action for previous item.
"nnoremap <silent><nowait> <leader>k  :<C-u>CocPrev<CR>
"" Resume latest coc list.
"nnoremap <silent><nowait> <leader>p  :<C-u>CocListResume<CR>
nnoremap <silent><nowait> <leader>u  :<C-u>CocList outline<cr>

" Automatically watch typescript project if tsserver is running (doesn't work
" if not opening vim on a ts file, need a better solution)
" autocmd User CocNvimInit call CocAction('runCommand', 'tsserver.watchBuild')

" Set root folder for python projects, enabling local imports
autocmd FileType python let b:coc_root_patterns = ['.git', '.env']

" #############################################################################
" #											 Telescope (fuzzy find in list)                       #
" #############################################################################

" Find files using Telescope command-line sugar.
nnoremap <leader>o <cmd>Telescope coc workspace_symbols<cr>
nnoremap <leader>O <cmd>Telescope find_files<cr>
nnoremap <leader>a <cmd>Telescope coc commands<cr>
nnoremap <leader>d <cmd>Telescope coc diagnostics<cr>
nnoremap <leader>w <cmd>Telescope grep_string<cr>
nnoremap <leader>f <cmd>Telescope live_grep<cr>
vnoremap <leader>f "zy:Telescope live_grep default_text=<C-r>z<cr>
nnoremap <leader>b <cmd>Telescope buffers<cr>
nnoremap <leader>h <cmd>Telescope help_tags<cr>
nnoremap <leader>k <cmd>Telescope keymaps<cr>
nnoremap <leader>c <cmd>Telescope colorscheme<cr>

" Integrate coc lists with telescope-coc plugin
lua << EOF
require("telescope").setup({
  defaults = {
    path_display = { "smart" },
    mappings = {
      i = {
        -- map actions.which_key to <C-h> (default: <C-/>)
        -- actions.which_key shows the mappings for your picker,
        -- e.g. git_{create, delete, ...}_branch for the git_branches picker
        ["<C-h>"] = "which_key",
        ["<C-j>"] = "move_selection_next",
        ["<C-k>"] = "move_selection_previous",
      },
    },
  },
  pickers = {
	colorscheme = {
	  enable_preview = true
	},
  },
  extensions = {
    coc = {
        -- theme = 'ivy',
        prefer_locations = true, -- always use Telescope locations to preview definitions/declarations/implementations etc
    },
    fzf = {
      fuzzy = true,                    -- false will only do exact matching
      override_generic_sorter = true,  -- override the generic sorter
      override_file_sorter = true,     -- override the file sorter
      case_mode = "smart_case",        -- or "ignore_case" or "respect_case"
                                       -- the default case_mode is "smart_case"
    },
  },
})
require('telescope').load_extension('coc')
require('telescope').load_extension('fzf')

EOF
