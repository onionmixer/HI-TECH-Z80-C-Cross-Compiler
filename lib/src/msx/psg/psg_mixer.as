; psg_mixer.as - PSG Mixer Control Functions
; MSX PSG (AY-3-8910) mixer and channel control
;
; void psg_mixer(int value)
; void psg_channel_on(int channel, int tone, int noise)
; void psg_channel_off(int channel)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_psg_mixer
	global	_psg_channel_on
	global	_psg_channel_off

; PSG I/O port addresses
PSG_ADDR	equ	0A0h
PSG_WPORT	equ	0A1h
PSG_RPORT	equ	0A2h

; Register numbers
REG_MIXER	equ	7

;-----------------------------------------------
; void psg_mixer(int value)
; Set mixer register directly
; value: mixer bits (bit0-5: tone/noise enable)
;-----------------------------------------------
_psg_mixer:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	a,REG_MIXER
	out	(PSG_ADDR),a

	ld	a,(ix+4)
	out	(PSG_WPORT),a

	pop	ix
	ret

;-----------------------------------------------
; void psg_channel_on(int channel, int tone, int noise)
; Enable channel with tone and/or noise
; channel: 0=A, 1=B, 2=C
; tone: 0=off, 1=on
; noise: 0=off, 1=on
;-----------------------------------------------
_psg_channel_on:
	push	ix
	ld	ix,0
	add	ix,sp

	; Read current mixer value
	ld	a,REG_MIXER
	out	(PSG_ADDR),a
	in	a,(PSG_RPORT)
	ld	c,a			; save mixer in C

	; Get channel number
	ld	a,(ix+4)		; channel (0-2)
	ld	b,a			; save channel

	; Create tone mask (bit 0,1,2 for channels A,B,C)
	ld	a,1
	jr	z,got_mask1
shift_mask1:
	add	a,a
	dec	b
	jr	nz,shift_mask1
got_mask1:
	ld	d,a			; D = tone bit mask

	; Create noise mask (bit 3,4,5 for channels A,B,C)
	add	a,a
	add	a,a
	add	a,a
	ld	e,a			; E = noise bit mask

	; Check if tone should be on
	ld	a,(ix+6)		; tone flag
	or	a
	jr	z,tone_off
	; Tone on: clear bit (0 = enable)
	ld	a,c
	ld	b,d
	cpl_d1:
	ld	a,d
	cpl
	and	c
	ld	c,a
	jr	check_noise
tone_off:
	; Tone off: set bit (1 = disable)
	ld	a,c
	or	d
	ld	c,a

check_noise:
	; Check if noise should be on
	ld	a,(ix+8)		; noise flag
	or	a
	jr	z,noise_off
	; Noise on: clear bit
	ld	a,e
	cpl
	and	c
	ld	c,a
	jr	write_mixer
noise_off:
	; Noise off: set bit
	ld	a,c
	or	e
	ld	c,a

write_mixer:
	; Write new mixer value
	ld	a,REG_MIXER
	out	(PSG_ADDR),a
	ld	a,c
	out	(PSG_WPORT),a

	pop	ix
	ret

;-----------------------------------------------
; void psg_channel_off(int channel)
; Disable channel (tone and noise off)
; channel: 0=A, 1=B, 2=C
;-----------------------------------------------
_psg_channel_off:
	push	ix
	ld	ix,0
	add	ix,sp

	; Read current mixer value
	ld	a,REG_MIXER
	out	(PSG_ADDR),a
	in	a,(PSG_RPORT)
	ld	c,a

	; Get channel number and create masks
	ld	a,(ix+4)
	ld	b,a
	ld	a,1
	or	a
	jr	z,got_mask2
shift_mask2:
	add	a,a
	dec	b
	jr	nz,shift_mask2
got_mask2:
	ld	d,a			; tone mask
	add	a,a
	add	a,a
	add	a,a			; noise mask = tone << 3

	; Set both bits (disable both)
	or	d
	or	c
	ld	c,a

	; Write mixer
	ld	a,REG_MIXER
	out	(PSG_ADDR),a
	ld	a,c
	out	(PSG_WPORT),a

	pop	ix
	ret

	end
