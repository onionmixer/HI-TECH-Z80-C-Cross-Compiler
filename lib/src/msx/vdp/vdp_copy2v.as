; vdp_copy2v.as - Copy from RAM to VRAM
;
; void vdp_copy_to_vram(unsigned addr, void *src, unsigned count)
;   Copy count bytes from RAM (src) to VRAM (addr)
;
; Uses direct port access with OTIR for speed

	psect	text

	global	_vdp_copy_to_vram

VDP_DATA	equ	98h
VDP_CMD		equ	99h

; Arguments: addr (ix+4,5), src (ix+6,7), count (ix+8,9)
_vdp_copy_to_vram:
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

	; Get source pointer and count
	ld	l,(ix+6)
	ld	h,(ix+7)	; HL = src
	ld	c,(ix+8)
	ld	b,(ix+9)	; BC = count

	; Check for zero count
	ld	a,b
	or	c
	jr	z,copy2v_done

	; Use OTIR for fast block output
	ld	c,VDP_DATA
copy2v_loop:
	outi			; output (HL) to port C, inc HL, dec B
	jr	nz,copy2v_loop
	; Check if high byte of count still has data
	ld	a,(ix+9)
	dec	a
	jr	m,copy2v_done
	ld	(ix+9),a
	ld	b,0		; next 256 bytes
	jr	copy2v_loop

copy2v_done:
	pop	ix
	ret

	end
