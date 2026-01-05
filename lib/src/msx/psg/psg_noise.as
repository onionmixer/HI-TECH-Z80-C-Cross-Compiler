; psg_noise.as - PSG Noise Control Functions
; MSX PSG (AY-3-8910) noise generation
;
; void psg_noise(int period)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_psg_noise

; PSG I/O port addresses
PSG_ADDR	equ	0A0h
PSG_WPORT	equ	0A1h

; Register numbers
REG_NOISE	equ	6

;-----------------------------------------------
; void psg_noise(int period)
; Set noise period
; period: 0-31 (lower = higher frequency noise)
;-----------------------------------------------
_psg_noise:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	a,REG_NOISE
	out	(PSG_ADDR),a

	ld	a,(ix+4)
	and	1Fh			; mask to 5 bits
	out	(PSG_WPORT),a

	pop	ix
	ret

	end
