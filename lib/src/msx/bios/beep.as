; beep.as - MSX BIOS beep sound wrapper
;
; void beep(void)
;   Generate a beep sound
;
; BIOS entry: 0x00C0
;

	psect	text

	global	_beep

BIOS_BEEP	equ	00C0h

_beep:
	call	BIOS_BEEP
	ret

	end
