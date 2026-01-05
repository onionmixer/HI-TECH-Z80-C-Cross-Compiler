; rdvrm.as - MSX BIOS VRAM read wrapper
;
; int rdvrm(unsigned addr)
;   Read a byte from VRAM
;
; BIOS entry: 0x004A
; Input: HL = VRAM address
; Output: A = data read
;

	psect	text

	global	_rdvrm

BIOS_RDVRM	equ	004Ah

_rdvrm:
	pop	de		; Return address
	pop	hl		; VRAM address
	push	hl
	push	de
	call	BIOS_RDVRM
	ld	l,a		; Result to HL
	ld	h,0
	ret

	end
