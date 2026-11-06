-- 挿入モード (insert mode) で jj を入力すると Esc (ノーマルモードに戻る)
vim.keymap.set('i', 'jj', '<Esc>', { silent = true })

-- 相対行番号も一緒に使いたい場合（ハイブリッド）
vim.opt.relativenumber = true
