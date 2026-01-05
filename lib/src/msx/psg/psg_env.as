; psg_env.as - PSG Envelope Control Functions
; MSX PSG (AY-3-8910) envelope generation
;
; void psg_envelope_period(unsigned period)
; void psg_envelope_shape(int shape)
; void psg_envelope(unsigned period, int shape)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_psg_envelope_period
	global	_psg_envelope_shape
	global	_psg_envelope

; PSG I/O port addresses
PSG_ADDR	equ	0A0h
PSG_WPORT	equ	0A1h

; Register numbers
REG_ENV_FINE	equ	11
REG_ENV_COARSE	equ	12
REG_ENV_SHAPE	equ	13

;-----------------------------------------------
; void psg_envelope_period(unsigned period)
; Set envelope period (16-bit)
; period: 0-65535
;-----------------------------------------------
_psg_envelope_period:
	push	ix
	ld	ix,0
	add	ix,sp

	; Write fine tune (low byte)
	ld	a,REG_ENV_FINE
	out	(PSG_ADDR),a
	ld	a,(ix+4)
	out	(PSG_WPORT),a

	; Write coarse tune (high byte)
	ld	a,REG_ENV_COARSE
	out	(PSG_ADDR),a
	ld	a,(ix+5)
	out	(PSG_WPORT),a

	pop	ix
	ret

;-----------------------------------------------
; void psg_envelope_shape(int shape)
; Set envelope shape
; shape: 0-15 (see psg.h for definitions)
;-----------------------------------------------
_psg_envelope_shape:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	a,REG_ENV_SHAPE
	out	(PSG_ADDR),a

	ld	a,(ix+4)
	and	0Fh			; mask to 4 bits
	out	(PSG_WPORT),a

	pop	ix
	ret

;-----------------------------------------------
; void psg_envelope(unsigned period, int shape)
; Set envelope period and shape
; period: 16-bit period
; shape: envelope shape (0-15)
;-----------------------------------------------
_psg_envelope:
	push	ix
	ld	ix,0
	add	ix,sp

	; Write fine tune (low byte)
	ld	a,REG_ENV_FINE
	out	(PSG_ADDR),a
	ld	a,(ix+4)
	out	(PSG_WPORT),a

	; Write coarse tune (high byte)
	ld	a,REG_ENV_COARSE
	out	(PSG_ADDR),a
	ld	a,(ix+5)
	out	(PSG_WPORT),a

	; Write shape
	ld	a,REG_ENV_SHAPE
	out	(PSG_ADDR),a
	ld	a,(ix+6)
	and	0Fh
	out	(PSG_WPORT),a

	pop	ix
	ret

	end
