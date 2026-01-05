; dos2_env.as - MSX-DOS2 Environment Variable Functions
; Environment string management for MSX-DOS 2.x
;
; int dos2_getenv(char *name, char *buf, int maxlen)
; int dos2_setenv(char *name, char *value)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_dos2_getenv
	global	_dos2_setenv

; BDOS entry point and function numbers
BDOS_ENTRY	equ	0005h
BDOS_GETENV	equ	6Bh		; Get environment item
BDOS_SETENV	equ	6Ch		; Set environment item

;-----------------------------------------------
; int dos2_getenv(char *name, char *buf, int maxlen)
; Get environment variable value
; name: pointer to variable name (ASCIIZ)
; buf: buffer to store value
; maxlen: maximum buffer length
; Returns: 0 on success, error code otherwise
;-----------------------------------------------
_dos2_getenv:
	push	ix
	ld	ix,0
	add	ix,sp

	; HL = pointer to name string
	ld	l,(ix+4)
	ld	h,(ix+5)

	; DE = pointer to buffer
	ld	e,(ix+6)
	ld	d,(ix+7)

	; B = maximum length
	ld	a,(ix+8)
	ld	b,a

	; Call BDOS function 6Bh
	ld	c,BDOS_GETENV
	call	BDOS_ENTRY

	; Return result (A = 0 success, or error code)
	ld	l,a
	ld	h,0

	pop	ix
	ret

;-----------------------------------------------
; int dos2_setenv(char *name, char *value)
; Set environment variable
; name: pointer to variable name (ASCIIZ)
; value: pointer to value string (ASCIIZ)
; Returns: 0 on success, error code otherwise
;-----------------------------------------------
_dos2_setenv:
	push	ix
	ld	ix,0
	add	ix,sp

	; HL = pointer to name string
	ld	l,(ix+4)
	ld	h,(ix+5)

	; DE = pointer to value string
	ld	e,(ix+6)
	ld	d,(ix+7)

	; Call BDOS function 6Ch
	ld	c,BDOS_SETENV
	call	BDOS_ENTRY

	; Return result
	ld	l,a
	ld	h,0

	pop	ix
	ret

	end
