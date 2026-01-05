; vdp_text.as - Text output functions
;
; void vdp_locate(int x, int y)
; void vdp_putchar(char c)
; void vdp_print(char *str)
; void vdp_cls(void)
;
; Uses BIOS for compatibility

	psect	text

	global	_vdp_locate
	global	_vdp_putchar
	global	_vdp_print
	global	_vdp_cls

BIOS_POSIT	equ	00C6h	; Set cursor position
BIOS_CHPUT	equ	00A2h	; Output character
BIOS_CLS	equ	00C3h	; Clear screen

; void vdp_locate(int x, int y)
; Set cursor position (1-based)
; Arguments: x (ix+4), y (ix+6)
_vdp_locate:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	h,(ix+4)	; X to H
	ld	l,(ix+6)	; Y to L
	call	BIOS_POSIT

	pop	ix
	ret

; void vdp_putchar(char c)
; Output a single character
; Argument: c (sp+2)
_vdp_putchar:
	pop	de		; return address
	pop	hl		; char in L
	push	hl
	push	de

	ld	a,l
	call	BIOS_CHPUT
	ret

; void vdp_print(char *str)
; Output a null-terminated string
; Argument: str (sp+2)
_vdp_print:
	pop	de		; return address
	pop	hl		; string pointer
	push	hl
	push	de

print_loop:
	ld	a,(hl)
	or	a
	ret	z		; return on null terminator
	call	BIOS_CHPUT
	inc	hl
	jr	print_loop

; void vdp_cls(void)
; Clear the screen
_vdp_cls:
	call	BIOS_CLS
	ret

	end
