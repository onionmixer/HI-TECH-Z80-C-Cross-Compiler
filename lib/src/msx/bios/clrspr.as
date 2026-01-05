; clrspr.as - MSX BIOS clear sprites wrapper
;
; void clrspr(void)
;   Clear all sprite patterns and hide all sprites
;
; BIOS entry: 0x0069
;

	psect	text

	global	_clrspr

BIOS_CLRSPR	equ	0069h

_clrspr:
	call	BIOS_CLRSPR
	ret

	end
