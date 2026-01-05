; cls.as - MSX BIOS clear screen wrapper
;
; void cls(void)
;   Clear the screen
;
; BIOS entry: 0x00C3
;

	psect	text

	global	_cls

BIOS_CLS	equ	00C3h

_cls:
	call	BIOS_CLS
	ret

	end
