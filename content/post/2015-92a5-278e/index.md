+++
title = "Using Packer for ArchAssault"
author = ["YAMASHITA Takao"]
date = 2015-04-28T14:24:00+09:00
lastmod = 2026-12-29T17:36:31+09:00
tags = ["ArchAssault", "Packer"]
categories = ["Tech"]
draft = false
+++

## すこしまとめてみる {#すこしまとめてみる}


### 前提 {#前提}

-   base は Arch Linux ISO からつくる
-   ArchAssault の環境は repository 掘るところ位まで
-   もちろん
    [VirtualBox](https://www.virtualbox.org)、[Vagrant](https://www.vagrantup.com)、[Packer](https://developer.hashicorp.com/packer)
    の環境は作成済み

（追記 2026-12-29）ArchAssault は2016年に [ArchStrike](https://archstrike.org/) へ[改称した](https://linux.softpedia.com/blog/arch-linux-based-archassault-ethical-hacking-distro-changes-name-to-archstrike-504673.shtml)。


## じつのところ {#じつのところ}

Packer の細かい設定はまだよくわかっていない。Vagrant の box を作るためのパッケージだということは知っているけれど。というわけで、ベースの box さえ作ってしまえば、あとは `vagrant up` でどんどん環境をデプロイしていくほうが良さそうだと思い始めている。

（追記 2026-12-29）[公式の説明](https://developer.hashicorp.com/packer/docs/intro)では、Packer は1つの設定から複数のプラットフォーム向けに同じ内容のマシンイメージを作るツールで、用途は Vagrant の box に限らない。


## 作成 {#作成}

```sh
$ git clone https://github.com/ac1965/archassault-packer.git
$ cd archassault-packer
$ packer build -only=virtualbox-iso template.json
$ vagrant box add archassault packer_archassault_virtualbox.box
$ vagrant init archassault
$ vagrant up
```

注: 上のコマンドの ac1965/archassault-packer はリンク切れ。


### 手をつけているところ {#手をつけているところ}

Cuckoo環境の半自動生成

-   [Cuckoo](http://www.cuckoosandbox.org)で簡易マルウェア自動解析をしてみたい
-   [ゲストOSの準備](http://cuckoo.readthedocs.org/en/latest/installation/guest/)としては、あらかじめ ModernIE (リンク切れ: `https://www.modern.ie/ja-jp`) から Linux 版の VirtualBox イメージをダウンロードしておき、[Python](https://www.python.org/getit/) と [PIL(Python Imaging Library)](http://www.pythonware.com/products/pil/) をインストールしておく。cuckoo の agent.py は起動時に自動実行できるよう agent.pyw にリネームしておく。

<!--listend-->

```sh
reg.exe ADD "HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Run" -v "Agent" -t REG_SZ -d "C:\Python27\agent.pyw"
```


## 参考 {#参考}

-   [Arch Linux](https://www.archlinux.org)
-   ArchAssault (リンク切れ: `https://www.archassault.org`)
-   [Arch Linux用のPackerテンプレ](https://github.com/elasticdog/packer-arch)
-   オレオレ Packer (リンク切れ: `https://github.com/ac1965/archassault-packer`)

（追記 2026-12-29）用語を補足すると、Vagrant の box は Vagrant の環境を配るためのパッケージ形式で、一度用意すれば同じ作業環境を何度でも立ち上げられる（[公式ドキュメント](https://developer.hashicorp.com/vagrant/docs/boxes)）。Cuckoo Sandbox は、怪しいファイルを隔離した環境で動かして、ふるまいを自動で調べるためのソフトだ。2010年の Google Summer of Code で始まった（[公式ドキュメント](https://cuckoo.readthedocs.org/en/latest/introduction/what/)）。
