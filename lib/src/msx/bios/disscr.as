; disscr.as - MSX BIOS disable screen wrapper
;
; void disscr(void)
;   Disable screen display (blank screen)
;
; BIOS entry: 0x0041
;

	psect	text

	global	_disscr

BIOS_DISSCR	equ	0041h

_disscr:
	call	BIOS_DISSCR
	ret

	end
