; initxt.as - MSX BIOS SCREEN 0 (40x24 text) initialization
;
; void initxt(void)
;   Initialize SCREEN 0 (40 column text mode)
;
; BIOS entry: 0x006C
;

	psect	text

	global	_initxt

BIOS_INITXT	equ	006Ch

_initxt:
	call	BIOS_INITXT
	ret

	end
