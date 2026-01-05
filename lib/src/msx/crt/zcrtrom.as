; zcrtrom.as - MSX 16KB ROM Cartridge Startup
; ROM cartridge C runtime for HI-TECH Z80 C
;
; Memory map:
;   0x0000-0x3FFF: BIOS ROM (slot 0)
;   0x4000-0x7FFF: Cartridge ROM (this program)
;   0x8000-0xBFFF: Free or expansion
;   0xC000-0xFFFF: Main RAM
;
; Usage:
;   Link with: -Z -Ptext=4000h,data=0C000h,bss
;   Convert: objtohex -R4000h-7FFFh output.lnk output.hex
;
; This startup code:
; - Sets up ROM header for MSX BIOS detection
; - Initializes stack in main RAM
; - Calls main()
; - Loops forever on return

	psect	text

	global	start
	global	_main
	global	csv
	global	cret

; ============================================
; ROM Header (16 bytes, placed at 0x4000 by linker)
; ============================================

rom_header:
	defb	41h, 42h	; ROM signature 'AB'
	defw	init		; Initialization address
	defw	0		; STATEMENT handler (0 = none)
	defw	0		; DEVICE handler (0 = none)
	defw	0		; TEXT pointer (0 = none)
	defs	6, 0		; Reserved bytes

; ============================================
; Initialization Entry Point
; ============================================

init:
start:
	; Disable interrupts during setup
	di

	; Save slot configuration
	in	a,(0A8h)
	push	af

	; Setup stack in main RAM (page 3)
	ld	sp,0F380h	; Safe stack location

	; Enable interrupts
	ei

	; Call main()
	call	_main

	; Restore slot configuration
	pop	af
	out	(0A8h),a

	; Infinite loop (ROM cannot exit)
hang:
	jr	hang

; ============================================
; C Runtime Support
; ============================================

; csv - C stack frame entry
csv:
	pop	hl		; return address
	push	ix
	ld	ix,0
	add	ix,sp
	jp	(hl)

; cret - C stack frame exit
cret:
	ld	sp,ix
	pop	ix
	ret

	end
