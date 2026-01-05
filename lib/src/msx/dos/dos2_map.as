; dos2_map.as - MSX-DOS2 Memory Mapper Functions
; Memory mapper support for MSX-DOS 2.x
;
; int dos2_get_mapper_info(void)
; int dos2_alloc_segment(void)
; void dos2_free_segment(int segment)
; void dos2_put_segment(int page, int segment)
; int dos2_get_segment(int page)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_dos2_get_mapper_info
	global	_dos2_alloc_segment
	global	_dos2_free_segment
	global	_dos2_put_segment
	global	_dos2_get_segment

; BDOS entry point
BDOS_ENTRY	equ	0005h

; Mapper support routines (in extended BIOS)
; These are accessed via EXTBIO call
EXTBIO		equ	0FFCAh		; Extended BIOS call

; Mapper function codes
MAP_GET_INFO	equ	0		; Get mapper info
MAP_ALLOC_SEG	equ	1		; Allocate segment
MAP_FREE_SEG	equ	2		; Free segment
MAP_PUT_SEG	equ	3		; Put segment in page
MAP_GET_SEG	equ	4		; Get segment from page

; Mapper support entry (stored by DOS2)
MAPPER_ENTRY	equ	0FCC8h		; Mapper support entry pointer

;-----------------------------------------------
; int dos2_get_mapper_info(void)
; Get memory mapper information
; Returns: number of segments available
;-----------------------------------------------
_dos2_get_mapper_info:
	; Get mapper support entry
	ld	hl,(MAPPER_ENTRY)
	ld	a,h
	or	l
	jr	z,no_mapper

	; Call mapper routine: function 0 = get info
	ld	a,MAP_GET_INFO
	call	call_mapper

	; Return number of segments in HL
	ret

no_mapper:
	ld	hl,0
	ret

;-----------------------------------------------
; int dos2_alloc_segment(void)
; Allocate a memory segment
; Returns: segment number (0-255), or -1 on error
;-----------------------------------------------
_dos2_alloc_segment:
	; Get mapper support entry
	ld	hl,(MAPPER_ENTRY)
	ld	a,h
	or	l
	jr	z,alloc_error

	; Call mapper routine: function 1 = allocate
	; A = 0 for user segment, 1 for system segment
	ld	a,MAP_ALLOC_SEG
	ld	b,0			; user segment
	call	call_mapper

	; Check for error (carry set)
	jr	c,alloc_error

	; Return segment in HL
	ld	l,a
	ld	h,0
	ret

alloc_error:
	ld	hl,-1
	ret

;-----------------------------------------------
; void dos2_free_segment(int segment)
; Free a memory segment
; segment: segment number to free
;-----------------------------------------------
_dos2_free_segment:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get mapper support entry
	ld	hl,(MAPPER_ENTRY)
	ld	a,h
	or	l
	jr	z,free_done

	; Get segment number
	ld	a,(ix+4)

	; Call mapper routine: function 2 = free
	push	af
	ld	a,MAP_FREE_SEG
	pop	bc			; B = segment
	call	call_mapper

free_done:
	pop	ix
	ret

;-----------------------------------------------
; void dos2_put_segment(int page, int segment)
; Put segment in specified page
; page: page number (0-3)
; segment: segment number
;-----------------------------------------------
_dos2_put_segment:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get mapper support entry
	ld	hl,(MAPPER_ENTRY)
	ld	a,h
	or	l
	jr	z,put_done

	; Get page and segment
	ld	b,(ix+4)		; page
	ld	a,(ix+6)		; segment

	; Output to mapper port
	; Page 0: port FCh
	; Page 1: port FDh
	; Page 2: port FEh
	; Page 3: port FFh
	ld	c,0FCh
	add	a,b			; adjust port by page
	ld	c,a
	ld	a,(ix+6)		; segment
	out	(c),a

put_done:
	pop	ix
	ret

;-----------------------------------------------
; int dos2_get_segment(int page)
; Get segment number in specified page
; page: page number (0-3)
; Returns: segment number
;-----------------------------------------------
_dos2_get_segment:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get page number
	ld	a,(ix+4)

	; Read from mapper port
	; Page 0: port FCh, Page 1: FDh, etc.
	add	a,0FCh
	ld	c,a
	in	a,(c)

	ld	l,a
	ld	h,0

	pop	ix
	ret

;-----------------------------------------------
; Helper: call mapper support routine
; A = function code
;-----------------------------------------------
call_mapper:
	push	af
	ld	hl,(MAPPER_ENTRY)
	ld	a,h
	or	l
	jr	z,mapper_none
	pop	af
	jp	(hl)

mapper_none:
	pop	af
	scf				; set carry for error
	ret

	end
