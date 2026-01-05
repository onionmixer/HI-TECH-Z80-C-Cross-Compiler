; vdp_pset.as - Pixel set function for Screen 2
;
; void vdp_pset(int x, int y, int color)
;   Set a pixel at x,y with specified color
;
; Screen 2 layout:
;   Pattern table: 0x0000-0x17FF (6144 bytes, 3 banks of 256 chars)
;   Color table: 0x2000-0x37FF (6144 bytes, 3 banks)
;   Name table: 0x1800-0x1AFF (768 bytes)

	psect	text

	global	_vdp_pset

VDP_DATA	equ	98h
VDP_CMD		equ	99h

S2_PATTERN_TBL	equ	0000h
S2_COLOR_TBL	equ	2000h

; void vdp_pset(int x, int y, int color)
; Arguments: x (ix+4), y (ix+6), color (ix+8)
_vdp_pset:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate pattern byte address
	; addr = (y/8)*256 + (y%8) + (x/8)*8
	; Simplified: addr = (y & 0xF8)*32 + (y & 7) + (x & 0xF8)

	ld	a,(ix+6)	; y
	and	0F8h		; y & 0xF8 (row of 8)
	ld	l,a
	ld	h,0
	add	hl,hl		; *2
	add	hl,hl		; *4
	add	hl,hl		; *8
	add	hl,hl		; *16
	add	hl,hl		; *32

	ld	a,(ix+6)	; y
	and	07h		; y & 7 (line within char)
	ld	e,a
	ld	d,0
	add	hl,de

	ld	a,(ix+4)	; x
	and	0F8h		; x & 0xF8 (column of 8)
	ld	e,a
	ld	d,0
	add	hl,de

	push	hl		; save pattern address

	; Calculate bit mask
	ld	a,(ix+4)	; x
	and	07h		; x & 7
	ld	b,a
	ld	a,80h		; start with leftmost bit
	jr	z,got_mask
shift_mask:
	srl	a
	djnz	shift_mask
got_mask:
	ld	c,a		; C = bit mask

	; Read current pattern byte
	pop	hl
	push	hl		; save address again
	ld	de,S2_PATTERN_TBL
	add	hl,de

	; Set VRAM address for read
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	out	(VDP_CMD),a
	nop
	nop
	in	a,(VDP_DATA)
	ld	d,a		; D = current byte

	; Modify pattern byte
	ld	a,(ix+8)	; color
	or	a
	jr	z,clear_bit
	; Set bit
	ld	a,d
	or	c
	jr	write_pat
clear_bit:
	; Clear bit
	ld	a,c
	cpl
	and	d
write_pat:
	ld	e,a		; E = new pattern byte

	; Write pattern byte back
	pop	hl
	push	hl
	ld	bc,S2_PATTERN_TBL
	add	hl,bc

	; Set VRAM address for write
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a
	ld	a,e
	out	(VDP_DATA),a

	; Now update color table
	pop	hl
	ld	de,S2_COLOR_TBL
	add	hl,de

	; Set VRAM address for write
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Write color (fg in high nibble, bg=0 in low)
	ld	a,(ix+8)
	add	a,a
	add	a,a
	add	a,a
	add	a,a		; *16 (shift to high nibble)
	out	(VDP_DATA),a

	pop	ix
	ret

	end
