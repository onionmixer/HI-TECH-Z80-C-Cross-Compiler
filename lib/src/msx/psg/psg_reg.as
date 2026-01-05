; psg_reg.as - PSG Register Access Functions
; MSX PSG (AY-3-8910) low-level register access
;
; void psg_write(int reg, int value) - Write to PSG register
; int psg_read(int reg) - Read from PSG register
;
; HI-TECH Z80 C calling convention:
; - Parameters passed on stack (IX+4, IX+6, ...)
; - Return value in HL (16-bit) or L (8-bit)

	psect	text

	global	_psg_write
	global	_psg_read

; PSG I/O port addresses
PSG_ADDR	equ	0A0h		; Register address port
PSG_WPORT	equ	0A1h		; Data write port
PSG_RPORT	equ	0A2h		; Data read port

;-----------------------------------------------
; void psg_write(int reg, int value)
; Write value to PSG register
; reg: PSG register number (0-15)
; value: value to write
;-----------------------------------------------
_psg_write:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get register number
	ld	a,(ix+4)
	out	(PSG_ADDR),a		; Select register

	; Get value and write
	ld	a,(ix+6)
	out	(PSG_WPORT),a		; Write value

	pop	ix
	ret

;-----------------------------------------------
; int psg_read(int reg)
; Read value from PSG register
; reg: PSG register number (0-15)
; Returns: register value in L
;-----------------------------------------------
_psg_read:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get register number
	ld	a,(ix+4)
	out	(PSG_ADDR),a		; Select register

	; Read value
	in	a,(PSG_RPORT)
	ld	l,a
	ld	h,0

	pop	ix
	ret

	end
