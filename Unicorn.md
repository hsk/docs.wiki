# UnicornとRadare2を使ってお手軽にCPUを扱ってみよう。

Unicornは、マルチプラットフォームの軽量なCPUエミュレータです。
よくあるエミュレータはハードウェア構成が複雑であるため大規模になりますが、UnicornはCPUのエミュレーションのみを行うので軽量です。

とはいえ、Unicornの使用例はまだほとんどありません。
ここでは、Unicornを使って幾つかのCPUで簡単な計算を行い、また、入出力を行ってみようと思います。

GCCを使えばマルチプラットフォームなアセンブルを行う事が出来ますが、やはりお手軽ではありません。
軽量なクロスプラットフォームなアセンブラとしてRadare2に含まれているrasm2を使ってみます。

## インストール

    brew install unicorn
    brew install radare2

## アンインストール

    brew uninstall unicorn radare2

## rasm2で使えるCPUリスト

    rasm2 -L

以上のようなコマンドを実行すると、様々なcpuのリストが表示されます。
最初の一文字目がaになっている物が、アセンブル可能なプログラムです。

    a___  32 64      x86.nz      LGPL3   x86 handmade assembler
    ad__  32         x86.olly    GPL2    OllyDBG X86 disassembler
    a___  32         x86.tab     LGPL3   x86 table lookup assembler
    a___  16 32 64   x86.as      LGPL3   Intel X86 GNU Assembler
    a___  16 32 64   x86.nasm    LGPL3   X86 nasm assembler

    adAe  16 32 64   mips        BSD     Capstone MIPS disassembler
    adAe  32 64      mips.gnu    GPL3    MIPS CPU
    adAe  16 32 64   arm         BSD     Capstone ARM disassembler
    adA_  8          z80         NC-GPL2 Zilog Z80

    adA_  32         java        Apache  Java bytecode
    adA_  32 64      dalvik      LGPL3   AndroidVM Dalvik
    adAe  16 32      bf          LGPL3   Brainfuck

    ad__  16         dcpu16      PD      Mojang's DCPU-16
    ad__             rar         LGPL3   RAR VM

x86だと16,32,64bitが使え、mips,arm,z80等が使えそうです。
.gnuが着いている物はGAS形式でアセンブルする事になります。
javaやdalvikも使えたり、Brainfuckも有名です。Mojang's DCPU-16とRAR VMは良くわかりません。

とりあえず、x86,mips,armあたりを扱ってみるのが楽しそうです。

## asm2でx86アセンブラをアセンブルする

とりあえず、以下のようにするとアセンブル出来ます。

    $ rasm2 -a x86.as "inc %ecx; dec %edx"
    414a

バイナリ形式で出力するには以下のようにします。

    $ rasm2 -a x86.as -B "inc %ecx; dec %edx"
    AJ

ファイルをアセンブルしてファイルに出力するには以下のようにします。

    $ echo "inc %ecx; dec %edx" > a.s
    $ rasm2 -f a.s -B > a.bin


## x86でunicornを使う

以下のプログラムは、アセンブルして、結果を読み込み、unicornを使って実行します。
理解しやすくするために、エラー処理は、省略してあります。

```
#include <unicorn/unicorn.h>
#include <stdio.h>
#include <stdlib.h>

// 開始アドレス
#define ADDRESS 0x1000000

int main() {
  uc_engine *uc;
  uc_open(UC_ARCH_X86, UC_MODE_32, &uc); // X86-32bitモード
  // 2MBのメモリをマップする
  uc_mem_map(uc, ADDRESS, 2 * 1024 * 1024, UC_PROT_ALL);

  // アセンブル
  system("echo \"inc ecx\" > a.s");
  system("rasm2 -a x86 -f a.s -B > a.bin");

  // 読み込み
  FILE* fp = fopen("a.bin", "rb");
  fseek(fp, 0, SEEK_END);
  int code_len = ftell(fp); // 長さ取得
  fseek(fp, 0, SEEK_SET);
  char* code = (char*)malloc(code_len);
  fread(code, 1, code_len, fp);
  fclose(fp);

  uc_mem_write(uc, ADDRESS, code, code_len); // メモリに書き出す
  free(code); // メモリ解放

  int r_ecx = 0x1234;     // ECX レジスタの値受け渡し用
  uc_reg_write(uc, UC_X86_REG_ECX, &r_ecx); // レジスタ設定
  uc_emu_start(uc, ADDRESS, ADDRESS + code_len, 0, 0); // 実行する
  uc_reg_read(uc, UC_X86_REG_ECX, &r_ecx); // 結果を読み出す
  uc_close(uc); // 終了
  printf(">>> ECX = 0x%x\n", r_ecx); // 出力
  return 0;
}
```

## rasm2とMIPSを使ってみる

次にMIPSを使ってみましょう。
この例ではマクロとgoto文を使ってエラー処理をきっちりしてみました。
addi at,at,1でatレジスタに1を加えています。
rasm2のMIPSはリトルエンディアンです。

```
#include <unicorn/unicorn.h>
#include <stdio.h>
#include <stdlib.h>

#define ADDRESS 0x1000000

#define run_uc(p,msg) if ((err = p) != UC_ERR_OK) { \
    printf("Failed on " msg " with error returned: %u %s\n", err, uc_strerror(err)); \
    goto end; \
  }

#define run(p, msg) if (p) { printf("Failed on " msg "\n"); goto end; }

int main() {
  FILE* fp = NULL;
  int rc = -1;
  uc_engine *uc = NULL;
  uc_err err;
  int len;
  char* code = NULL;
  int reg_at = 0x1234;

  printf("Emulate mips code\n");

  run(system("rasm2 -a mips -B \"addi at,at,1\" > a.bin"), "rasm2 command");

  run(!(fp = fopen("a.bin", "rb")), "open a.bin");
  fseek(fp, 0, SEEK_END);
  len = ftell(fp);
  fseek(fp, 0, SEEK_SET);
  run(!(code = (char*)malloc(len)),"malloc");
  run(fread(code, 1, len, fp) != len,"fread");

  run_uc(uc_open(UC_ARCH_MIPS, UC_MODE_MIPS32, &uc), "uc_open");
  run_uc(uc_mem_map(uc, ADDRESS, 2 * 1024 * 1024, UC_PROT_ALL), "uc_mem_map");
  run_uc(uc_mem_write(uc, ADDRESS, code, len), "write emulation code to memory");
  run_uc(uc_reg_write(uc, UC_MIPS_REG_AT, &reg_at), "uc_reg_write");
  run_uc(uc_emu_start(uc, ADDRESS, ADDRESS + len, 0, 0), "uc_emu_start");
  run_uc(uc_reg_read(uc, UC_MIPS_REG_AT, &reg_at), "uc_reg_read()");

  printf("Emulation done. Below is the CPU context\n");
  printf(">>> at = 0x%x\n", reg_at);

  rc = 0;
end:
  if (fp != NULL) fclose(fp);
  if (code != NULL) free(code);
  if (uc != NULL) uc_close(uc);
  return rc;
}
```

https://msdn.microsoft.com/ja-jp/library/ms253512(v=vs.90).aspx

http://www21.big.or.jp/~dram/kouza/r3000_ex.html

## 今後

この後、フックを使ってprint命令を実装しようとか考えてました。とりあえず、print命令が作れれば良いかな思っていたわけです。
ところが、rasm2はちょっとしたニーモニックの生成をするのは便利ですが、マクロがイマイチ使え無さそうな作りです。
セクションが使えないとか、後方のデータアドレスを使えないとかで使い辛いのです。
そうなると代わりがありません。gccのクロス環境を作ろうとすると、7shiさんの[最低限のクロスコンパイラの作り方](http://qiita.com/7shi/items/2d44e040bae930d11088)が参考になりますが、お手軽ではなく重量級です。
VMを使ったアプローチ、例えばVMWareやVirtualBox、QEMUやはそれなりの大きなバイナリが必要です。
dockerを使えば、差分ファイルを使う事でより小さく環境を構築し、docker hubで公開されている誰かが作ったクロス環境を持って来て実行出来ます。centos上でmipsのクロスコンパイル環境があり、それを使うとcrossコンパイルも可能です。[thewtex/cross-compiler-linux-ppc64le](https://hub.docker.com/r/thewtex/cross-compiler-linux-ppc64le/)
出力されたバイナリはelfの形式になるのでelfのローダが欲しいとなると、[elf-loader](https://code.google.com/p/elf-loader/)があり、これはc言語でx86のオブジェクトファイルをリンカを使わずに動的にロードしてリンクして使う事が出来ます。しかしこれは、x86, x86_64のみ対応しているようです。[usercorn](https://github.com/lunixbochs/usercorn)はgoで書かれたunicornを使ったelfローダを持ったプログラムですが、ppcのバイナリを動かす事はできませんでした。
LLVMはlldというローダを作ったそうです。[LLVMプロジェクトから新しい高速リンカ「lld」登場](http://news.mynavi.jp/news/2015/12/02/173/) 12/2の話なのでちょっと試せてません。

というように、ちょっと調べてみた感じだと楽に構築できませんでした。

まだ、Unicornは始まったばかりのプロダクトなのですぐ楽にという訳には行きませんでした。
VMで環境を構築してしまわず、Unicornを使ってという訳にはいきませんでした。
