+++
title = "Hexo でハロー"
author = ["YAMASHITA Takao"]
date = 2015-04-28T08:49:00+09:00
lastmod = 2026-12-29T15:27:59+09:00
tags = ["Hexo"]
categories = ["Tech"]
draft = false
+++

Welcome to [Hexo](http://hexo.io)!


## 環境 {#環境}

-   OS X Yosemite 10.10.3
-   Node.js

<!--listend-->

```sh
git clone git://github.com/creationix/nvm.git ~/.nvm
test -f ~/.nvm/nvm.sh && source ~/.nvm/nvm.sh
nvm ls-remote
nvm install 0.12.2
node -v
v0.12.2
```

（追記 2026-12-29）GitHub は [`git://` での接続を廃止](https://github.blog/security/application-security/improving-git-protocol-security-github/)したので、1行目のコマンドは今は使えない。nvm のリポジトリは [nvm-sh/nvm](https://github.com/nvm-sh/nvm) にある。


## 前準備 {#前準備}

GitHub にリポジトリを作っておく。中身は空っぽで構わない。

例：Mac の brew で hub をインストールしている場合

```sh
cd ~/Documents/github
mkdir ac1965.github.io
cd ac1965.github.io
hub init
hub create ac1965/ac1965.github.io
```


## Hexo インストール {#hexo-インストール}

```sh
$ npm install -g hexo
```


### 準備（ブログ用のディレクトリを作る） {#準備ブログ用のディレクトリを作る}

hexo init フォルダ名、という形で使う。

フォルダを指定しないとカレントディレクトリに作られてしまうので、きちんと指定しておこう。

```sh
cd ~/Documents
$ hexo init site
$ cd site
$ npm install
```


### 動作確認 {#動作確認}

```sh
$ hexo server
```

この状態でウェブブラウザから[http://localhost:4000](http://localhost:4000/)にアクセスして確認してみる。


### GitHub にデプロイしてみる {#github-にデプロイしてみる}

Hexo の 3.0 以降は、ぐぐって出てきた情報とはデプロイの仕組みが少し変わっているようだ。

```sh
$ hexo deploy
ERROR Deployer not found: github
```

要するにデプロイヤが github から git に変わっていて、追加でモジュールをインストールする必要があった。

```sh
$ npm install hexo-deployer-git --save
```

詳しくは：<https://github.com/hexojs/hexo/issues/1040>

参考：_config.ymlの deploy部分

```text
deploy:
  type: git
  repo: git@github.com:ac1965/ac1965.github.io.git
  branch: master
```


### テーマを変えてみよう {#テーマを変えてみよう}

[テーマ一覧](http://hexo.io/themes/)から気に入ったものを探してみるのもいい。

```sh
$ git clone https://github.com/joyceim/hexo-theme-apollo.git themes/apollo
```

注: 上のコマンドの取得先はリンク切れ。

参考：_config.ymlの languageとtheme 部分

```text
language: default
...
theme: apollo
```


### ポスト {#ポスト}

```sh
$ hexo new "My New Post"
INFO  Created: ~/Documents/site/source/_posts/My-New-Post.md
```

source/_posts/My-New-Post.md をエディタで編集する（[GFM](https://help.github.com/articles/github-flavored-markdown/)：GitHub Flavored Markdown 形式）。

詳しくは： [Writing](http://hexo.io/docs/writing.html)


### 静的ファイルの作成 {#静的ファイルの作成}

```sh
$ hexo generate
$ hexo generate --deploy
$ hexo deploy --generate
```

詳しくは： [Generating](http://hexo.io/docs/generating.html)

（追記 2026-12-29）Hexo は、Markdown などで書いた記事から静的なファイルを生成するブログ用のフレームワークだ（[公式ドキュメント](https://hexo.io/docs/)）。サーバー側にプログラムやデータベースを置かなくてよいので、生成したファイルを GitHub に置くだけで公開できる。この記事の手順が「生成してデプロイする」という流れになっているのは、そのためだ。
