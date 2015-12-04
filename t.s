	.literal16
	.align	4
_caml_negf_mask:	.quad   0x8000000000000000, 0
	.align	4
_caml_absf_mask:	.quad   0x7FFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF
	.data


	.globl	_camlT__data_begin
_camlT__data_begin:

	.text
	.globl	_camlT__code_begin
_camlT__code_begin:
	nop
	.data
	.quad	768
	.globl	_camlT

_camlT:
	.data
	.quad	4087

_camlT__1:
	.quad	_caml_curry2
	.quad	5
	.quad	_camlT__loop_1010



	.text
	.align	4

## これが関数の開始位置

	.globl	_camlT__loop_1010
_camlT__loop_1010:
	.cfi_startproc
.L101:
	cmpq	$21, %rax # 10との比較なのだけど、一番したにビットがたっていてこれはポインタではない事を表す。
	jl	.L100 # ジャンプ
	movq	%rbx, %rax # %rbxが答えだ。
	ret
	.align	2
.L100:
	leaq	-1(%rax, %rbx), %rbx
	addq	$2, %rax
	jmp	.L101
	.cfi_endproc
	.text
	.align	4


	.globl	_camlT__entry
_camlT__entry:
	.cfi_startproc
	subq	$8, %rsp
	.cfi_adjust_cfa_offset	8
.L102:
	movq	$1, %rbx # 0の意味
	movq	$1, %rax # 0の意味
	call	_camlT__loop_1010
	# 答えは%raxに入っている。
.L103:
	call	_camlPervasives__string_of_int_1143
.L104:
	movq	%rax, %rbx
	movq	_camlPervasives@GOTPCREL(%rip), %rax
	movq	184(%rax), %rax
	call	_camlPervasives__output_string_1198
.L105:
	movq	$1, %rax
	addq	$8, %rsp
	.cfi_adjust_cfa_offset	-8
	ret
	.cfi_adjust_cfa_offset	8
	.cfi_endproc
	.data
	.text
	nop



	.globl	_camlT__code_end
_camlT__code_end:


	.data
	.globl	_camlT__data_end
_camlT__data_end:
	.long	0


	.globl	_camlT__frametable
_camlT__frametable:
	.quad	3
	.quad	.L105
	.word	17
	.word	0
	.align	3
	.set	L$set$1, (.L106 - .) + 0xe0000000
	.long L$set$1
	.long	0x1a1120
	.quad	.L104
	.word	17
	.word	0
	.align	3
	.set	L$set$2, (.L106 - .) + 0xe0000000
	.long L$set$2
	.long	0x1a1270
	.quad	.L103
	.word	16
	.word	0
	.align	3
.L106:
	.asciz	"pervasives.ml"
	.align	3
