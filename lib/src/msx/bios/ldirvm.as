; ldirvm.as - MSX BIOS RAM to VRAM copy wrapper
;
; void ldirvm(unsigned vram, void *ram, unsigned count)
;   Copy data from RAM to VRAM
;
; BIOS entry: 0x005C
; Input: HL = RAM address, DE = VRAM address, BC = count
;

	psect	text

	global	csv, cret
	global	_ldirvm

BIOS_LDIRVM	equ	005Ch

; Stack frame offsets
vram	equ	6		; First argument (VRAM address)
ram	equ	8		; Second argument (RAM address)
count	equ	10		; Third argument

_ldirvm:
	call	csv
	ld	e,(ix+vram)
	ld	d,(ix+vram+1)	; DE = VRAM address
	ld	l,(ix+ram)
	ld	h,(ix+ram+1)	; HL = RAM address
	ld	c,(ix+count)
	ld	b,(ix+count+1)	; BC = count
	call	BIOS_LDIRVM
	jp	cret

	end
