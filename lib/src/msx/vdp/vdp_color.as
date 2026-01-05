; vdp_color.as - Color setting functions
;
; void vdp_set_color(int fg, int bg, int border)
;   Set foreground, background, and border colors
;
; Uses BIOS CHGCLR for compatibility

	psect	text

	global	_vdp_set_color

BIOS_CHGCLR	equ	0062h	; Change color
FORCLR		equ	0F3E9h	; Foreground color
BAKCLR		equ	0F3EAh	; Background color
BDRCLR		equ	0F3EBh	; Border color

; void vdp_set_color(int fg, int bg, int border)
; Arguments: fg (ix+4), bg (ix+6), border (ix+8)
_vdp_set_color:
	push	ix
	ld	ix,0
	add	ix,sp

	; Set color variables
	ld	a,(ix+4)
	ld	(FORCLR),a
	ld	a,(ix+6)
	ld	(BAKCLR),a
	ld	a,(ix+8)
	ld	(BDRCLR),a

	; Apply colors
	call	BIOS_CHGCLR

	pop	ix
	ret

	end
