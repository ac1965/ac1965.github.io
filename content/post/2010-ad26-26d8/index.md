+++
title = "awesome window manager"
author = ["YAMASHITA Takao"]
date = 2010-02-13T22:42:00+09:00
lastmod = 2026-12-29T15:27:59+09:00
tags = ["Awesome"]
categories = ["Tech"]
draft = false
+++

[awesome](https://awesomewm.org/) (当時のURLはリンク切れ) の設定を見直してみた。見た目にはあまり変わっていないように見えるかもしれないけど、tag（他のウィンドウマネージャでいうところのワークスペース）を動的に生成する shifty というのを使ってみている。

-   `git://github.com/bioe007/awesome-configs.git` (リンク切れ)

（追記 2026-12-29）[awesome](https://awesomewm.org/) は X 向けのウィンドウマネージャで、設定や拡張を Lua で書けるのが特徴だ。公式サイトでも、環境を細かく制御したい利用者や開発者を主な対象にしている。

本文の shifty は、awesome でタグを動的に扱うためのライブラリだ（[awesome-shifty](https://github.com/bioe007/awesome-shifty)）。あらかじめ決まった数のタグを並べておくのではなく、必要になったときに作る使い方ができる。
