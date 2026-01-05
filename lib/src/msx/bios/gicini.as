; gicini.as - MSX BIOS PSG initialization wrapper
;
; void gicini(void)
;   Initialize PSG and stop all sounds
;
; BIOS entry: 0x0090
;

	psect	text

	global	_gicini

BIOS_GICINI	equ	0090h

_gicini:
	call	BIOS_GICINI
	ret

	end
