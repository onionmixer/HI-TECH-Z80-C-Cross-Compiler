; gtstck.as - MSX BIOS joystick read wrapper
;
; int gtstck(int stick)
;   Read joystick direction
;   stick: 0 = cursor keys, 1 = joystick A, 2 = joystick B
;
; BIOS entry: 0x00D5
; Input: A = joystick number
; Output: A = direction (0-8)
;   0 = center
;   1 = up, 2 = up-right, 3 = right, 4 = down-right
;   5 = down, 6 = down-left, 7 = left, 8 = up-left
;

	psect	text

	global	_gtstck

BIOS_GTSTCK	equ	00D5h

_gtstck:
	pop	de		; Return address
	pop	hl		; Stick number in L
	push	hl
	push	de
	ld	a,l		; Stick number to A
	call	BIOS_GTSTCK
	ld	l,a		; Result to HL
	ld	h,0
	ret

	end
