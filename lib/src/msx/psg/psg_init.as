; psg_init.as - PSG Initialization Functions
; MSX PSG (AY-3-8910) initialization
;
; void psg_init(void) - Initialize PSG (silence all channels)
; void psg_silence(void) - Silence all channels
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_psg_init
	global	_psg_silence

; PSG I/O port addresses
PSG_ADDR	equ	0A0h
PSG_WPORT	equ	0A1h

; PSG Register numbers
REG_MIXER	equ	7
REG_A_VOL	equ	8
REG_B_VOL	equ	9
REG_C_VOL	equ	10

;-----------------------------------------------
; void psg_init(void)
; Initialize PSG - silence all channels and set mixer
;-----------------------------------------------
_psg_init:
	; Set mixer: all tone and noise off, I/O as input
	ld	a,REG_MIXER
	out	(PSG_ADDR),a
	ld	a,3Fh			; All tone/noise disabled
	out	(PSG_WPORT),a

	; Fall through to silence

;-----------------------------------------------
; void psg_silence(void)
; Silence all channels by setting volume to 0
;-----------------------------------------------
_psg_silence:
	; Channel A volume = 0
	ld	a,REG_A_VOL
	out	(PSG_ADDR),a
	xor	a
	out	(PSG_WPORT),a

	; Channel B volume = 0
	ld	a,REG_B_VOL
	out	(PSG_ADDR),a
	xor	a
	out	(PSG_WPORT),a

	; Channel C volume = 0
	ld	a,REG_C_VOL
	out	(PSG_ADDR),a
	xor	a
	out	(PSG_WPORT),a

	ret

	end
