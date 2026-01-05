; psg_note.as - PSG Musical Note Function
; MSX PSG (AY-3-8910) musical note support
;
; void psg_note(int channel, int note, int octave)
;
; Note: 0=C, 1=C#, 2=D, 3=D#, 4=E, 5=F, 6=F#, 7=G, 8=G#, 9=A, 10=A#, 11=B
; Octave: 0-7 (4 = middle octave, A4 = 440Hz)
;
; HI-TECH Z80 C calling convention

	psect	text
	psect	data

	global	_psg_note
	global	_psg_tone

; PSG I/O port addresses
PSG_ADDR	equ	0A0h
PSG_WPORT	equ	0A1h

	psect	text

;-----------------------------------------------
; void psg_note(int channel, int note, int octave)
; Play musical note
; channel: 0=A, 1=B, 2=C
; note: 0=C, 1=C#, ... 11=B
; octave: 0-7 (4 = middle octave)
;-----------------------------------------------
_psg_note:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get note (0-11)
	ld	a,(ix+6)
	cp	12
	jr	c,note_ok
	ld	a,0			; wrap to C
note_ok:
	; Calculate table offset (note * 2)
	add	a,a
	ld	e,a
	ld	d,0

	; Get period from table
	ld	hl,note_table
	add	hl,de
	ld	e,(hl)
	inc	hl
	ld	d,(hl)			; DE = base period for octave 4

	; Adjust for octave
	; Octave 4 = base, higher octave = divide period by 2
	; Lower octave = multiply period by 2
	ld	a,(ix+8)		; octave
	sub	4			; relative to octave 4
	jr	z,octave_done
	jr	c,octave_lower

	; Higher octave: shift right
octave_higher:
	srl	d
	rr	e
	dec	a
	jr	nz,octave_higher
	jr	octave_done

octave_lower:
	; Lower octave: shift left
	neg				; make positive
octave_lower_loop:
	sla	e
	rl	d
	dec	a
	jr	nz,octave_lower_loop

octave_done:
	; Call psg_tone(channel, period)
	push	de			; period
	ld	l,(ix+4)
	ld	h,0
	push	hl			; channel
	call	_psg_tone
	pop	hl
	pop	hl

	pop	ix
	ret

	psect	data

; Note period table for octave 4
; Period = 1789772 / (16 * freq)
; C4=262Hz -> 427, C#4=277Hz -> 403, etc.
note_table:
	defw	427			; C4  (262 Hz)
	defw	403			; C#4 (277 Hz)
	defw	380			; D4  (294 Hz)
	defw	359			; D#4 (311 Hz)
	defw	339			; E4  (330 Hz)
	defw	320			; F4  (349 Hz)
	defw	302			; F#4 (370 Hz)
	defw	285			; G4  (392 Hz)
	defw	269			; G#4 (415 Hz)
	defw	254			; A4  (440 Hz)
	defw	240			; A#4 (466 Hz)
	defw	226			; B4  (494 Hz)

	end
