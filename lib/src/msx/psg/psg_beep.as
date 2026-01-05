; psg_beep.as - PSG Beep Function
; MSX PSG (AY-3-8910) simple beep
;
; void psg_beep(unsigned freq, int duration)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_psg_beep
	global	_psg_play_tone
	global	_psg_silence
	global	_vdp_wait_vsync

; PSG I/O port addresses
PSG_ADDR	equ	0A0h
PSG_WPORT	equ	0A1h

;-----------------------------------------------
; void psg_beep(unsigned freq, int duration)
; Play a beep for specified duration
; freq: frequency in Hz
; duration: duration in frames (1/60 or 1/50 second)
;-----------------------------------------------
_psg_beep:
	push	ix
	ld	ix,0
	add	ix,sp

	; Play tone on channel A at max volume
	ld	hl,15			; max volume
	push	hl
	ld	l,(ix+4)
	ld	h,(ix+5)
	push	hl			; freq
	ld	hl,0			; channel A
	push	hl
	call	_psg_play_tone
	pop	hl
	pop	hl
	pop	hl

	; Wait for duration frames
	ld	l,(ix+6)
	ld	h,(ix+7)
	ld	a,h
	or	l
	jr	z,beep_done

beep_wait:
	push	hl
	call	_vdp_wait_vsync
	pop	hl
	dec	hl
	ld	a,h
	or	l
	jr	nz,beep_wait

beep_done:
	; Silence
	call	_psg_silence

	pop	ix
	ret

	end
