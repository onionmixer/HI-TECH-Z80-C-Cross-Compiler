; chget.as - MSX BIOS character input wrapper
;
; char chget(void)
;   Wait for and return a character from keyboard
;
; BIOS entry: 0x009F
; Output: A = character read
;

	psect	text

	global	_chget

BIOS_CHGET	equ	009Fh

_chget:
	call	BIOS_CHGET
	ld	l,a		; Return value in HL
	ld	h,0
	ret

	end
