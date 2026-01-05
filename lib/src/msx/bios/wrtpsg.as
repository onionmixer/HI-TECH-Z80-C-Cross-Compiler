; wrtpsg.as - MSX BIOS PSG register write wrapper
;
; void wrtpsg(int reg, int data)
;   Write a value to PSG register
;
; BIOS entry: 0x0093
; Input: A = register number, E = data
;

	psect	text

	global	_wrtpsg

BIOS_WRTPSG	equ	0093h

_wrtpsg:
	pop	hl		; Return address
	pop	de		; Register in E
	ld	a,e		; Register to A
	pop	de		; Data in E
	push	de
	push	de		; Restore stack (dummy)
	push	hl
	call	BIOS_WRTPSG
	ret

	end
