; zcrtrom32.as - MSX 32KB ROM Cartridge Startup
; ROM cartridge C runtime for HI-TECH Z80 C
;
; Memory map:
;   0x0000-0x3FFF: BIOS ROM (slot 0)
;   0x4000-0x7FFF: Cartridge ROM (page 1)
;   0x8000-0xBFFF: Cartridge ROM (page 2)
;   0xC000-0xFFFF: Main RAM
;
; Usage:
;   Link with: -Z -Ptext=4000h,data=0C000h,bss
;   Convert: objtohex output.lnk output.hex then hex2bin
;
; 32KB ROM uses both page 1 and page 2

	psect	text,global,pure
	psect	data,global
	psect	bss,global

	psect	text

	global	start,_main,_exit,__Hbss,__Lbss,csv,cret

; ============================================
; ROM Header (16 bytes, placed at 0x4000 by linker)
; ============================================

rom_header:
	defb	41h, 42h	; ROM signature 'AB'
	defw	init		; Initialization address
	defw	0		; STATEMENT handler
	defw	0		; DEVICE handler
	defw	0		; TEXT pointer
	defs	6, 0		; Reserved

; ============================================
; Initialization Entry Point
; ============================================

init:
start:
	di

	; Get current slot configuration
	call	get_my_slot
	push	af		; Save slot number

	; Enable our ROM in page 2 (0x8000-0xBFFF)
	; Read current slot select
	in	a,(0A8h)
	and	0F0h		; Keep page 3 setting
	ld	b,a

	; Get our slot and put it in pages 1 and 2
	pop	af
	push	af
	ld	c,a
	and	03h
	rlca
	rlca
	rlca
	rlca			; Shift to page 2 position
	or	b
	ld	b,a

	ld	a,c
	and	03h
	rlca
	rlca			; Shift to page 1 position
	or	b
	out	(0A8h),a

	; Setup stack in main RAM (page 3)
	ld	sp,0F380h

	; Clear BSS section
	ld	de,__Lbss	; Start of BSS
	ld	hl,__Hbss	; End of BSS
	or	a
	sbc	hl,de		; Calculate size
	jr	z,skip_bss	; Skip if size is 0
	ld	c,l
	ld	b,h
	dec	bc
	ld	l,e
	ld	h,d
	inc	de
	ld	(hl),0
	ldir
skip_bss:

	ei

	; Call main()
	call	_main

	; Fall through to _exit

; _exit - ROM exit (just loops forever)
_exit:
	; Restore slot and loop
	pop	af
hang:
	jr	hang

; ============================================
; Helper: Get slot number of current ROM
; Returns: A = slot number (with expansion info)
; ============================================

get_my_slot:
	in	a,(0A8h)
	rrca
	rrca			; Get page 1 slot
	and	03h
	ld	c,a

	; Check if expanded slot
	ld	hl,0FCC1h	; EXPTBL
	ld	b,0
	add	hl,bc
	ld	a,(hl)
	and	80h
	jr	z,not_expanded

	; Expanded slot
	or	c
	ld	c,a
	ld	a,(0FFFFh)
	cpl
	rrca
	rrca
	and	03h
	rlca
	rlca
	or	c

not_expanded:
	ld	a,c
	ret

; ============================================
; C Runtime Support
; ============================================

csv:
	pop	hl
	push	ix
	ld	ix,0
	add	ix,sp
	jp	(hl)

cret:
	ld	sp,ix
	pop	ix
	ret

	end	start
