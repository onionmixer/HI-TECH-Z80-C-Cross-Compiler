; vdp_setreg.as - Write to VDP register
;
; void vdp_set_reg(int reg, int data)
;   Write a value to a VDP register
;
; Direct port access to VDP command port

	psect	text

	global	_vdp_set_reg

VDP_CMD		equ	99h

; Arguments: reg (ix+4), data (ix+6)
_vdp_set_reg:
	push	ix
	ld	ix,0
	add	ix,sp

	; Write data first
	ld	a,(ix+6)	; data
	out	(VDP_CMD),a

	; Then write register number with bit 7 set
	ld	a,(ix+4)	; reg
	or	80h		; set register write flag
	out	(VDP_CMD),a

	pop	ix
	ret

	end
