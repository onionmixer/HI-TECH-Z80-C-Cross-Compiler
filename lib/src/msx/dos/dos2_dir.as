; dos2_dir.as - MSX-DOS2 Directory Functions
; Subdirectory support for MSX-DOS 2.x
;
; int dos2_mkdir(char *path)
; int dos2_rmdir(char *path)
; int dos2_chdir(char *path)
; int dos2_getcwd(char *buf, int maxlen)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_dos2_mkdir
	global	_dos2_rmdir
	global	_dos2_chdir
	global	_dos2_getcwd

; BDOS entry point and function numbers
BDOS_ENTRY	equ	0005h
BDOS_MKDIR	equ	39h		; Create directory
BDOS_RMDIR	equ	3Ah		; Remove directory
BDOS_CHDIR	equ	3Bh		; Change directory
BDOS_GETCWD	equ	47h		; Get current directory

;-----------------------------------------------
; int dos2_mkdir(char *path)
; Create a subdirectory
; path: pointer to path string (ASCIIZ)
; Returns: 0 on success, error code otherwise
;-----------------------------------------------
_dos2_mkdir:
	push	ix
	ld	ix,0
	add	ix,sp

	; DE = pointer to path string
	ld	e,(ix+4)
	ld	d,(ix+5)

	; Call BDOS 39h - Create Directory
	ld	c,BDOS_MKDIR
	call	BDOS_ENTRY

	; Return result
	ld	l,a
	ld	h,0

	pop	ix
	ret

;-----------------------------------------------
; int dos2_rmdir(char *path)
; Remove a subdirectory
; path: pointer to path string (ASCIIZ)
; Returns: 0 on success, error code otherwise
;-----------------------------------------------
_dos2_rmdir:
	push	ix
	ld	ix,0
	add	ix,sp

	; DE = pointer to path string
	ld	e,(ix+4)
	ld	d,(ix+5)

	; Call BDOS 3Ah - Remove Directory
	ld	c,BDOS_RMDIR
	call	BDOS_ENTRY

	; Return result
	ld	l,a
	ld	h,0

	pop	ix
	ret

;-----------------------------------------------
; int dos2_chdir(char *path)
; Change current directory
; path: pointer to path string (ASCIIZ)
; Returns: 0 on success, error code otherwise
;-----------------------------------------------
_dos2_chdir:
	push	ix
	ld	ix,0
	add	ix,sp

	; DE = pointer to path string
	ld	e,(ix+4)
	ld	d,(ix+5)

	; Call BDOS 3Bh - Change Directory
	ld	c,BDOS_CHDIR
	call	BDOS_ENTRY

	; Return result
	ld	l,a
	ld	h,0

	pop	ix
	ret

;-----------------------------------------------
; int dos2_getcwd(char *buf, int maxlen)
; Get current working directory
; buf: buffer to store path
; maxlen: maximum buffer length
; Returns: 0 on success, error code otherwise
;-----------------------------------------------
_dos2_getcwd:
	push	ix
	ld	ix,0
	add	ix,sp

	; DE = pointer to buffer
	ld	e,(ix+4)
	ld	d,(ix+5)

	; B = drive (0 = current)
	ld	b,0

	; Call BDOS 47h - Get Current Directory
	ld	c,BDOS_GETCWD
	call	BDOS_ENTRY

	; Return result
	ld	l,a
	ld	h,0

	pop	ix
	ret

	end
