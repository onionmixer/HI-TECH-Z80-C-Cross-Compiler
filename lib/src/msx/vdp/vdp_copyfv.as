; vdp_copyfv.as - Copy from VRAM to RAM
;
; void vdp_copy_from_vram(unsigned addr, void *dst, unsigned count)
;   Copy count bytes from VRAM (addr) to RAM (dst)
;
; Uses direct port access with INIR for speed

	psect	text

	global	_vdp_copy_from_vram

VDP_DATA	equ	98h
VDP_CMD		equ	99h

; Arguments: addr (ix+4,5), dst (ix+6,7), count (ix+8,9)
_vdp_copy_from_vram:
	push	ix
	ld	ix,0
	add	ix,sp

	; Set VRAM address for read
	ld	l,(ix+4)
	ld	h,(ix+5)
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh		; no write flag = read mode
	out	(VDP_CMD),a

	; Small delay
	nop
	nop

	; Get dest pointer and count
	ld	l,(ix+6)
	ld	h,(ix+7)	; HL = dst
	ld	c,(ix+8)
	ld	b,(ix+9)	; BC = count

	; Check for zero count
	ld	a,b
	or	c
	jr	z,copyfv_done

	; Use INIR for fast block input
	ld	c,VDP_DATA
copyfv_loop:
	ini			; input port C to (HL), inc HL, dec B
	jr	nz,copyfv_loop
	; Check if high byte of count still has data
	ld	a,(ix+9)
	dec	a
	jr	m,copyfv_done
	ld	(ix+9),a
	ld	b,0
	jr	copyfv_loop

copyfv_done:
	pop	ix
	ret

	end
