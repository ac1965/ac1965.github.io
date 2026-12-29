+++
title = "macOSメモ"
author = ["YAMASHITA Takao"]
date = 2024-10-27T10:11:00+09:00
lastmod = 2026-12-29T17:36:32+09:00
tags = ["macOS"]
categories = ["Tech"]
draft = false
pin = false
+++

最近はGoogle検索の代わりに [Perplexity AI](https://www.perplexity.ai) を使うことが増えている。調べものの一発目をPerplexityに投げて、参照元をたどりながら裏を取る、という使い方が定着しつつある感じだ。

今回はその流れで、「macOSのシステム設定を移行するコマンドとその手順」をPerplexityに質問してみた。=defaults= コマンド自体は前から名前だけは知っていたんだけど、ドメインの調べ方からエクスポート・インポートまでひととおりまとまった形で聞いたのは初めてだったので、備忘としてそのまま載せておく。

{{<details "defaultsコマンドで利用可能なドメインを確認する">}}
macOSの`defaults`コマンドでエクスポートできるドメイン名とその内容を一覧にするには、まずターミナルで以下のコマンドを使用して利用可能なドメインを取得します。

```sh
defaults domains
```

このコマンドを実行すると、利用可能なドメインのリストが表示されます。各ドメインに対して、次のようにして内容を確認できます。

```sh
defaults read ドメイン名
```

以下は一般的なmacOSのドメインとその内容の例です。

#### 一般的なmacOSのドメイン一覧

| ドメイン名 | 内容の例 |
| --- | --- |
| com.apple.finder | Finderの設定（表示オプションなど） |
| com.apple.dock | Dockの設定（位置、大きさなど） |
| com.apple.systempreferences | システム環境設定全般 |
| NSGlobalDomain | グローバル設定（フォントサイズ、言語など） |
| com.apple.screensaver | スクリーンセーバーの設定 |
| com.apple.mail | Mailアプリの設定（署名、フォルダ表示など） |
| com.apple.iTunes | iTunesの設定（ライブラリオプションなど） |
| com.apple.Safari | Safariブラウザの設定（プライバシー、履歴など） |

**注意点**:
- 各ドメインには多くのキーと値が含まれており、具体的な内容は `defaults read ドメイン名` コマンドで確認できます。
- `defaults export ドメイン名 -` コマンドを使用することで、そのドメインの設定をエクスポートすることも可能です。

この方法で、macOS上で利用可能なすべてのドメインとその内容を確認し、必要に応じてエクスポートできます。
{{</details>}}

{{<details "設定のエクスポートとインポート手順">}}
macOSの設定を新しいPCに反映させるためには、`defaults`コマンドを使用して設定をエクスポートし、新しいPCでインポートする手順が必要です。以下にその具体的な手順を示します。

#### 設定のエクスポート

1. **ターミナルを開く**。
2. **設定をエクスポートする**ために、以下のコマンドを実行します。ここでは例として `com.apple.finder` ドメインをエクスポートします。
```sh
defaults export com.apple.finder ~/Desktop/finder.plist
```
このコマンドは、Finderの設定を `finder.plist` というファイルとしてデスクトップに保存します。
3. **必要な他のドメインも同様にエクスポート**します。例えば、DockやSafariの設定もエクスポートする場合は、次のようにします。
```sh
defaults export com.apple.dock ~/Desktop/dock.plist
defaults export com.apple.safari ~/Desktop/safari.plist
```

#### 設定のインポート

新しいPCで設定を反映させるためには、エクスポートした`.plist`ファイルをインポートします。

1. **エクスポートしたファイルを新しいPCに転送**します（USBメモリやクラウドストレージなど）。
2. **ターミナルを開く**。
3. **以下のコマンドを実行して設定をインポート**します。例としてFinderの設定をインポートする場合、

```sh
defaults import com.apple.finder ~/Desktop/finder.plist
```
4. **他のドメインも同様にインポート**します。
```sh
defaults import com.apple.dock ~/Desktop/dock.plist
defaults import com.apple.safari ~/Desktop/safari.plist
```
5. **アプリケーションを再起動**する必要がある場合があります。例えば、FinderやDockの場合は次のコマンドで再起動できます。
```sh
killall Finder
killall Dock
```

これにより、新しいPCに古いPCからの設定が適用されます。必要なドメインについては、`defaults domains`コマンドで確認できます。
{{</details>}}

ざっと聞いた感じ、GUIでちまちま設定し直すよりは断然速そうだ。ただ `defaults export` はドメイン単位でしか吐き出せないので、乗り換えのたびに何のドメインをエクスポートすべきか調べるのが地味に面倒そうではある。とりあえずこの記事をメモ代わりに残しておいて、次に環境を作り直すタイミングで実際に試してみようと思う。

（追記 2026-12-29）上の引用にある iTunes は、[macOS Catalina](https://www.apple.com/newsroom/2019/06/apple-previews-macos-catalina/) でミュージックなどのアプリに置き換えられている。「システム環境設定」は、いまの macOS では[システム設定](https://support.apple.com/guide/mac-help/mh15217/mac)という名前になっている。

（追記 2026-12-29） 引用の手順を試す前の注意を `man defaults` から足しておく。動いているアプリの設定は書き換えないほうがよい。アプリが変更に気づかないうえ、あとで上書きすることがあるからだ。インポートは対象のアプリを終了してから行うのが安全だ。また、同じ man には、今後の大きな版で `defaults` の対象を設定のドメインだけに絞る、という予告も書かれている。任意の plist ファイルの編集に使っている場合は、覚えておきたい。
