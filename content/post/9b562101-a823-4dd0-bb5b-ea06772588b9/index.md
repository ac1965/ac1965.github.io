+++
title = "iCloud のカスタムドメインを mbsync と mu4e で読み書きする"
author = ["YAMASHITA Takao"]
date = 2026-12-09T22:52:00+09:00
lastmod = 2026-12-29T22:10:17+09:00
tags = ["Emacs", "mu4e", "mbsync", "iCloud", "gpg"]
categories = ["Tech"]
draft = false
cover = ""
+++

ty07.net のメールアドレス（iCloud のカスタムドメイン）を、mbsync で取ってきて mu4e で読み書きできるようにした。
途中で何度か引っかかったので、その順に記録しておく。

環境は macOS 27.2.1、isync 1.5.1（mbsync）、mu 1.14.4（mu4e も同じ版）、Emacs 32.0.50。
メールアドレスと IP アドレスは、伏せ字（ `xxxx` ）にしてある。


## 受信：アプリ用パスワードを gpg に置く {#受信-アプリ用パスワードを-gpg-に置く}

iCloud のカスタムドメインでも、IMAP のサーバーは `imap.mail.me.com` の 993 番だった。
パスワードは Apple アカウントの通常のものではなく、アプリ用パスワードを使う（二要素認証が有効でないと作れない）。
発行は [Apple アカウント](https://account.apple.com)の「サインインとセキュリティ」から。

work の設定が既に gpg で暗号化したファイルを `PassCmd` で読む形だったので、ty07 も同じにした。
パスワードを履歴に残したくないので、 `read -s` で受けて gpg に渡す。

```bash
read -s "PW?アプリ用パスワード: "; printf '%s' "$PW" | gpg -e -r xxxx@ty07.net -o ~/Secret/mailpass_ty07.gpg; unset PW
chmod 600 ~/Secret/mailpass_ty07.gpg
gpg -q --for-your-eyes-only --no-tty -d ~/Secret/mailpass_ty07.gpg | wc -c
```

最初の 1 回は失敗した。コマンドの `<鍵のメールアドレスまたは鍵ID>` という置き換え用の目印を、 `<` と `>` ごと打ってしまい、zsh がリダイレクトと読んだ。

```text
zsh: no such file or directory: 鍵のメールアドレスまたは鍵ID
```

アプリ用パスワードはハイフン込みで 19 文字なので、最後の `wc -c` が 19 を返せば保存できている。

`~/.mbsyncrc` には、ty07 を受信専用で足した。送った控えやごみ箱をサーバーへ返す必要はないので `Sync Pull` にしている。

```cfg
IMAPAccount ty07
PassCmd "gpg -q --for-your-eyes-only --no-tty -d ~/Secret/mailpass_ty07.gpg"
Host imap.mail.me.com
Port 993
User xxxx@ty07.net
TLSType IMAPS
AuthMechs PLAIN

IMAPStore ty07-server
Account ty07

MaildirStore ty07-local
Path ~/Maildir/ty07/
Inbox ~/Maildir/ty07/Inbox
SubFolders Verbatim

Channel ty07
Far :ty07-server:
Near :ty07-local:
Patterns * !Junk !"迷惑メール" !"Deleted Messages" !"削除済みアイテム"
Sync Pull
Create Near
Expunge None
SyncState *
```

`Patterns` の除外は、最初は `*` だけだった。全部取ったあとで、迷惑メールとごみ箱は要らないと決めて足し、手元に取ってあった 4 フォルダー分は消した。


## 初回の取得は途中で切れた {#初回の取得は途中で切れた}

1719 通を取っている途中で、サーバーとの通信が時間切れになった。

```text
Socket error on imap.mail.me.com (17.156.200.42:993): timeout.
Channels: 1    Boxes: 1    Far: +0 *0 #0 -0    Near: +1023 *0 #0 -0
```

そのまま `mu index` を実行すると、索引も途中までになる。 `mbsync ty07` をもう一度実行すると続きから取れた。
2 回目は 806 通が増え、最後は `Boxes: 10` で終わった。時間切れの原因までは調べていない。


## 送信：コンテキストで差出人と SMTP を切り替える {#送信-コンテキストで差出人と-smtp-を切り替える}

送信は `smtpmail` の STARTTLS（587 番）にした。work と ty07 で差出人も SMTP のサーバーも違うので、mu4e のコンテキストに持たせている。
設定の正本は Org 文書（ `org/personal.org=）で、 =personal/ac1965.el` はそこから tangle した派生物だ。ty07 側の抜粋は次のとおり。

```emacs-lisp
(make-mu4e-context
 :name "ty07"
 :match-func (lambda (msg)
               (when msg
                 (string-prefix-p
                  "/ty07" (mu4e-message-field msg :maildir))))
 :vars '((user-mail-address . "xxxx@ty07.net")
         (message-signature . "YAMASHITA, Takao")
         (smtpmail-smtp-server  . "smtp.mail.me.com")
         (smtpmail-smtp-service . 587)
         (smtpmail-stream-type  . starttls)
         (smtpmail-smtp-user    . "xxxx@ty07.net")
         (mu4e-sent-folder   . "/ty07/Sent Messages")
         (mu4e-drafts-folder . "/ty07/Drafts")
         (mu4e-trash-folder  . "/ty07/Trash")))
```

返信のときは、元のメールがあるフォルダーに合わせてコンテキストが選ばれる。新しく書くときは、そのとき選んでいる方になる（ `;` で切り替える）。
SMTP のパスワードは設定に書かず、auth-source（ `~/.authinfo.gpg` ）に `machine smtp.mail.me.com ... port 587` の 1 行を足して引かせた。


## 「From address is not one of your addresses」 {#from-address-is-not-one-of-your-addresses}

最初のテスト送信は、確認用のスクリプトで、Emacs のデーモンから送った。認証と宛先は通ったのに、本文を送った段階で拒否された。

```text
235 2.7.0 Authentication successful
MAIL FROM:<xxxx@ty07.net> SIZE=315
250 2.1.0 Ok
RCPT TO:<xxxx@ty07.net>
250 2.1.5 Ok
DATA
354 End data with <CR><LF>.<CR><LF>
...
550 5.7.0 From address is not one of your addresses
```

最初は、ty07.net のアドレスが iCloud 側で送信元として登録されていないのだと考えた。
iCloud メールの設定を見ると、カスタムメールドメインにも「送信元」の欄にも、このアドレスは入っていた。
次に、SMTP のログイン名をプライマリの iCloud アドレスに替えて試したが、結果は同じだった。差出人をそのプライマリのアドレスにしても同じだった。

原因は、スクリプトが書いた `From` ヘッダーだった。

```text
From: YAMASHITA, Takao <xxxx@ty07.net>
From: "YAMASHITA, Takao" <xxxx@ty07.net>
```

上の形だと、名前の途中のカンマで 2 つのアドレスと読まれる。下の引用符付きにして送り直すと、送れた。
これはスクリプトの書き方の問題で、mu4e が組み立てる `From` は引用符付きになる（実際に mu4e から送ったメールで確かめた）。
iCloud がカンマで 2 つのアドレスと読んだ、という説明は、拒否の理由が引用符だったという結果から自分が推測したもので、Apple の文書では確かめていない。


## 届いたメールの本文が化けた {#届いたメールの本文が化けた}

その最初のスクリプトで送った日本語のテストメールは、work 側で本文が化けた。ヘッダーは `charset=utf-8` なのに、本文は ISO-2022-JP のまま送られていた。

```text
Content-Type: text/plain; charset=utf-8
...
ty07 $B$NAw?.@_Dj$N%F%9%H$G$9!#(B
```

これもスクリプトの問題で、文字コードを決めない作業用バッファーの内容をそのまま送ったためだ。
mu4e が通る処理（ `message-mode` の `message-encode-message-body` ）を、何も読み込まない Emacs（ `-Q` ）で送らずに通すと、宣言と本文が合っていた。

```text
Subject: =?iso-2022-jp?B?GyRCRnxLXDhsJE43b0w+JUYlOSVIGyhC?=
MIME-Version: 1.0
Content-Type: text/plain; charset=iso-2022-jp
```

実際に mu4e から日本語で送ったメールは、化けずに届いた。


## デーモンの送信が止まる {#デーモンの送信が止まる}

Emacs のデーモンをウィンドウなしで再起動したあと、同じ方法で送ろうとすると、コマンドが返ってこなくなった。
`~/.authinfo.gpg` の復号にパスフレーズが要り、その入力欄が、ウィンドウのないデーモンの中で出ていたのだと思う。
入力欄を実際に見て確かめたわけではないので、推測だ。この場合は、デーモンを再起動し、パスワードのファイルを直接読む別の方法で送り直した。
通常は、先に `emacsclient -c` でフレームを出してから送れば、入力欄が見えるはずだ。


## 添付は inline で送られていた {#添付は-inline-で送られていた}

添付付きのメールを送ると、 `a.c` という C のソースが、添付ではなく本文の続きとして送られていた。

```text
Content-Type: text/plain
Content-Disposition: inline; filename=a.c
```

`mml-content-disposition-alist` の標準では、 `text/*` が `inline` になる。同じ操作で付けた PDF は `attachment` だった。
全部を添付にしたかったので、設定を次のようにした。

```emacs-lisp
mml-content-disposition-alist '((t . "attachment"))
```

何も読み込まない Emacs で、 `a.c` が `attachment` になることを確かめてある。日本語のファイル名の PDF は、受け取った側で元のファイルと同じ内容だった（バイト列を比べた）。


## 「Client host rejected: Access denied」 {#client-host-rejected-access-denied}

添付付きのメールを送ろうとしたとき、一度だけ、サーバーに断られた。

```text
Sending failed: 554 5.7.1 <unknown[xxx.xxx.xxx.xxx]>: Client host rejected: Access denied
```

そのあと、同じ IP からの SMTP の確認（ログインと宛先の指定まで、本文は送らない）を、iCloud と職場のサーバーの両方で試したが、どちらも通った。
同じ下書きを再送すると、そのまま届いた。つまり、一時的な拒否に見えるが、どちらのサーバーが、何を理由に断ったのかは分からない。


## work の同期でも 1 つ引っかかった {#work-の同期でも-1-つ引っかかった}

ty07 とは別に、work も同期し直した。すると、サーバーにもう無いフォルダーで止まった。

```text
Error: channel work: far side box Sent Messages cannot be opened anymore.
```

サーバー側の一覧には `Sent` があるが、トップの `Sent Messages` は無かった。手元の同期の記録だけが残っていたことになる。
`Patterns` に `!"Sent Messages"` を足して外した。手元の 62 通はそのまま残してある。


## 送信済みの控えがごみ箱に入っていた件 {#送信済みの控えがごみ箱に入っていた件}

ty07 で送ったテストメール 2 通の控えが、 `/ty07/Sent Messages` ではなく `/ty07/Trash` にあった（フラグは `S` と `T=）。
mu4e の既定は、控えを =Sent Messages` に保存する動きで、画面の `Fcc` も `/ty07/Sent Messages/...` を指していた。
そのあとにもう 1 通、何も触らずに送ると、控えは `Sent Messages` に入った。
`T` のフラグは、保存のときではなく、削除の操作で付く印だ。なので、手で削除したのだろうと考えているが、その操作を見たわけではなく、確かめていない。
2 通は `Sent Messages` に戻してある。


## 残っていること {#残っていること}

-   ty07 は受信専用の同期なので、送った控えはこの Mac の `Sent Messages` にしか残らず、iCloud には上がらない。
-   時間切れ（初回の取得）と `Client host rejected` の原因は、調べていない。
-   設定は、[ac1965/.emacs.d](https://github.com/ac1965/.emacs.d) の `org/personal.org` にある。受信の `~/.mbsyncrc` は、リポジトリの管理外だ。

（追記 2026-12-29） Apple が公開している[iCloud メールのサーバー設定](https://support.apple.com/en-us/102525)も、IMAP は `imap.mail.me.com` の993番（SSL）、SMTP は `smtp.mail.me.com` の587番（STARTTLS か TLS）で、どちらもアプリ用パスワードを使う。ユーザー名の扱いは二つで違い、SMTP はメールアドレス全体、IMAP は通常 @ より前の部分で、つながらなければ全体を試す、と案内されている。これは `@icloud.com` を例にした説明なので、カスタムドメインでは本文の設定のように、実際につながる形を確かめるのがよい。
