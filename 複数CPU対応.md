MinCamlはsparcやx86、PowerPC等に対応しています。
同じような事をやってみたい。

Unicornはある程度実現出来る。

## Unicorn

ユニコーンを使って色々簡単な実験をして見ると良さそうです。
アセンブラがないと不便です。
rasm2を使うと良さそうです。
rasm2にアセンブラがある、CPUで色々やってみると良さそうという事ですね。
まずは、x86なり、x86_64で何かやってみろと。

## MinCamlの発展バージョンを考える。

- クロージャ変換後に最適化する。
- mem2reg作る。
- GCのためのスタックマップ生成する。
- C++ではなく、関数型言語で奇麗に書く。

## 構文の検討

- LLVMの構文

	LLVMの構文を使えば、LLVM互換を詠える。
	ラベルから、ベーシックブロックを作るのが面倒である。

- MinCamlの構文

	関数をなくした場合の構文を考えないと行けない。goto文なのか、ベーシックブロックになるのか、、、。ベーシックブロックはΦノードですよね、、、。

## MinCamlの再帰関数ループは末尾再帰はループに変わるけど、ループごとに関数呼び出しになり、インライン展開されにくい。

２重ループだと関数呼び出しが結構ある。

MinCamlの場合はループは再帰呼び出し的に書かれたまま、最後まで行く。

ループは、再帰呼び出しで書く必要があるのだけど、最終的に関数呼び出しが無くならないのではないだろうか？

その辺を検証してみるとよさそうだ。

例えば、ループして合計を求め、それを10個足すとする。

	var n = 0;
	for(var i = 0; i < 10; i++) {
		n = n + i;
	}
	console.log(n)

のような問題があった場合に、Mincamlでどうなるのだろう。

OCamlで書くと、

	let n =
		let i = 10 in
		let rec loop j r =
			if (j >= i) then r
			else loop(j+1)(j+r)
		in loop 0 0
	in print_int n

MinCamlでは以下のようにコンパイルされます。


	.data
	.balign	8
	.text

loop.8がループ関数で、

	loop.8:
		movl	4(%edi), %ecx
		cmpl	%eax, %ecx
		jg	jle_else.20
		movl	%ebx, %eax
		ret

ループ終わったらリターンします。

	jle_else.20:
		movl	%eax, %ecx
		addl	$1, %ecx
		addl	%eax, %ebx
		movl	%ecx, %eax
		jmp		*(%edi)

末尾再帰呼び出しはジャンプ命令になっています。

	.globl	min_caml_start
	min_caml_start:
	.globl	_min_caml_start
	_min_caml_start: # for cygwin
		pushl	%eax
		pushl	%ebx
		pushl	%ecx
		pushl	%edx
		pushl	%esi
		pushl	%edi


		pushl	%ebp
		movl	32(%esp),%ebp
		movl	36(%esp),%eax
		movl	%eax,min_caml_hp
		movl	$10, %eax
		movl	min_caml_hp, %edi
		addl	$8, min_caml_hp

$loop.8は%ebxに保存して、0(%edi)に保存して、

		movl	$loop.8, %ebx
		movl	%ebx, 0(%edi)
		movl	%eax, 4(%edi)
		movl	$0, %eax
		movl	$0, %ebx

メモリ呼び出してます。

		call	*(%edi)
		call	min_caml_print_int
		popl	%ebp
		popl	%edi
		popl	%esi
		popl	%edx
		popl	%ecx
		popl	%ebx
		popl	%eax
		ret

つまり、ループは関数呼び出しになっています。

ループは、一度関数呼び出しになるのです。残念な事に。

inline展開していって計算が終わればループの関数は消えますが、1度、2度のinline展開は計算結果が求まらないのです。

で、何が言いたいのかというと、ループの展開した方が良いよなと。それはアセンブラになってからでも遅くない。
というか、アセンブラレベルに落ちてからさらに、最適化してもいいんじゃないのかという話ですね。
特に、構文として使っている高階関数は展開してしかるべきだろうというか、inline関数は展開しましょう。って感じですね。

## MinCamlのアセンブラ出力を受け取るような構文を考える。


if文は許し、関数呼び出しの形でΦノードを表す。関数呼び出しではなく、gotoで書く。

	let n =
		let i = 10 in
		let rec loop j r =
			if (j >= i) then r
			else goto loop(j+1)(j+r)
		in loop 0 0
	in print_int n

末尾再帰はgotoになったけど、ループの終わりと計算結果をどうするのと言うと例えば、breakとgotoで書きましょう。

	let n =
		let i = 10 in
		let rec loop j r =
			if (j >= i) then break r
			else goto loop(j+1)(j+r)
		in goto loop 0 0
	in print_int n

最初にgotoで0 0で始まり、gotoで loopして、最後 breakで抜けますループ構文です。


http://stackoverflow.com/questions/4456926/inlining-algorithm

GHCでどうとか、PEG、EPEG等があり、LLVMでの提案もあったりJVMの最適化の提案もあるようだ。

http://www.ocamlpro.com/blog/2013/05/24/optimisations-you-shouldn-t-do.html

OCamlについて

https://ocaml.org/learn/tutorials/performance_and_profiling.ja.html

色々みると、末尾再帰なループのインライン展開は面倒くさいんだな。
