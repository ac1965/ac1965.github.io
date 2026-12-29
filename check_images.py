#!/usr/bin/env python3
"""Hugo の出力にある <img> が、実際にあるファイルを指しているかを調べる。

使い方: python3 check_images.py <Hugo の出力ディレクトリ>

対象は <img> の src のうち、自サイトのものだけ。外部の画像と data: は調べない。
見つからない画像があれば一覧を出して、終了コード 1 で終わる。
"""

import html.parser
import pathlib
import sys
import urllib.parse

SITE_HOSTS = ("ty07.net", "www.ty07.net")


class ImageCollector(html.parser.HTMLParser):
    def __init__(self):
        super().__init__()
        self.sources = []

    def handle_starttag(self, tag, attrs):
        if tag == "img":
            self.sources.append(dict(attrs).get("src") or "")


def main():
    if len(sys.argv) != 2 or not pathlib.Path(sys.argv[1]).is_dir():
        print("使い方: check_images.py <Hugo の出力ディレクトリ>", file=sys.stderr)
        return 2
    out = pathlib.Path(sys.argv[1])
    checked = 0
    missing = set()
    for page in out.rglob("*.html"):
        collector = ImageCollector()
        collector.feed(page.read_text(encoding="utf-8"))
        for src in collector.sources:
            url = urllib.parse.urlsplit(src)
            if url.scheme == "data" or (url.netloc and url.netloc not in SITE_HOSTS):
                continue
            checked += 1
            path = urllib.parse.unquote(url.path)
            base = out if path.startswith("/") else page.parent
            if not path or not (base / path.lstrip("/")).is_file():
                missing.add((str(page.relative_to(out)), src))
    if checked == 0:
        print("check_images: 調べる画像がありません。出力先を確認してください", file=sys.stderr)
        return 2
    for page, src in sorted(missing):
        print(f"[image] {page}: {src}")
    print(f"check_images: {checked} 件を確認、参照切れ {len(missing)} 件")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
