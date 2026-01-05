; dos_file.as - MSX-DOS File Operations
; File and disk operations for MSX-DOS
;
; int dos_get_drive(void)
; void dos_set_drive(int drive)
; int dos_version(void)
; void dos_set_dma(void *addr)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_dos_get_drive
	global	_dos_set_drive
	global	_dos_version
	global	_dos_set_dma

; BDOS entry point and function numbers
BDOS_ENTRY	equ	0005h
BDOS_SELDSK	equ	0Eh		; Select disk
BDOS_GETDSK	equ	19h		; Get current disk
BDOS_VERSION	equ	0Ch		; Get version
BDOS_SETDMA	equ	1Ah		; Set DMA address

;-----------------------------------------------
; int dos_get_drive(void)
; Get current drive
; Returns: drive number (0=A, 1=B, etc.)
;-----------------------------------------------
_dos_get_drive:
	ld	c,BDOS_GETDSK
	call	BDOS_ENTRY
	ld	l,a
	ld	h,0
	ret

;-----------------------------------------------
; void dos_set_drive(int drive)
; Select drive
; drive: drive number (0=A, 1=B, etc.)
;-----------------------------------------------
_dos_set_drive:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	e,(ix+4)		; drive number
	ld	c,BDOS_SELDSK
	call	BDOS_ENTRY

	pop	ix
	ret

;-----------------------------------------------
; int dos_version(void)
; Get DOS version
; Returns: version number (0 for CP/M, 2 for DOS2)
;-----------------------------------------------
_dos_version:
	ld	c,BDOS_VERSION
	call	BDOS_ENTRY
	ld	l,a
	ld	h,0
	ret

;-----------------------------------------------
; void dos_set_dma(void *addr)
; Set DMA address for file operations
; addr: DMA buffer address
;-----------------------------------------------
_dos_set_dma:
	push	ix
	ld	ix,0
	add	ix,sp

	ld	e,(ix+4)
	ld	d,(ix+5)
	ld	c,BDOS_SETDMA
	call	BDOS_ENTRY

	pop	ix
	ret

	end
