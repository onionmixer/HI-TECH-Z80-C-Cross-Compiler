; filvrm.as - MSX BIOS VRAM fill wrapper
;
; void filvrm(unsigned addr, int data, unsigned count)
;   Fill VRAM with a byte value
;
; BIOS entry: 0x0056
; Input: HL = VRAM start address, A = fill value, BC = count
;

	psect	text

	global	csv, cret
	global	_filvrm

BIOS_FILVRM	equ	0056h

; Stack frame offsets
addr	equ	6		; First argument
data	equ	8		; Second argument
count	equ	10		; Third argument

_filvrm:
	call	csv
	ld	l,(ix+addr)
	ld	h,(ix+addr+1)	; HL = VRAM address
	ld	a,(ix+data)	; A = fill data
	ld	c,(ix+count)
	ld	b,(ix+count+1)	; BC = count
	call	BIOS_FILVRM
	jp	cret

	end
