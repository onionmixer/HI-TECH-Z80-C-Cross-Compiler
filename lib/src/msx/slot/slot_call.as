; slot_call.as - MSX Interslot Call Functions
; Call routines in other slots using BIOS
;
; void slot_call(unsigned char slot, unsigned addr)
; void interslot_call(unsigned char slot, unsigned addr)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_slot_call
	global	_interslot_call

; BIOS routines
BIOS_CALSLT	equ	001Ch	; Interslot call

;-----------------------------------------------
; void slot_call(unsigned char slot, unsigned addr)
; Call routine in specified slot
; slot: slot number (bit 7 = expanded, bits 5-4 = secondary, bits 1-0 = primary)
; addr: address to call
;-----------------------------------------------
_slot_call:
_interslot_call:
	push	ix
	ld	ix,0
	add	ix,sp

	; Prepare IY with slot in high byte
	; CALSLT uses IY register: IYh = slot, IYl = 0
	ld	a,(ix+4)	; slot
	push	af
	pop	iy		; IY high byte = slot

	; Get address to call
	ld	l,(ix+6)
	ld	h,(ix+7)

	; IX will be destroyed, save it
	push	ix

	; Call BIOS CALSLT
	; IY = slot (high byte), IX = address to call
	push	hl
	pop	ix		; IX = address
	call	BIOS_CALSLT

	; Restore IX
	pop	ix

	pop	ix
	ret

	end
