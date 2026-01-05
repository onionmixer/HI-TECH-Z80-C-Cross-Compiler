; vdp_read.as - Read byte from VRAM
;
; unsigned char vdp_read(unsigned addr)
;   Read a single byte from VRAM at specified address
;
; Uses direct port access (faster than BIOS)

	psect	text

	global	_vdp_read

VDP_DATA	equ	98h
VDP_CMD		equ	99h

; Arguments: addr (ix+4,5)
; Returns: byte in L (and HL for int)
_vdp_read:
	push	ix
	ld	ix,0
	add	ix,sp

	; Set VRAM address for read
	ld	l,(ix+4)	; addr low
	ld	h,(ix+5)	; addr high
	ld	a,l
	out	(VDP_CMD),a	; low byte first
	ld	a,h
	and	3Fh		; mask to 14-bit (no write bit)
	out	(VDP_CMD),a	; high byte

	; Small delay for VDP
	nop
	nop

	; Read data
	in	a,(VDP_DATA)
	ld	l,a
	ld	h,0

	pop	ix
	ret

	end
