; chput.as - MSX BIOS character output wrapper
;
; void chput(char c)
;   Output a character to the screen
;
; BIOS entry: 0x00A2
; Input: A = character to output
;

	psect	text

	global	_chput

BIOS_CHPUT	equ	00A2h

_chput:
	pop	de		; Return address
	pop	hl		; Character in L
	push	hl
	push	de
	ld	a,l		; Character to A
	call	BIOS_CHPUT
	ret

	end
