+++
title = "サイバー攻撃を追う"
author = ["YAMASHITA Takao"]
date = 2026-11-15T23:02:00+09:00
lastmod = 2026-12-29T17:36:35+09:00
tags = ["track-cyberattack", "cyberattack"]
categories = ["Teck"]
draft = false
cover = ""
+++

## 結論 {#結論}

2026年10月のサイバー攻撃は、情報の「量」より「出典の質」が問題になる。
そこで、攻撃1件を、出典と確度の付いた主張の台帳として整理する Claudeのスキル（track-cyberattack）を試した。
題材は、IDCフロンティアのIDCFクラウドへのランサムウェア攻撃である。
結果として、時系列、被害、ATT&amp;CK対応、帰属を含む追跡ダッシュボードとWord報告書が、同じデータから作れた。
一方で、公式報告の原文を読めなかったため、主張の多くは「Reported（単一の発信元）」に留まった。
この限界も含めて記録する。


## 最近の攻撃動向（2026年10〜11月） {#最近の攻撃動向-2026年10-11月}

1つの事案を追う前に、直近の動向を一覧にした。
一次情報に当たれたのは、CISAの通知（KEV追加の事実）だけである。
そのほかは報道と集計記事による二次情報で、数値は報道ベースを含む。

| 攻撃手法        | 例                                                                | 確度の目安         |
|-------------|------------------------------------------------------------------|---------------|
| 境界・管理系製品の脆弱性悪用 | 11/9にCISAがGPUStack、FreeSWITCH、OpenSSH、IBM Aspera Faspexの4件をKEVへ追加 | CISA通知（一次）。詳細は二次 |
| XXEによる情報窃取 | Cisco BroadWorksのCVE-2026-20320が11/10にKEV追加                  | 攻撃者像は単一ベンダーの報告で要検証 |
| API不正操作     | JPCERT/CCが10/9に国内組織への不正アクセスで注意喚起               | 報道経由。原文は未確認 |
| ランサムウェア  | IDCフロンティア（10/7）、大阪公立大学（10/6）など                 | 報道ベース         |
| アカウント乗っ取り・第三者経由 | 日本経済新聞社、JALなど                                           | 報道ベース         |

参考:
[CISA: Known Exploited Vulnerabilitiesの追加通知（11/9）](https://content.govdelivery.com/accounts/USDHSCISA/bulletins/4323900)、
[ScanNetSecurity: JPCERT/CC注意喚起の報道](https://scan.netsecurity.ne.jp/article/2026/10/13/56428.html)、
[CM-Alliance: 2026年10月のまとめ](https://www.cm-alliance.com/cybersecurity-blog/biggest-cyber-attacks-data-breaches-ransomware-attacks-october-2026)


## track-cyberattack スキルとは {#track-cyberattack-スキルとは}

名前を付けた攻撃や攻撃キャンペーンを、1つのデータファイル（tracker.json）に整理する。
特徴は、事実をすべて「主張（claim）」として台帳に入れる点である。
各主張には、出典、保存した抜粋の行番号、状態、確度が付く。

-   **状態**: Confirmed、Reported、Actor-asserted、Assessed、Superseded、Unknown の6種類。
-   **裏付けの数え方**: 記事の本数ではなく、最初に報じた発信元（originator）の数で数える。10本の記事が1社の発表を繰り返しても、発信元は1つである。
-   **攻撃者の自己申告**: 犯行声明は Actor-asserted とし、確認とは扱わない。
-   **判断の書き方**: ICD 203の確率表現（likely、unlikely など）と確信度（low、moderate、high）を必ず付ける。
-   **出力**: ダッシュボード、Word報告書、経営向け要約、STIX 2.1、ATT&amp;CK Navigatorレイヤーが、1つのファイルから作られる。このため出力同士が食い違わない。


## 例: IDCフロンティアへのランサムウェア攻撃 {#例-idcフロンティアへのランサムウェア攻撃}


### 何が起きたか（報道ベース） {#何が起きたか-報道ベース}

IDCフロンティアは、IDCFクラウド東日本リージョン1が2026年10月7日午前3時40分ごろに障害を起こし、495の企業・自治体に影響したと発表したと報じられている。
原因は第三者によるランサムウェア攻撃とされる。
影響を受けたのは、tesla、henry、pascal、jouleの4ゾーンである。

| 日付  | 出来事                                   | 出典                                                                          |
|-----|---------------------------------------|-----------------------------------------------------------------------------|
| 10/7  | 障害開始。ネットワーク遮断。ランサムウェアと発表（第2報） | [Impress Cloud Watch](https://www.watch.impress.co.jp/docs/news/2146693.html) |
| 10/8  | 第3報。4ゾーンの顧客データは取り出し・復元が困難な見通し | [Impress Cloud Watch](https://www.watch.impress.co.jp/docs/news/2146931.html) |
| 10/9  | JR東日本が、メール配信用外部サービスの影響とメールアドレス漏えいの可能性を発表 | [JR東日本（PDF）](https://www.jreast.co.jp/press/2026/20261009_ho02.pdf)      |
| 10/15 | JR東日本が更新。外部サービス会社は漏えいなしと判断したと報告 | 同上                                                                          |
| 10/27 | 第7報。原因と再発防止策を発表            | [INTERNET Watch](https://internet.watch.impress.co.jp/docs/news/2151956.html) |

第7報の要点は次のとおり。

-   侵入原因は、認証システムが使うOSSの脆弱性とされる（部品名とCVE番号は、確認できた報道では示されていない）。
-   攻撃者は管理コンソール経由で、仮想化基盤の管理者権限を取得したとされる。
-   顧客データの外部流出の痕跡は確認されていないとされる。
-   ポータル登録情報への不正な照会は、最大71社分。パスワードの不正変更は最大4件。
-   スナップショットから取り出せる顧客は206の利用者。

出典: [@IT: 第7報の報道](https://atmarkit.itmedia.co.jp/ait/articles/2610/29/news044.html)


### ATT&amp;CKへの対応付け {#att-and-ckへの対応付け}

7件の技術に対応付けた。確度はすべて Low 以下である。裏付けが、IDCフロンティア単独の発表に依存するためだ。

| 技術          | 内容                      | 確度 |
|-------------|-------------------------|----|
| T1190         | ポータル認証システムのOSS脆弱性の悪用 | Low |
| 未対応（Unmapped） | 仮想化基盤の管理者権限の取得（手法が非公表） | Low |
| T1213         | ポータル登録情報への不正な照会 | Low |
| T1098         | ログインパスワードの不正変更（類推による対応付け） | Low |
| T1489 / T1486 | 仮想サーバーの停止と暗号化 | Low |
| T1490         | スナップショット消去（攻撃者の主張のみ。推定） | Low |


### 帰属（攻撃者） {#帰属-攻撃者}

攻撃グループ名は、確認できたどの報道にも示されていない。
攻撃者が顧客の画面に出したメッセージは「侵入に7分」「データベース225件の暗号化」などを主張しているが、これは Actor-asserted で、未検証である。
判断としては「現在の報道から攻撃グループを特定できる可能性は very unlikely（low confidence）」と書いた。報道が存在しないことに基づく判断で、確信度を low に留めた。


## スキルで何ができたか {#スキルで何ができたか}

今回の出力は次のとおり。

-   ダッシュボード（8タブ）: 概要、時系列、被害、TTPs、キルチェーン（SOC向け）、帰属、主張と出典、ギャップとアクション。
-   Word報告書と経営向け要約、STIX 2.1、ATT&amp;CK Navigatorレイヤー。
-   検証: 引用38件を保存した抜粋の行と機械的に照合し、エラー0を確認した。

実際の画面は次のとおり（単体HTML版をヘッドレスChromeで撮影）。

{{< figure src="images/idcf-dashboard-overview.png" caption="<span class=\"figure-number\">Figure 1: </span>概要タブ。上部に要約、数値タイル、重要判断（ICD 203の確率表現と確信度、反対方向の最強の根拠）が並ぶ。" >}}

{{< figure src="images/idcf-dashboard-timeline.png" caption="<span class=\"figure-number\">Figure 2: </span>時系列タブ。点の色は主張の状態（Confirmed、Reported など）を表し、日付の長い空白は圧縮して表示される。" >}}

{{< figure src="images/idcf-dashboard-ttps.png" caption="<span class=\"figure-number\">Figure 3: </span>TTPsタブ。フェーズ別の攻撃チェーンと、ATT&amp;CKマトリクス表示。技術IDからATT&amp;CKのページを開ける。" >}}

特に役立ったのは、別の担当が点検する監査工程である。
下書きに対して、次の指摘が出た。

-   JR東日本の障害に関する主張を、2つの発信元で Confirmed としていた。しかし、保存した行は片方の発信元と一致せず、Reported に下げた。
-   ある判断が、確信度の上限を超えていた。
-   「全顧客が停止した」という表現が、出典より強かった。

人が気づきにくいこうした書き過ぎを、チェックリストで拾えた。


## 限界 {#限界}

-   IDCフロンティアの公式報告（第1〜7報）は、取得ツールの許可リスト外で読めなかった。そのため、同社が語ったとされる内容はすべて報道経由である。
-   引用は、取得ツールが抜粋した行との一致を確認したもので、原文ページとの照合ではない。
-   ATT&amp;CKのバージョンは、実行時に確認できていない。
-   日本政府機関の本件に関する発表: 現時点で確認できる信頼性のある情報は存在しません。
-   事案は進行中で、第8報以降で数値や原因の記述が変わる可能性がある。


## まとめ {#まとめ}

出典と確度を1件ずつ付けて整理すると、「分かっていること」と「報道がそう言っているだけのこと」の境目が見える。
IDCフロンティアの事案では、侵入原因も流出なしの結論も、同社の発表に依存していた。
情報の量が増える局面ほど、最初に誰が言ったかを数える作業が効く。


## 参考文献 {#参考文献}

-   [CISA: CISA Adds Four Known Exploited Vulnerabilities to Catalog（2026-11-09）](https://content.govdelivery.com/accounts/USDHSCISA/bulletins/4323900)
-   [Impress Cloud Watch: IDCFクラウドの障害は「ランサムウェア攻撃」が原因（2026-10-08）](https://www.watch.impress.co.jp/docs/news/2146693.html)
-   [Impress Cloud Watch: 第3報（2026-10-08）](https://www.watch.impress.co.jp/docs/news/2146931.html)
-   [INTERNET Watch: 第7報（2026-10-29）](https://internet.watch.impress.co.jp/docs/news/2151956.html)
-   [@IT: IDCFランサムウェア攻撃の全容（2026-10-29）](https://atmarkit.itmedia.co.jp/ait/articles/2610/29/news044.html)
-   [東日本旅客鉄道: メールアドレス等の漏えい可能性について（2026-10-09、10-15更新）](https://www.jreast.co.jp/press/2026/20261009_ho02.pdf)
-   [BleepingComputer: Ransomware attack disrupts Japan's IDCF Cloud](https://www.bleepingcomputer.com/news/security/ransomware-attack-disrupts-japans-idcf-cloud-used-by-govt-clients/)
-   [ScanNetSecurity: JPCERT/CC注意喚起（2026-10-13）](https://scan.netsecurity.ne.jp/article/2026/10/13/56428.html)

（追記 2026-12-29） 表に出てくる KEV は、CISA が「実際に悪用されている」と確認した脆弱性の[カタログ](https://www.cisa.gov/known-exploited-vulnerabilities-catalog)だ。載ったことは悪用があるという事実を示すが、自分の環境が狙われているかや、どの攻撃者が使っているかまでは示さない。台帳に入れるときは、「悪用の事実」と「帰属」を別の主張として分けておくと混ざらない。
