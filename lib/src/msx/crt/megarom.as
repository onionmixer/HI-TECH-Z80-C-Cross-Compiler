; megarom.as - MegaROM Bank Switching Functions
; Support for various MegaROM mapper types
;
; void rom_set_bank_konami(int bank, int page)
; void rom_set_bank_ascii8(int bank, int page)
; void rom_set_bank_ascii16(int bank, int page)
;
; HI-TECH Z80 C calling convention

	psect	text

	global	_rom_set_bank_konami
	global	_rom_set_bank_ascii8
	global	_rom_set_bank_ascii16

; ============================================
; Konami Mapper (without SCC)
; Bank registers: 0x6000, 0x8000, 0xA000
; Page 0 (0x4000-0x5FFF) is fixed
; ============================================

_rom_set_bank_konami:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get bank number
	ld	a,(ix+4)

	; Get page number (1-3)
	ld	b,(ix+6)

	; Determine register address based on page
	ld	hl,6000h	; Default to page 1
	dec	b
	jr	z,konami_write
	ld	hl,8000h	; Page 2
	dec	b
	jr	z,konami_write
	ld	hl,0A000h	; Page 3

konami_write:
	ld	(hl),a		; Write bank number

	pop	ix
	ret

; ============================================
; ASCII 8KB Mapper
; Bank registers: 0x6000, 0x6800, 0x7000, 0x7800
; 4 banks of 8KB each
; ============================================

_rom_set_bank_ascii8:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get bank number
	ld	a,(ix+4)

	; Get page number (0-3)
	ld	b,(ix+6)

	; Calculate register address: 0x6000 + (page * 0x800)
	ld	hl,6000h
	ld	de,0800h

ascii8_loop:
	ld	c,b
	ld	b,0
	or	a
	jr	z,ascii8_write
	dec	c
	jr	z,ascii8_write
ascii8_add:
	add	hl,de
	dec	c
	jr	nz,ascii8_add

ascii8_write:
	ld	(hl),a		; Write bank number

	pop	ix
	ret

; ============================================
; ASCII 16KB Mapper
; Bank registers: 0x6000, 0x7000
; 2 banks of 16KB each
; ============================================

_rom_set_bank_ascii16:
	push	ix
	ld	ix,0
	add	ix,sp

	; Get bank number
	ld	a,(ix+4)

	; Get page number (0-1)
	ld	b,(ix+6)

	; Page 0: register at 0x6000
	; Page 1: register at 0x7000
	ld	hl,6000h
	dec	b
	jr	z,ascii16_write
	ld	hl,7000h

ascii16_write:
	ld	(hl),a		; Write bank number

	pop	ix
	ret

	end
