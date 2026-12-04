if exists("current_compiler") | finish | endif
let current_compiler = "lua"

let s:cpo_save = &cpo
set cpo&vim

"if executable('lua')
"		setlocal makeprg=lua\ %
"elseif executable('luajit')
"		setlocal makeprg=luajit\ %
"endif
setlocal makeprg=source\ %

silent CompilerSet makeprg
"CompilerSet errorformat=luajit:\ %f:%l:\ %m,luajit:\ %f\|%l\ error\|\ %m,%-G%.%#
CompilerSet errorformat=%E%*[^:]:\ %*[^:]:\ %f:%l:\ %m,%-G%.%#
