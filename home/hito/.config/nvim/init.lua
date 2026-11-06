-- 挿入モード (insert mode) で jj を入力すると Esc (ノーマルモードに戻る)
vim.keymap.set('i', 'jj', '<Esc>', { silent = true })
