; chsns.as - MSX BIOS keyboard buffer check wrapper
;
; int chsns(void)
;   Check if character is available in keyboard buffer
;
; BIOS entry: 0x009C
; Output: Z flag = 1 if buffer empty, 0 if character available
;

	psect	text

	global	_chsns

BIOS_CHSNS	equ	009Ch

_chsns:
	call	BIOS_CHSNS
	ld	hl,0		; Assume no character
	ret	z		; Return 0 if empty
	inc	hl		; Return 1 if character available
	ret

	end
