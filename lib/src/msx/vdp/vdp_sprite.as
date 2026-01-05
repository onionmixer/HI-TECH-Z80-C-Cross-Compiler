; vdp_sprite.as - Sprite management functions
;
; void vdp_set_sprite_mode(int size, int magnify)
; void vdp_set_sprite(int num, int x, int y, int pattern, int color)
; void vdp_set_sprite_pos(int num, int x, int y)
; void vdp_hide_sprite(int num)
; void vdp_hide_all_sprites(void)
; int vdp_sprite_collision(void)

	psect	text

	global	_vdp_set_sprite_mode
	global	_vdp_set_sprite
	global	_vdp_set_sprite_pos
	global	_vdp_set_sprite_color
	global	_vdp_hide_sprite
	global	_vdp_hide_all_sprites
	global	_vdp_sprite_collision

VDP_DATA	equ	98h
VDP_CMD		equ	99h

; MSX System variables
RG1SAV		equ	0F3E0h	; VDP register 1 mirror
ATRBAS		equ	0F928h	; Sprite attribute table base

SPRITE_DISABLE	equ	208	; Y value to disable sprite

; void vdp_set_sprite_mode(int size, int magnify)
; size: 0=8x8, 1=16x16
; magnify: 0=normal, 1=2x
; Arguments: size (ix+4), magnify (ix+6)
_vdp_set_sprite_mode:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	a,(RG1SAV)
	and	0FCh		; Clear bits 0,1 (size/magnify)

	ld	b,(ix+6)	; magnify
	bit	0,b
	jr	z,no_mag
	or	01h		; Set magnify bit
no_mag:
	ld	b,(ix+4)	; size
	bit	0,b
	jr	z,no_size
	or	02h		; Set size bit (16x16)
no_size:
	ld	(RG1SAV),a

	; Write to VDP register 1
	out	(VDP_CMD),a
	ld	a,81h		; Register 1 + write flag
	out	(VDP_CMD),a

	pop	ix
	ret

; void vdp_set_sprite(int num, int x, int y, int pattern, int color)
; Arguments: num (ix+4), x (ix+6), y (ix+8), pattern (ix+10), color (ix+12)
_vdp_set_sprite:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate sprite attribute address
	ld	hl,(ATRBAS)
	ld	a,(ix+4)	; sprite number
	add	a,a		; *2
	add	a,a		; *4
	ld	e,a
	ld	d,0
	add	hl,de		; HL = ATRBAS + num*4

	; Set VRAM address for write
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Write Y, X, Pattern, Color
	ld	a,(ix+8)	; Y
	dec	a		; VDP Y is 1 less than screen Y
	out	(VDP_DATA),a
	ld	a,(ix+6)	; X
	out	(VDP_DATA),a
	ld	a,(ix+10)	; Pattern
	out	(VDP_DATA),a
	ld	a,(ix+12)	; Color
	out	(VDP_DATA),a

	pop	ix
	ret

; void vdp_set_sprite_pos(int num, int x, int y)
; Arguments: num (ix+4), x (ix+6), y (ix+8)
_vdp_set_sprite_pos:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate sprite attribute address
	ld	hl,(ATRBAS)
	ld	a,(ix+4)
	add	a,a
	add	a,a
	ld	e,a
	ld	d,0
	add	hl,de

	; Set VRAM address
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Write Y, X only
	ld	a,(ix+8)	; Y
	dec	a
	out	(VDP_DATA),a
	ld	a,(ix+6)	; X
	out	(VDP_DATA),a

	pop	ix
	ret

; void vdp_set_sprite_color(int num, int color)
; Arguments: num (sp+2), color (sp+4)
_vdp_set_sprite_color:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate sprite attribute address + 3 (color byte)
	ld	hl,(ATRBAS)
	ld	a,(ix+4)
	add	a,a
	add	a,a
	add	a,3		; offset to color byte
	ld	e,a
	ld	d,0
	add	hl,de

	; Set VRAM address
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Write color
	ld	a,(ix+6)
	out	(VDP_DATA),a

	pop	ix
	ret

; void vdp_hide_sprite(int num)
; Argument: num (sp+2)
_vdp_hide_sprite:
	pop	de		; return address
	pop	hl		; num in L
	push	hl
	push	de

	; Calculate sprite attribute address
	ld	de,(ATRBAS)
	ld	a,l
	add	a,a
	add	a,a
	add	a,e
	ld	l,a
	ld	a,0
	adc	a,d
	ld	h,a

	; Set VRAM address
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Write disable Y value
	ld	a,SPRITE_DISABLE
	out	(VDP_DATA),a
	ret

; void vdp_hide_all_sprites(void)
; Hide all 32 sprites
_vdp_hide_all_sprites:
	ld	hl,(ATRBAS)

	; Set VRAM address
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Write 208 to Y of all 32 sprites
	ld	b,32
	ld	a,SPRITE_DISABLE
hide_loop:
	out	(VDP_DATA),a	; Y = 208
	ld	c,a
	xor	a
	out	(VDP_DATA),a	; X = 0
	out	(VDP_DATA),a	; Pattern = 0
	out	(VDP_DATA),a	; Color = 0
	ld	a,c
	djnz	hide_loop
	ret

; int vdp_sprite_collision(void)
; Returns non-zero if sprite collision occurred
_vdp_sprite_collision:
	in	a,(VDP_CMD)
	and	20h		; Collision bit
	ld	l,a
	ld	h,0
	ret

	end
