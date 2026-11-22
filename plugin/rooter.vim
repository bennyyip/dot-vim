vim9script

import autoload '../autoload/rooter.vim'

g:rooter_auto = true

nmap <silent> <leader>r <scriptcmd>rooter.Rooter()<CR>
command! -bar -nargs=0 Rooter rooter.Rooter()
command! -nargs=0 RooterToogle {
  g:rooter_auto = !g:rooter_auto
  echo $"g:rooter_auto = {g:rooter_auto}"
}

augroup rooter
  autocmd!
  autocmd VimEnter,BufReadPost,BufEnter * ++nested {
    if g:rooter_auto
      rooter.Rooter()
    endif
  }
augroup END
