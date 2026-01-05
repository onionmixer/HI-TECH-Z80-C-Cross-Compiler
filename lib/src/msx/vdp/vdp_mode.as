; vdp_mode.as - Screen mode functions
;
; void vdp_set_mode(int mode)
;   Set VDP screen mode (0-3 for MSX1)
;
; Uses BIOS for compatibility

	psect	text

	global	_vdp_set_mode
	global	_vdp_get_mode

BIOS_CHGMOD	equ	005Fh	; Change screen mode
SCRMOD		equ	0FCAFh	; Current screen mode

; void vdp_set_mode(int mode)
; Argument: mode (sp+2)
_vdp_set_mode:
	pop	de		; return address
	pop	hl		; mode in L
	push	hl
	push	de
	ld	a,l
	call	BIOS_CHGMOD
	ret

; int vdp_get_mode(void)
; Returns current screen mode
_vdp_get_mode:
	ld	a,(SCRMOD)
	ld	l,a
	ld	h,0
	ret

	end
