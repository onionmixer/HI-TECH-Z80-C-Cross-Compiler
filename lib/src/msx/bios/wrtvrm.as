; wrtvrm.as - MSX BIOS VRAM write wrapper
;
; void wrtvrm(unsigned addr, int data)
;   Write a byte to VRAM
;
; BIOS entry: 0x004D
; Input: HL = VRAM address, A = data
;

	psect	text

	global	_wrtvrm

BIOS_WRTVRM	equ	004Dh

_wrtvrm:
	pop	de		; Return address
	pop	hl		; VRAM address
	pop	bc		; Data in C
	push	bc
	push	hl
	push	de
	ld	a,c		; Data to A
	call	BIOS_WRTVRM
	ret

	end
