; dos_io.as - MSX-DOS Console I/O Functions
; Basic console I/O for MSX-DOS
;
; int dos_getchar(void)
; void dos_putchar(char c)
; int dos_kbhit(void)
; void dos_puts(char *str)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_dos_getchar
	global	_dos_putchar
	global	_dos_kbhit
	global	_dos_puts

; BDOS entry point and function numbers
BDOS_ENTRY	equ	0005h
BDOS_CONIN	equ	01h		; Console input
BDOS_CONOUT	equ	02h		; Console output
BDOS_CONST	equ	0Bh		; Console status
BDOS_PRINT	equ	09h		; Print string

;-----------------------------------------------
; int dos_getchar(void)
; Read character from console
; Returns: character read
;-----------------------------------------------
_dos_getchar:
	ld	c,BDOS_CONIN
	call	BDOS_ENTRY
	ld	l,a
	ld	h,0
	ret

;-----------------------------------------------
; void dos_putchar(char c)
; Write character to console
; c: character to write
;-----------------------------------------------
_dos_putchar:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	e,(ix+4)		; character
	ld	c,BDOS_CONOUT
	call	BDOS_ENTRY

	pop	ix
	ret

;-----------------------------------------------
; int dos_kbhit(void)
; Check if key is available
; Returns: 0 if no key, 0xFF if key available
;-----------------------------------------------
_dos_kbhit:
	ld	c,BDOS_CONST
	call	BDOS_ENTRY
	ld	l,a
	ld	h,0
	ret

;-----------------------------------------------
; void dos_puts(char *str)
; Print string ($ terminated)
; str: pointer to string
;-----------------------------------------------
_dos_puts:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	e,(ix+4)
	ld	d,(ix+5)
	ld	c,BDOS_PRINT
	call	BDOS_ENTRY

	pop	ix
	ret

	end
