+++
title = "Xmonad for Backtrack4"
author = ["YAMASHITA Takao"]
date = 2010-03-08T08:23:00+09:00
lastmod = 2026-12-29T15:27:59+09:00
tags = ["Xmonad", "Backtrack4"]
categories = ["Tech"]
draft = false
+++

BackTrack 4 に xmonad を入れてみた。

`http://www.lares.dti.ne.jp/~jargon/uploads/backtrack4-xmonad.png` (リンク切れ)

-   $HOME/.xmonad/xmonad.hs

<!--listend-->

```sh
import XMonad
import XMonad.Config.Kde
import qualified XMonad.StackSet as W -- to shift and float windows

main = xmonad $ kdeConfig

 { modMask = mod4Mask -- use the Windows button as mod
 , manageHook = manageHook kdeConfig <+> myManageHook
 }
 where
   myManageHook = composeAll . concat $
     [ [ className   =? c --> doFloat           | c <- myFloats]
     , [ title       =? t --> doFloat           | t <- myOtherFloats]
     , [ className   =? c --> doF (W.shift "2") | c <- webApps]
     , [ className   =? c --> doF (W.shift "3") | c <- ircApps]
     ]
   myFloats      = ["MPlayer", "Gimp"]
   myOtherFloats = ["alsamixer"]
   webApps       = ["Firefox-bin", "Opera"] -- open on desktop 2
   ircApps       = ["Ksirc"]                -- open on desktop 3
```

-   設定

<!--listend-->

```sh
sudo apt-get install language-pack-ja
sudo apt-get install scim scim-anthy kasumi
sudo apt-get install ttf-vlgothic
sudo apt-get install kde-i18n-ja
sudo apt-get install xmonad

cat $HOME/.kde3/env/set_window_manager.sh
KDEWM=/usr/bin/xmonad
chmod +x $HOME/.kde3/env/set_window_manager.sh
```

（追記 2026-12-29）BackTrack は、セキュリティの監査や侵入テストに使う道具をまとめた Linux ディストリビューションだ。

上の設定は `XMonad.Config.Kde` を読み込んでいるので、KDE のデスクトップ上でウィンドウマネージャを xmonad に置き換える形になる。後半のコマンドは、xmonad 本体と合わせて、日本語の言語パック、かな漢字変換の Anthy（SCIM 経由）、VL ゴシックのフォントを入れている。日本語で使うための下準備をまとめてやっているわけだ。
