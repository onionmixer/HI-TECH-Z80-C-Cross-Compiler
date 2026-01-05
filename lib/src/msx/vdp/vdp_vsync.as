; vdp_vsync.as - Wait for vertical sync
;
; void vdp_wait_vsync(void)
;   Wait for VDP vertical blanking interrupt
;
; Polls status register until interrupt flag is set

	psect	text

	global	_vdp_wait_vsync

VDP_CMD		equ	99h
STATUS_INT	equ	80h	; Interrupt flag in status

_vdp_wait_vsync:
	; Wait for interrupt flag to be set
vsync_wait:
	in	a,(VDP_CMD)	; Read status
	and	STATUS_INT
	jr	z,vsync_wait	; Loop until INT flag set
	ret

	end
