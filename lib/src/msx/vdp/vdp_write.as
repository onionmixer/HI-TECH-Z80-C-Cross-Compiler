; vdp_write.as - Write byte to VRAM
;
; void vdp_write(unsigned addr, unsigned char data)
;   Write a single byte to VRAM at specified address
;
; Uses direct port access (faster than BIOS)
;
; VDP_DATA = 0x98, VDP_CMD = 0x99

	psect	text

	global	_vdp_write

VDP_DATA	equ	98h
VDP_CMD		equ	99h

; Arguments: addr (ix+4,5), data (ix+6)
_vdp_write:
	push	ix
	ld	ix,0
	add	ix,sp

	; Set VRAM address for write
	ld	l,(ix+4)	; addr low
	ld	h,(ix+5)	; addr high
	ld	a,l
	out	(VDP_CMD),a	; low byte first
	ld	a,h
	and	3Fh		; mask to 14-bit
	or	40h		; set write bit (bit 6)
	out	(VDP_CMD),a	; high byte + write flag

	; Write data
	ld	a,(ix+6)
	out	(VDP_DATA),a

	pop	ix
	ret

	end
