; vdp_tile.as - Tile/Pattern functions
;
; void vdp_set_pattern(int num, void *pattern)
; void vdp_put_tile(int x, int y, int tile)
; int vdp_get_tile(int x, int y)
;
; For Screen 1 mode (32x24 tiles)

	psect	text

	global	_vdp_set_pattern
	global	_vdp_put_tile
	global	_vdp_get_tile

VDP_DATA	equ	98h
VDP_CMD		equ	99h

; Screen 1 addresses
S1_NAME_TBL	equ	1800h
S1_PATTERN_TBL	equ	0000h

; void vdp_set_pattern(int num, void *pattern)
; Set 8-byte pattern for tile number
; Arguments: num (ix+4), pattern (ix+6,7)
_vdp_set_pattern:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate pattern address = num * 8
	ld	a,(ix+4)
	ld	l,a
	ld	h,0
	add	hl,hl		; *2
	add	hl,hl		; *4
	add	hl,hl		; *8
	; HL now contains offset

	ld	de,S1_PATTERN_TBL
	add	hl,de

	; Set VRAM address
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Copy 8 bytes of pattern
	ld	l,(ix+6)
	ld	h,(ix+7)
	ld	b,8
copy_pattern:
	ld	a,(hl)
	out	(VDP_DATA),a
	inc	hl
	djnz	copy_pattern

	pop	ix
	ret

; void vdp_put_tile(int x, int y, int tile)
; Place a tile at x,y position in name table
; Arguments: x (ix+4), y (ix+6), tile (ix+8)
_vdp_put_tile:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate name table address = S1_NAME_TBL + y*32 + x
	ld	a,(ix+6)	; y
	ld	l,a
	ld	h,0
	add	hl,hl		; *2
	add	hl,hl		; *4
	add	hl,hl		; *8
	add	hl,hl		; *16
	add	hl,hl		; *32

	ld	a,(ix+4)	; x
	ld	e,a
	ld	d,0
	add	hl,de

	ld	de,S1_NAME_TBL
	add	hl,de

	; Set VRAM address
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Write tile number
	ld	a,(ix+8)
	out	(VDP_DATA),a

	pop	ix
	ret

; int vdp_get_tile(int x, int y)
; Get tile number at x,y
; Arguments: x (ix+4), y (ix+6)
_vdp_get_tile:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate name table address
	ld	a,(ix+6)	; y
	ld	l,a
	ld	h,0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	add	hl,hl
	add	hl,hl		; *32

	ld	a,(ix+4)	; x
	ld	e,a
	ld	d,0
	add	hl,de

	ld	de,S1_NAME_TBL
	add	hl,de

	; Set VRAM address for read
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	out	(VDP_CMD),a

	nop
	nop

	; Read tile number
	in	a,(VDP_DATA)
	ld	l,a
	ld	h,0

	pop	ix
	ret

	end
