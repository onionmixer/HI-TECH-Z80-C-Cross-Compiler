; bdos.as - MSX-DOS BDOS Call Wrapper
; Low-level BDOS system call interface
;
; int bdos(int func, int de)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_bdos

; BDOS entry point
BDOS_ENTRY	equ	0005h

;-----------------------------------------------
; int bdos(int func, int de)
; Call BDOS with function number and DE argument
; func: BDOS function number (passed in C register)
; de: argument (passed in DE register)
; Returns: result in HL (A extended to HL)
;-----------------------------------------------
_bdos:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get function number
	ld	c,(ix+4)

	; Get DE argument
	ld	e,(ix+6)
	ld	d,(ix+7)

	; Call BDOS
	call	BDOS_ENTRY

	; Return A in HL
	ld	l,a
	ld	h,0

	pop	ix
	ret

	end
