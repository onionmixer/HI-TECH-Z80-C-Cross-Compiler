; posit.as - MSX BIOS cursor position wrapper
;
; void posit(int x, int y)
;   Set cursor position (1-based coordinates)
;
; BIOS entry: 0x00C6
; Input: H = X position (column), L = Y position (row)
;

	psect	text

	global	_posit

BIOS_POSIT	equ	00C6h

_posit:
	pop	de		; Return address
	pop	hl		; X in L (first arg)
	ld	h,l		; X to H
	pop	bc		; Y in C (second arg)
	ld	l,c		; Y to L
	push	bc
	push	hl
	push	de
	; Now H=X, L=Y as required by BIOS
	call	BIOS_POSIT
	ret

	end
