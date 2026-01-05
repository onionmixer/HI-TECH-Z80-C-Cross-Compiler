; inigrp.as - MSX BIOS SCREEN 2 (256x192 graphics) initialization
;
; void inigrp(void)
;   Initialize SCREEN 2 (256x192 graphics mode)
;
; BIOS entry: 0x0072
;

	psect	text

	global	_inigrp

BIOS_INIGRP	equ	0072h

_inigrp:
	call	BIOS_INIGRP
	ret

	end
