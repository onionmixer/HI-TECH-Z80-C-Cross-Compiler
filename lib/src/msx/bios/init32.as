; init32.as - MSX BIOS SCREEN 1 (32x24 text) initialization
;
; void init32(void)
;   Initialize SCREEN 1 (32 column text mode)
;
; BIOS entry: 0x006F
;

	psect	text

	global	_init32

BIOS_INIT32	equ	006Fh

_init32:
	call	BIOS_INIT32
	ret

	end
