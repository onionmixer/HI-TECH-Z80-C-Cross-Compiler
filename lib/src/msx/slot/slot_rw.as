; slot_rw.as - MSX Slot Read/Write Functions
; Interslot memory access using BIOS
;
; unsigned char slot_read(unsigned char slot, unsigned addr)
; void slot_write(unsigned char slot, unsigned addr, unsigned char value)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_slot_read
	global	_slot_write

; BIOS routines
BIOS_RDSLT	equ	000Ch	; Read slot
BIOS_WRSLT	equ	0014h	; Write slot

;-----------------------------------------------
; unsigned char slot_read(unsigned char slot, unsigned addr)
; Read byte from specified slot
; slot: slot number (bit 7 = expanded, bits 5-4 = secondary, bits 1-0 = primary)
; addr: address to read
; Returns: byte read
;-----------------------------------------------
_slot_read:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get slot
	ld	a,(ix+4)

	; Get address
	ld	l,(ix+6)
	ld	h,(ix+7)

	; Call BIOS RDSLT
	; A = slot, HL = address
	; Returns: A = byte read
	call	BIOS_RDSLT

	; Return in HL
	ld	l,a
	ld	h,0

	pop	ix
	ret

;-----------------------------------------------
; void slot_write(unsigned char slot, unsigned addr, unsigned char value)
; Write byte to specified slot
; slot: slot number
; addr: address to write
; value: byte to write
;-----------------------------------------------
_slot_write:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get slot
	ld	a,(ix+4)

	; Get address
	ld	l,(ix+6)
	ld	h,(ix+7)

	; Get value
	ld	e,(ix+8)

	; Call BIOS WRSLT
	; A = slot, HL = address, E = value
	call	BIOS_WRSLT

	pop	ix
	ret

	end
