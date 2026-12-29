+++
title = "xmonad window manager"
author = ["YAMASHITA Takao"]
date = 2010-03-06T19:50:00+09:00
lastmod = 2026-12-29T22:10:13+09:00
tags = ["Xmonad"]
categories = ["Tech"]
draft = false
+++

awesome が最高だと思っていたけど、[Xmonad](http://xmonad.org/) はさらに良かった。キーボードだけで操作できるし、awesome と違って設定ファイルが多少おかしくなっても以前の設定のまま動いてくれるので、使う側としては安心感がある。awesome で気に入っていたものは、だいたい xmonad 側にも揃っている。bioe007 が書いた awesome の revelation がお気に入りだったので、同じようなものが xmonad にもないか、いま探しているところ。

-   git clone git://github.com/jelly/dotfiles.git

（追記 2026-12-29）[xmonad](https://xmonad.org/) は X 向けのタイル型ウィンドウマネージャで、本体も設定も Haskell で書かれている。ウィンドウは自動で並べられ、レイアウトはワークスペースごとに切り替えられる。マウスがなくても操作できることを前提に作られている。

設定ファイル `xmonad.hs` は、コンパイルしてから使う仕組みになっている。そのため、書き間違えて再コンパイルに失敗しても、それまでの状態のまま使い続けられる（[公式チュートリアル](https://xmonad.org/TUTORIAL.html)）。本文で触れた安心感は、この仕組みによるものだ。
