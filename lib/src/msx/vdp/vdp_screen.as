; vdp_screen.as - Screen enable/disable functions
;
; void vdp_screen_on(void)
; void vdp_screen_off(void)
;
; Uses MSX BIOS routines for compatibility

	psect	text

	global	_vdp_screen_on
	global	_vdp_screen_off

BIOS_ENASCR	equ	0044h	; Enable screen
BIOS_DISSCR	equ	0041h	; Disable screen

_vdp_screen_on:
	call	BIOS_ENASCR
	ret

_vdp_screen_off:
	call	BIOS_DISSCR
	ret

	end
