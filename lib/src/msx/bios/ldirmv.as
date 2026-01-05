; ldirmv.as - MSX BIOS VRAM to RAM copy wrapper
;
; void ldirmv(void *ram, unsigned vram, unsigned count)
;   Copy data from VRAM to RAM
;
; BIOS entry: 0x0059
; Input: HL = VRAM address, DE = RAM address, BC = count
;

	psect	text

	global	csv, cret
	global	_ldirmv

BIOS_LDIRMV	equ	0059h

; Stack frame offsets
ram	equ	6		; First argument (RAM address)
vram	equ	8		; Second argument (VRAM address)
count	equ	10		; Third argument

_ldirmv:
	call	csv
	ld	l,(ix+vram)
	ld	h,(ix+vram+1)	; HL = VRAM address
	ld	e,(ix+ram)
	ld	d,(ix+ram+1)	; DE = RAM address
	ld	c,(ix+count)
	ld	b,(ix+count+1)	; BC = count
	call	BIOS_LDIRMV
	jp	cret

	end
