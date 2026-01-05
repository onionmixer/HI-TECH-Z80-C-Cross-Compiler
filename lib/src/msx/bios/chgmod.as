; chgmod.as - MSX BIOS screen mode change wrapper
;
; void chgmod(int mode)
;   Change screen mode (0-3 for MSX1, 0-8 for MSX2)
;
; BIOS entry: 0x005F
; Input: A = screen mode
;

	psect	text

	global	_chgmod

BIOS_CHGMOD	equ	005Fh

_chgmod:
	pop	de		; Return address
	pop	hl		; Mode in L
	push	hl
	push	de
	ld	a,l		; Mode to A
	call	BIOS_CHGMOD
	ret

	end
