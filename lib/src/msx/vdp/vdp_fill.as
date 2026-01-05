; vdp_fill.as - Fill VRAM with a value
;
; void vdp_fill(unsigned addr, unsigned char data, unsigned count)
;   Fill count bytes of VRAM starting at addr with data
;
; Uses direct port access for speed

	psect	text

	global	_vdp_fill

VDP_DATA	equ	98h
VDP_CMD		equ	99h

; Arguments: addr (ix+4,5), data (ix+6), count (ix+8,9)
_vdp_fill:
	push	ix
	ld	ix,0
	add	ix,sp

	; Set VRAM address for write
	ld	l,(ix+4)
	ld	h,(ix+5)
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h		; write flag
	out	(VDP_CMD),a

	; Get fill data and count
	ld	a,(ix+6)	; data
	ld	c,(ix+8)	; count low
	ld	b,(ix+9)	; count high

	; Check for zero count
	ld	e,a		; save data in E
	ld	a,b
	or	c
	jr	z,fill_done

	ld	a,e		; restore data
fill_loop:
	out	(VDP_DATA),a
	dec	bc
	ld	d,a		; save A
	ld	a,b
	or	c
	ld	a,d		; restore A
	jr	nz,fill_loop

fill_done:
	pop	ix
	ret

	end
