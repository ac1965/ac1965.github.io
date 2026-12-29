+++
title = "Guruplug 届くまでにやったこと"
author = ["YAMASHITA Takao"]
date = 2010-04-14T23:31:00+09:00
lastmod = 2026-12-29T15:27:59+09:00
tags = ["Guruplug", "Crossdev"]
categories = ["Tech"]
draft = false
+++

## guruplug が届く前に環境を作っておこう {#guruplug-が届く前に環境を作っておこう}


## 1日目 {#日目}

クロスコンパイル環境やルートファイルシステムまわりの作業メモ。GuruPlug Wiki (リンク切れ: `http://www.plugcomputer.org/plugwiki/index.php/GuruPlug%22`) に自分なりの補足を加えたものも含んでいる。


### 参考にしたポイント {#参考にしたポイント}

-   [Cross build environment](https://wiki.gentoo.org/wiki/Cross_build_environment) (当時の cross-development のURLはリンク切れ)
-   Building Kernel (リンク切れ: `http://computingplugs.com/index.php/Building_a_custom_kernel`)
-   GuruPlug (リンク切れ: `http://www.plugcomputer.org/plugwiki/index.php/GuruPlug`)

クロスコンパイルは [GNU Hurd](http://www.gnu.org/software/hurd/) で遊んで以来ずっと触っていなかったけれど、Gentoo だとかなり楽にできる。


### クロスコンパイル環境のセットアップ {#クロスコンパイル環境のセットアップ}

```sh
sudo emerge -av portage-utils crossdev
sudo crossdev armv5tel-softfloat-linux-gnueabi
```


### U-Boot とカーネルセットアップ {#u-boot-とカーネルセットアップ}

ここは Wiki に書いてあるとおりに進めればOK。最後に mkimage を PATH の通っているところにコピーしておくのを忘れずに。これをやらないとカーネル（uImage）のビルドでこけてしまう。

```sh
sudo git clone git://git.denx.de/u-boot-marvell.git u-boot-marvell.git
cd u-boot-marvell.git
sudo git checkout -b testing origin/testing
sudo make mrproper
sudo make guruplug_config
sudo make u-boot.kwb CROSS_COMPILE=armv5tel-softfloat-linux-gnueabi-
sudo cp tools/mkimage /usr/bin
sudo wget http://www.plugcomputer.org/plugwiki/images/8/81/Guruplug-patchset.tar.bz2
sudo tar xfj Guruplug-patchset.tar.bz2
sudo git clone git://git.kernel.org/pub/scm/linux/kernel/git/stable/linux-2.6.33.y.git
for p in guruplug-patchset/*; do sudo patch -p1 -E -d linux-2.6.33.y.git < $p; done
cd linux-2.6.33.y.git
sudo make CROSS_COMPILE=armv5tel-softfloat-linux-gnueabi- ARCH=arm clean
sudo make CROSS_COMPILE=armv5tel-softfloat-linux-gnueabi- ARCH=arm guruplug_defconfig
sudo make CROSS_COMPILE=armv5tel-softfloat-linux-gnueabi- ARCH=arm uImage
sudo make CROSS_COMPILE=armv5tel-softfloat-linux-gnueabi- ARCH=arm modules
sudo make CROSS_COMPILE=armv5tel-softfloat-linux-gnueabi- ARCH=arm modules_install INSTALL_MOD_PATH=/usr/armv5tel-softfloat-linux-gnueabi
```

注: 上のコマンドのうち、Guruplug-patchset.tar.bz2 と linux-2.6.33.y.git の取得先はリンク切れ。


### mtd-utilsのセットアップ {#mtd-toolsのセットアップ}

git リポジトリ（git://git.infradead.org/mtd-utils.git）を使ってみることにする。ubifs でルートファイルシステムを構築するための準備。

```sh
sudo ebuild /usr/portage/sys-fs/mtd-utils/mtd-utils-99999999.ebuild compile
sudo ebuild /usr/portage/sys-fs/mtd-utils/mtd-utils-99999999.ebuild merge
sudo ebuild /usr/portage/sys-fs/mtd-utils/mtd-utils-99999999.ebuild clean
```


### ルートファイルシステムのセットアップ {#ルートファイルシステムのセットアップ}

crossdev で作ったクロスコンパイラで基本システム（stage1）を構築しようとしたところ、 `cpio` のコンパイルで失敗してしまった。

今日は眠いのでここまでにしておく。

```sh
cd /usr/armv5tel-softfloat-linux-gnueabi
mkdir etc
cd etc
ln -s /usr/portage/profiles/default/linux/arm/10.0 make.profile
cp /tmp/make.conf-arm make.conf
armv5tel-softfloat-linux-gnueabi-emerge -av @system
```

-   参考：/usr/armv5tel-softfloat-linux-gnueabi/etc/make.conf

あくまで自分の環境用の設定なので、同じ内容にする必要はない。ROOT="..." のデフォルトは "/" なので、きちんと指定しておかないと上書きされてしまうので注意。あと、クロスコンパイルの場合は CBUILD の指定も必要になる。

{{<details "/usr/armv5tel-softfloat-linux-gnueabi/etc/make.conf" >}}
```
  # NEVER change this
  CHOST="armv5tel-softfloat-linux-gnueabi"
  CBUILD=i686-pc-linux-gnu
  ARCH="arm"
  ROOT=/usr/${CHOST}/
  ACCEPT_KEYWORDS="arm ~arm"

  # You can edit these.
  USE="-X -cdr -kde -gnome -qt -gtk -fortran -opengl -quicktime -cups \
          -tcpd -apache -gpm -slang nls cjk \
          -alsa -xscreensaver \
          ssl userlocales apache2 sasl nptl nptlonly threads unicode utf8 \
          bzip2 crypt loop-aes mysql mysqli sqlite xmlrpc bash-completion \
          idn glibc-omitfp \
          dvd dvdr cdda cddb \

          mp3 vorbis wavepack wma mpeg ogg rtsp x264 win32codecs libv4l2 v4l2 v4l \
          wifi bluetooth curl git -dso subversion lzma"

  APACHE2_MODULES=" \
          auth auth_basic authz_user authz_host authn_dbd authz_dbd dbd \
          alias filter deflate mime mime_magic expires headers unique_id \
          vhost_alias rewrite log_config logio env setenvif autoindex dir \
          proxy proxy_http dav dav_fs \
          "
  APACHE2_MPMS="worker"

  # Think twice about editing these.
  MAKEOPTS="-j5"
  CFLAGS="-Os -march=armv5te -pipe -fomit-frame-pointer"
  CXXFLAGS="${CFLAGS}"

  #FEATURES="distcc parallel-fetch userfetch userpriv"
  FEATURES="parallel-fetch userfetch userpriv buildpkg"

  PORTAGE_TMPDIR="/var/tmp/cross"
  BUILD_PREFIX="${PORTAGE_TMPDIR}"

  GENTOO_MIRRORS="http://gentoo.gg3.net/"

  ACCEPT_LICENSE="*"
```
{{</details >}}

注: make.conf の GENTOO_MIRRORS に指定している gentoo.gg3.net はリンク切れ。


## 2日目 {#日目-1}


### cpioのコンパイルエラーは stat(2) の引数が指定されていなかっただけだった {#cpioのコンパイルエラーはstat2-の引数が指定されていなかっただけだった}

野良ebuildを挟んで解決。

-   src/filetypes.h の patch

<!--listend-->

```text
diff -urN cpio-2.11-/src/filetypes.h cpio-2.11/src/filetypes.h
--- cpio-2.11-/src/filetypes.h  2010-04-15 18:03:16.639694128 +0900
+++ cpio-2.11/src/filetypes.h   2010-04-15 18:04:03.545691921 +0900
@@ -82,4 +82,4 @@
 #define lstat stat
 #endif
 int lstat ();
-int stat ();
+int stat (const char *path, struct stat *buf);
```


### 野良ebuild cpio-2.11-r1.ebuild {#野良ebuild-cpio-2.11-r1.ebuild}

{{<details "cpio-2.11-r1.ebuild">}}
```
# Copyright 1999-2010 Gentoo Foundation
# Distributed under the terms of the GNU General Public License v2
# $Header: /var/cvsroot/gentoo-x86/app-arch/cpio/cpio-2.11.ebuild,v 1.1 2010/03/15 07:52:11 vapier Exp $

inherit eutils

EAPI="2"

DESCRIPTION="A file archival tool which can also read and write tar files"
HOMEPAGE="http://www.gnu.org/software/cpio/cpio.html"
SRC_URI="mirror://gnu/cpio/${P}.tar.bz2"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="~alpha ~amd64 ~arm ~hppa ~ia64 ~m68k ~mips ~ppc ~ppc64 ~s390 ~sh ~sparc ~sparc-fbsd ~x86 ~x86-fbsd"
IUSE="nls"

src_configure() {
    econf \
        $(use_enable nls) \
        --bindir=/bin \
        --with-rmt=/usr/sbin/rmt \
        || die
}

src_install() {
    emake install DESTDIR="${D}" || die
    dodoc ChangeLog NEWS README
    rm "${D}"/usr/share/man/man1/mt.1 || die
    rmdir "${D}"/usr/libexec || die
}

src_unpack() {
    unpack ${A}
    cd "${S}"
    epatch "${FILESDIR}"/${P}-filetypes.patch
}
```
{{</details>}}


## 3日目 {#日目-2}


### クロス環境での stage1 がエラーで出来ていない状態 {#クロス環境での-stage1-がエラーで出来ていない状態}

肝心の GuruPlug 本体がまだ届いていないので、焦らずゆっくり進めることにする。あとで distcc を使ってホストマシン側でコンパイルできるように、クロスコンパイル環境を作り直しておこう。

一度クロス環境を消して、ホスト環境とバージョンを合わせておくことにする。

SYSROOT を検索する必要があるため、binutils は 2.19.51.0.12 より新しいものにする。参考：<http://bugs.gentoo.org/275666>

```sh
sudo crossdev --clean armv5tel-softfloat-linux-gnueabi
sudo emerge -p binutils linux-headers gcc glibc
....
[ebuild   R   ] sys-devel/binutils-2.20.1
[ebuild   R   ] sys-kernel/linux-headers-2.6.29
[ebuild   R   ] sys-devel/gcc-4.3.3-r2
[ebuild   R   ] sys-libs/glibc-2.9_p20081201-r2
...
sudo crossdev -t armv5tel-softfloat-linux-gnueabi \
    --b 2.20.1 \
    --k 2.6.29 \
    --g 4.3.3-r2 \
    --l 2.9_p20081201-r2 \
    --ex-gdb
```


## 4日目 {#日目-3}


### クロスコンパイル環境で ARM(armv5tel)用の gentoo stage1 ができたので動作確認をした {#クロスコンパイル環境で-armarmv5tel用の-gentoo-stage1-ができたので動作確認をした}

perl と Linux-PAM についてはクロスコンパイルがうまくいかなかったので、こちらは別途自分で用意することにする。


### [Embedded Handbook](https://wiki.gentoo.org/wiki/Embedded_Handbook) (当時のURLはリンク切れ) {#httpwww.gentoo.orgprojenbaseembeddedhandbookpart1chap5}

 {{<details "QEMU の user-mode + binfmt + chroot で動作確認をした">}}
 ```
 # export PS1="(`uname -m`:\W) "
(i684:/ ) USE="static" emerge --buildpkg --oneshot qemu-user
(i684:/ ) ROOT=/usr/armv5tel-softfloat-linux-gnueabi emerge --usepkgonly qemu-user
(i684:/ ) cat qemu-wrapper.c
#include <stdio.h>
#include <unistd.h>

int main(int argc, char **argv, char **envp) {
    char *newargv[argc + 3];

    newargv[0] = argv[0];
    newargv[1] = "-cpu";
    newargv[2] = "cortex-a8";

   memcpy(&newargv[3], &argv[1], sizeof(*argv) * (argc - 1));
   newargv[argc + 2] = NULL;
   return execve("/usr/bin/qemu-arm", newargv, envp);
}
(i684:/ ) gcc -static qemu-wrapper.c -o qemu-wrapper
(i684:/ ) cp qemu-wrapper /usr/armv5tel-softfloat-linux-gnueabi
(i684:/ ) [ -d /proc/sys/fs/binfmt_misc ] || modprobe binfmt_misc
(i684:/ ) [ -f /proc/sys/fs/binfmt_misc/register ] || \
mount binfmt_misc -t binfmt_misc /proc/sys/fs/binfmt_misc
(i684:/ ) echo ':arm:M::\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x28\x00:\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:/qemu-wrapper:' > /proc/sys/fs/binfmt_misc/register
(i684:/ ) cat /proc/sys/fs/binfmt_misc/arm
enabled
interpreter /qemu-wrapper
flags:
offset 0
magic 7f454c4601010100000000000000000002002800
mask ffffffffffffff00fffffffffffffffffeffffff
(i684:/ ) [ -d /usr/armv5tel-softfloat-linux-gnueabi/usr/portage ] || \
install -d /usr/armv5tel-softfloat-linux-gnueabi/usr/portage
(i684:/ ) [ -d /usr/armv5tel-softfloat-linux-gnueabi/proc ] || \
install -d /usr/armv5tel-softfloat-linux-gnueabi/proc
(i684:/ ) [ -d /usr/armv5tel-softfloat-linux-gnueabi/sys ] || \
install -d /usr/armv5tel-softfloat-linux-gnueabi/sys
(i684:/ ) mount --bind /usr/portage /usr/armv5tel-softfloat-linux-gnueabi/usr/portage
(i684:/ ) mount --bind /proc /usr/armv5tel-softfloat-linux-gnueabi/proc
(i684:/ ) mount --bind /sys /usr/armv5tel-softfloat-linux-gnueabi/sys
(i684:/ ) chroot /usr/armv5tel-softfloat-linux-gnueabi /bin/busybox mdev -s
(i684:/ ) chroot /usr/armv5tel-softfloat-linux-gnueabi /bin/bash --login
# export PS1="(`uname -m`:chroot:\W) "
(arm:chroot: /) env-update
(arm:chroot: /) exit
(i684:/ ) umount /usr/armv5tel-softfloat-linux-gnueabi/sys
(i684:/ ) umount /usr/armv5tel-softfloat-linux-gnueabi/proc
(i684:/ ) umount /usr/armv5tel-softfloat-linux-gnueabi/usr/portage
(i684:/ ) umount /proc/sys/fs/binfmt_misc
```
{{</details>}}

（追記 2026-12-29）全体の流れをまとめると、まず crossdev で ARM 向けのクロスコンパイラを用意し、次に U-Boot とカーネル、最後にルートファイルシステムを作る順番になる。crossdev は、ホスト側の Gentoo の道具立てを使って、別の CPU 向けの環境を組み立てるスクリプト群だ（[Gentoo Wiki: Crossdev](https://wiki.gentoo.org/wiki/Crossdev)）。stage1 は、そこから先を組み立てるための道具一式が入った、ごく基本的なシステムを指す（[Gentoo Wiki: Stage file](https://wiki.gentoo.org/wiki/Stage_file)）。
