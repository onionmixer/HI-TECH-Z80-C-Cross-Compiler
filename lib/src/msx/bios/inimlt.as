; inimlt.as - MSX BIOS SCREEN 3 (64x48 multicolor) initialization
;
; void inimlt(void)
;   Initialize SCREEN 3 (64x48 multicolor mode)
;
; BIOS entry: 0x0075
;

	psect	text

	global	_inimlt

BIOS_INIMLT	equ	0075h

_inimlt:
	call	BIOS_INIMLT
	ret

	end
