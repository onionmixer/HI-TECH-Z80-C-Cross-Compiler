; vdp_sptpat.as - Sprite pattern functions
;
; void vdp_set_sprite_pattern(int num, void *pattern)
;   Set sprite pattern data
;   For 8x8 sprites: 8 bytes, for 16x16: 32 bytes

	psect	text

	global	_vdp_set_sprite_pattern

VDP_DATA	equ	98h
VDP_CMD		equ	99h

; MSX System variables
RG1SAV		equ	0F3E0h	; VDP register 1 mirror
PATBAS		equ	0F926h	; Sprite pattern table base (word, but often 0)

; For simplicity, use fixed sprite pattern base (0x3800 for Screen 1/2)
SPRITE_PAT_BASE	equ	3800h

; void vdp_set_sprite_pattern(int num, void *pattern)
; Arguments: num (ix+4), pattern (ix+6,7)
_vdp_set_sprite_pattern:
	push	ix
	ld	ix,0
	add	ix,sp

	; Check sprite size from RG1SAV
	ld	a,(RG1SAV)
	and	02h		; Size bit
	ld	c,8		; 8 bytes for 8x8
	jr	z,size_8
	ld	c,32		; 32 bytes for 16x16
size_8:

	; Calculate pattern address
	; For 8x8: addr = SPRITE_PAT_BASE + num * 8
	; For 16x16: addr = SPRITE_PAT_BASE + num * 32
	ld	a,(ix+4)	; sprite number
	ld	b,0
	ld	e,a
	ld	d,0

	; Multiply by pattern size
	ld	a,c
	cp	8
	jr	z,mult_8
	; 16x16: multiply by 32 = *4 *8
	sla	e
	rl	d
	sla	e
	rl	d
mult_8:
	sla	e		; *2
	rl	d
	sla	e		; *4
	rl	d
	sla	e		; *8
	rl	d

	ld	hl,SPRITE_PAT_BASE
	add	hl,de

	; Set VRAM address for write
	ld	a,l
	out	(VDP_CMD),a
	ld	a,h
	and	3Fh
	or	40h
	out	(VDP_CMD),a

	; Copy pattern data
	ld	l,(ix+6)
	ld	h,(ix+7)	; HL = pattern pointer
	ld	b,c		; B = byte count
copy_pat:
	ld	a,(hl)
	out	(VDP_DATA),a
	inc	hl
	djnz	copy_pat

	pop	ix
	ret

	end
