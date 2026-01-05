; psg_tone.as - PSG Tone Control Functions
; MSX PSG (AY-3-8910) tone generation
;
; void psg_tone(int channel, unsigned period)
; void psg_volume(int channel, int vol)
; void psg_envelope_vol(int channel)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_psg_tone
	global	_psg_volume
	global	_psg_envelope_vol

; PSG I/O port addresses
PSG_ADDR	equ	0A0h
PSG_WPORT	equ	0A1h

;-----------------------------------------------
; void psg_tone(int channel, unsigned period)
; Set tone period for channel
; channel: 0=A, 1=B, 2=C
; period: 12-bit period value (0-4095)
;-----------------------------------------------
_psg_tone:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate register number (channel * 2)
	ld	a,(ix+4)		; channel
	add	a,a			; * 2
	ld	c,a			; save fine tune register

	; Get period value
	ld	l,(ix+6)		; period low byte
	ld	h,(ix+7)		; period high byte

	; Write fine tune (low 8 bits)
	ld	a,c
	out	(PSG_ADDR),a
	ld	a,l
	out	(PSG_WPORT),a

	; Write coarse tune (high 4 bits)
	inc	c
	ld	a,c
	out	(PSG_ADDR),a
	ld	a,h
	and	0Fh			; mask to 4 bits
	out	(PSG_WPORT),a

	pop	ix
	ret

;-----------------------------------------------
; void psg_volume(int channel, int vol)
; Set volume for channel
; channel: 0=A, 1=B, 2=C
; vol: 0-15 (0=off, 15=max)
;-----------------------------------------------
_psg_volume:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate volume register (8 + channel)
	ld	a,(ix+4)		; channel
	add	a,8			; volume reg starts at 8
	out	(PSG_ADDR),a

	; Get volume value
	ld	a,(ix+6)
	and	0Fh			; mask to 4 bits
	out	(PSG_WPORT),a

	pop	ix
	ret

;-----------------------------------------------
; void psg_envelope_vol(int channel)
; Set channel to use envelope for volume
; channel: 0=A, 1=B, 2=C
;-----------------------------------------------
_psg_envelope_vol:
	push	ix
	ld	ix,0
	add	ix,sp

	; Calculate volume register (8 + channel)
	ld	a,(ix+4)		; channel
	add	a,8
	out	(PSG_ADDR),a

	; Set envelope mode (bit 4 = 1)
	ld	a,10h
	out	(PSG_WPORT),a

	pop	ix
	ret

	end
