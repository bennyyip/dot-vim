vim9script
import autoload '../autoload/colorizer.vim' as colorizer

command! -nargs=0 Clzr    colorizer.AttachListener()
command! -nargs=0 ClzrOff colorizer.Disable()

# augroup colorizer
#   autocmd!
#   autocmd BufReadPost * colorizer.AttachListener()
# augroup END
