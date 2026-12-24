vim9script
import autoload 'rooter.vim'

def Root(): string
  var dir = getbufvar('%', 'projectRoot')
  if !empty(dir)
    return dir
  endif

  var rootdir = rooter.FindRootDirectory([ '.project.vim' ])
  if !rootdir->empty()
    rootdir = rootdir->fnamemodify(':p:h')
    setbufvar('%', 'projectRoot', rootdir)
    return rootdir
  else
    return ''
  endif
enddef

def SourceProjectVimrc()
  defer setbufvar('%', 'sourcedProjectVimrc', true)
  if getbufvar('%', 'sourcedProjectVimrc', false)
    return
  endif

  const root = Root()
  if empty(root)
    return
  endif

  const trusted_root = get(g:, 'trusted_root', [])
  if trusted_root->index(root) < 0
    return
  endif

  const projectvimrc = root .. '/.project.vim'
  if filereadable(projectvimrc)
    execute $'source {projectvimrc}'
  endif
enddef

augroup Project
  autocmd!
  autocmd BufReadPost,BufEnter * SourceProjectVimrc()
augroup END

