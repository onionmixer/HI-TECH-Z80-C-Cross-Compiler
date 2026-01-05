; slot_util.as - MSX Slot Utility Functions
; Slot detection and search utilities
;
; int rom_get_slot(void)
; int rom_is_expanded(int slot)
; unsigned char slot_search(unsigned char *signature)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_rom_get_slot
	global	_rom_is_expanded
	global	_slot_search

; System variables
EXPTBL		equ	0FCC1h	; Expansion table

; BIOS routines
BIOS_RDSLT	equ	000Ch

;-----------------------------------------------
; int rom_get_slot(void)
; Get slot number of current executing code
; Returns: slot number (including expansion info)
;-----------------------------------------------
_rom_get_slot:
	; Read primary slot select
	in	a,(0A8h)
	rrca
	rrca			; Get page 1 bits
	and	03h
	ld	c,a		; C = primary slot

	; Check if expanded
	ld	hl,EXPTBL
	ld	b,0
	add	hl,bc
	ld	a,(hl)
	and	80h
	jr	z,gs_not_expanded

	; Expanded - get secondary slot
	ld	a,(0FFFFh)	; Secondary slot register
	cpl			; Invert (register is inverted)
	rrca
	rrca			; Get page 1 bits
	and	03h
	rlca
	rlca			; Shift to bits 5-4
	or	80h		; Set expanded flag
	or	c		; Combine with primary

gs_not_expanded:
	ld	a,c
	ld	l,a
	ld	h,0
	ret

;-----------------------------------------------
; int rom_is_expanded(int slot)
; Check if slot is expanded
; slot: primary slot number (0-3)
; Returns: 1 if expanded, 0 if not
;-----------------------------------------------
_rom_is_expanded:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get slot number
	ld	a,(ix+4)
	and	03h

	; Check expansion table
	ld	hl,EXPTBL
	ld	c,a
	ld	b,0
	add	hl,bc
	ld	a,(hl)
	and	80h
	jr	z,ie_not_exp

	ld	hl,1
	jr	ie_done

ie_not_exp:
	ld	hl,0

ie_done:
	pop	ix
	ret

;-----------------------------------------------
; unsigned char slot_search(unsigned char *signature)
; Search all slots for ROM with given signature
; signature: pointer to 2-byte signature (e.g., "AB")
; Returns: slot number if found, 0xFF if not found
;-----------------------------------------------
_slot_search:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get signature pointer
	ld	l,(ix+4)
	ld	h,(ix+5)
	ld	e,(hl)		; E = first byte
	inc	hl
	ld	d,(hl)		; D = second byte

	; Search all slots (0-3)
	ld	b,0		; Primary slot counter

search_primary:
	; Check if expanded
	ld	hl,EXPTBL
	ld	c,b
	push	bc
	ld	b,0
	add	hl,bc
	pop	bc
	ld	a,(hl)
	and	80h
	jr	z,search_single

	; Expanded slot - search all 4 secondary slots
	ld	c,0		; Secondary slot counter

search_secondary:
	; Build slot byte: 80h | (secondary << 2) | primary
	ld	a,c
	rlca
	rlca
	or	80h
	or	b
	call	check_slot
	jr	z,found_slot

	inc	c
	ld	a,c
	cp	4
	jr	nz,search_secondary
	jr	next_primary

search_single:
	; Non-expanded slot
	ld	a,b
	call	check_slot
	jr	z,found_slot

next_primary:
	inc	b
	ld	a,b
	cp	4
	jr	nz,search_primary

	; Not found
	ld	l,0FFh
	ld	h,0
	jr	search_done

found_slot:
	ld	l,a
	ld	h,0

search_done:
	pop	ix
	ret

;-----------------------------------------------
; Helper: Check if slot contains ROM signature
; A = slot number
; D,E = signature bytes
; Returns: Z flag set if found
;-----------------------------------------------
check_slot:
	push	de
	push	bc
	push	af

	; Read first byte at 0x4000
	ld	hl,4000h
	call	BIOS_RDSLT
	cp	e
	jr	nz,check_fail

	; Read second byte at 0x4001
	pop	af
	push	af
	ld	hl,4001h
	call	BIOS_RDSLT
	cp	d
	jr	nz,check_fail

	; Found - set Z flag
	xor	a
	jr	check_done

check_fail:
	; Not found - clear Z flag
	or	1

check_done:
	pop	af
	pop	bc
	pop	de
	ret

	end
