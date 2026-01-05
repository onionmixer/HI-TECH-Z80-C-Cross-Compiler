; dos2_time.as - MSX-DOS2 Date/Time Functions
; Date and time management for MSX-DOS 2.x
;
; void dos2_get_date(MSXDOS_DATE *date)
; void dos2_set_date(MSXDOS_DATE *date)
; void dos2_get_time(MSXDOS_TIME *time)
; void dos2_set_time(MSXDOS_TIME *time)
;
; MSXDOS_DATE structure: year (2 bytes), month (1), day (1)
; MSXDOS_TIME structure: hour (1), minute (1), second (1)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_dos2_get_date
	global	_dos2_set_date
	global	_dos2_get_time
	global	_dos2_set_time

; BDOS entry point and function numbers
BDOS_ENTRY	equ	0005h
BDOS_GETDATE	equ	2Ah		; Get date
BDOS_SETDATE	equ	2Bh		; Set date
BDOS_GETTIME	equ	2Ch		; Get time
BDOS_SETTIME	equ	2Dh		; Set time

;-----------------------------------------------
; void dos2_get_date(MSXDOS_DATE *date)
; Get current date
; date: pointer to MSXDOS_DATE structure
; On return: structure filled with year, month, day
;-----------------------------------------------
_dos2_get_date:
	push	ix
	ld	ix,0
	add	ix,sp

	; Call BDOS 2Ah - Get Date
	; Returns: HL = year, D = month, E = day
	ld	c,BDOS_GETDATE
	call	BDOS_ENTRY

	; Get pointer to date structure
	push	hl			; save year
	ld	l,(ix+4)
	ld	h,(ix+5)

	; Store year (2 bytes)
	pop	bc			; BC = year
	ld	(hl),c
	inc	hl
	ld	(hl),b
	inc	hl

	; Store month (1 byte)
	ld	(hl),d
	inc	hl

	; Store day (1 byte)
	ld	(hl),e

	pop	ix
	ret

;-----------------------------------------------
; void dos2_set_date(MSXDOS_DATE *date)
; Set current date
; date: pointer to MSXDOS_DATE structure
;-----------------------------------------------
_dos2_set_date:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get pointer to date structure
	ld	l,(ix+4)
	ld	h,(ix+5)

	; Get year (2 bytes) into HL
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	push	de			; save year

	; Get month into D
	ld	d,(hl)
	inc	hl

	; Get day into E
	ld	e,(hl)

	; Restore year to HL
	pop	hl

	; Call BDOS 2Bh - Set Date
	; HL = year, D = month, E = day
	ld	c,BDOS_SETDATE
	call	BDOS_ENTRY

	pop	ix
	ret

;-----------------------------------------------
; void dos2_get_time(MSXDOS_TIME *time)
; Get current time
; time: pointer to MSXDOS_TIME structure
; On return: structure filled with hour, minute, second
;-----------------------------------------------
_dos2_get_time:
	push	ix
	ld	ix,0
	add	ix,sp

	; Call BDOS 2Ch - Get Time
	; Returns: H = hour, L = minute, D = second
	ld	c,BDOS_GETTIME
	call	BDOS_ENTRY

	; Save results
	push	hl
	push	de

	; Get pointer to time structure
	ld	l,(ix+4)
	ld	h,(ix+5)

	; Restore results
	pop	de			; D = second
	pop	bc			; B = hour, C = minute

	; Store hour
	ld	(hl),b
	inc	hl

	; Store minute
	ld	(hl),c
	inc	hl

	; Store second
	ld	(hl),d

	pop	ix
	ret

;-----------------------------------------------
; void dos2_set_time(MSXDOS_TIME *time)
; Set current time
; time: pointer to MSXDOS_TIME structure
;-----------------------------------------------
_dos2_set_time:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get pointer to time structure
	ld	l,(ix+4)
	ld	h,(ix+5)

	; Get hour into H
	ld	b,(hl)
	inc	hl

	; Get minute into L
	ld	c,(hl)
	inc	hl

	; Get second into D
	ld	d,(hl)

	; Setup registers: H=hour, L=minute, D=second
	ld	h,b
	ld	l,c

	; Call BDOS 2Dh - Set Time
	ld	c,BDOS_SETTIME
	call	BDOS_ENTRY

	pop	ix
	ret

	end
