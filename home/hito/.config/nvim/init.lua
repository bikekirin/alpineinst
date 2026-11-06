-- 挿入モード (insert mode) で jj を入力すると Esc (ノーマルモードに戻る)
vim.keymap.set('i', 'jj', '<Esc>', { silent = true })

-- 行番号の表示
-- number と relativenumber の両方を有効にすることで「ハイブリッド行番号」になり、
-- カーソルがある行（カレント行）には絶対行番号、その他の行には相対行番号が表示されます。
vim.opt.number = true
vim.opt.relativenumber = true
