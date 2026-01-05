; enascr.as - MSX BIOS enable screen wrapper
;
; void enascr(void)
;   Enable screen display
;
; BIOS entry: 0x0044
;

	psect	text

	global	_enascr

BIOS_ENASCR	equ	0044h

_enascr:
	call	BIOS_ENASCR
	ret

	end
