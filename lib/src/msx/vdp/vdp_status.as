; vdp_status.as - Read VDP status register
;
; int vdp_get_status(void)
;   Read VDP status register
;
; Returns status register value

	psect	text

	global	_vdp_get_status

VDP_CMD		equ	99h

_vdp_get_status:
	in	a,(VDP_CMD)
	ld	l,a
	ld	h,0
	ret

	end
