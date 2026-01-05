; rdpsg.as - MSX BIOS PSG register read wrapper
;
; int rdpsg(int reg)
;   Read a value from PSG register
;
; BIOS entry: 0x0096
; Input: A = register number
; Output: A = data
;

	psect	text

	global	_rdpsg

BIOS_RDPSG	equ	0096h

_rdpsg:
	pop	de		; Return address
	pop	hl		; Register in L
	push	hl
	push	de
	ld	a,l		; Register to A
	call	BIOS_RDPSG
	ld	l,a		; Result to HL
	ld	h,0
	ret

	end
