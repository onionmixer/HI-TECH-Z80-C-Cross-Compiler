; zcrtmsx.as - MSX-DOS C Runtime Startup
; Compatible with HI-TECH Z80 C Compiler
; For MSX-DOS 1.x and MSX-DOS 2.x
;
; MSX-DOS is highly compatible with CP/M 2.2:
; - BDOS entry at 0x0005
; - TPA starts at 0x0100
; - Command tail at 0x0080
;
; This file does NOT modify any original HI-TECH C source files

	psect	text,global,pure
	psect	data,global
	psect	bss,global

	psect	text
	defs	100h		; MSX-DOS load address (same as CP/M)

	global	start,_main,_exit,__Hbss,__Lbss,__argc_,startup

start:
	; MS-DOS/MSX-DOS protection header
	; This code displays error message if run under MS-DOS
	defb	0b8h
	jr	1f
	defb	0b8h,00,09h,0bah
	defw	message
	defb	0cdh,21h,0b8h,01h,4ch,0cdh,21h,0,0,0
1:
	; Initialize stack pointer
	; Get TPA top from BDOS entry address at 0x0006
	ld	hl,(6)
	ld	sp,hl

	; Clear BSS section (uninitialized data)
	ld	de,__Lbss	; Start of BSS
	or	a		; Clear carry
	ld	hl,__Hbss	; End of BSS
	sbc	hl,de		; Calculate size
	jr	z,nobss		; Skip if empty
	ld	c,l
	ld	b,h
	dec	bc
	ld	l,e
	ld	h,d
	inc	de
	ld	(hl),0
	ldir			; Clear BSS to zero
nobss:

	; Parse command line arguments
	ld	hl,nularg
	push	hl
	ld	hl,80h		; Command tail buffer
	ld	c,(hl)		; Length of command tail
	inc	hl
	ld	b,0
	add	hl,bc
	ld	(hl),0		; Null-terminate command tail
	ld	hl,81h		; Start of command arguments
	push	hl
	call	startup		; Parse arguments
	pop	bc
	pop	bc
	push	hl		; argv
	ld	hl,(__argc_)
	push	hl		; argc

	; Call main()
	call	_main

	; Exit with return code from main()
	push	hl
	call	_exit

	; Emergency exit via MSX-DOS/CP/M warm boot
	jp	0

	psect	data
nularg:	defb	0
message:
	defm	'MSX-DOS .COM file'
	defb	0dh,0ah,'$',0

	end	start
