; gttrig.as - MSX BIOS trigger button read wrapper
;
; int gttrig(int trigger)
;   Read trigger button status
;   trigger: 0 = space bar
;            1 = joystick A button 1
;            2 = joystick B button 1
;            3 = joystick A button 2
;            4 = joystick B button 2
;
; BIOS entry: 0x00D8
; Input: A = trigger number
; Output: A = 0 if not pressed, 0xFF if pressed
;

	psect	text

	global	_gttrig

BIOS_GTTRIG	equ	00D8h

_gttrig:
	pop	de		; Return address
	pop	hl		; Trigger number in L
	push	hl
	push	de
	ld	a,l		; Trigger number to A
	call	BIOS_GTTRIG
	ld	l,a		; Result to HL
	rla			; Sign extend if 0xFF
	sbc	a,a
	ld	h,a
	ret

	end
