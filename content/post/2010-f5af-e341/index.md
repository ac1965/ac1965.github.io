+++
title = "Guruplug Std."
author = ["YAMASHITA Takao"]
date = 2010-02-18T20:00:00+09:00
lastmod = 2026-12-29T22:10:13+09:00
tags = ["Guruplug"]
categories = ["Tech"]
draft = false
+++

## 今なら(2/28/2010まで)、JTAGモジュールが無料の組み込み {#今なら2282010までjtagモジュールが無料の組み込み}

組み込みLinuxキットの GuruPlug Std. (リンク切れ: `http://www.globalscaletechnologies.com/p-31-guruplug-server-standard.aspx`) を注文した。JTAGモジュールも無料でついてくる。4月から配送が始まるらしいので、5月までには届いてくれるだろうか。

-   `http://www.plugcomputer.org/` (リンク切れ)
-   `http://plugcomputer.org/plugwiki/index.php?title=Main_Page` (リンク切れ)
-   `http://www.openplug.org/data/` (リンク切れ)

（追記 2026-12-29）GuruPlug は、コンセントに挿して使う小型サーバー「プラグコンピュータ」の一つだ。後で届いた実機の起動ログでは、SoC は Marvell の Kirkwood 88F6281、メモリは 512MB、NAND フラッシュは 512MiB になっている。CPU は ARM なので、手元の x86 のパソコンとは別の環境でプログラムを用意する必要がある。

無料で付くという JTAG モジュールは、基板の内部に直接つないで調べたり書き込んだりするためのもので、起動しなくなったときの頼みの綱になる。

この GuruPlug では honeypot を動かすつもりだったが、その後の法令改正で断念した。2011年の刑法改正で、コンピュータ・ウイルスに関する罪（不正指令電磁的記録に関する罪）が新設され、同年7月14日に施行されている（[平成23年版 警察白書](https://www.npa.go.jp/hakusyo/h23/honbun/html/1-toku2_3_2.html)）。この記事を書いた2010年は、その施行より前だ。
