	psect	text
	global	_add
_add:
	jp	f10
f11:
	ld	e,(ix+6)
	ld	d,(ix+1+6)
	ld	l,(ix+4)
	ld	h,(ix+1+4)
	add	hl,de
	jp	l1
l1:
	pop	ix
	ret
f10:
	push	ix
	ld	ix,0
	add	ix,sp
	jp	f11
	global	_multiply
_multiply:
	jp	f20
f21:
	ld	(ix+-2),.low.0
	ld	(ix+1+-2),.high.0
	jp	l3
l4:
	ld	e,(ix+4)
	ld	d,(ix+1+4)
	ld	l,(ix+-2)
	ld	h,(ix+1+-2)
	add	hl,de
	ld	(ix+-2),l
	ld	(ix+1+-2),h
	ld	l,(ix+6)
	ld	h,(ix+1+6)
	dec	hl
	ld	(ix+6),l
	ld	(ix+1+6),h
l3:
	ld	de,1
	ld	l,(ix+6)
	ld	h,(ix+1+6)
	global	wrelop
	call	wrelop
	jp	age,l4
l5:
	ld	l,(ix+-2)
	ld	h,(ix+1+-2)
	jp	l2
l2:
	ld	sp,ix
	pop	ix
	ret
f20:
	push	ix
	ld	ix,0
	add	ix,sp
	push	bc
	jp	f21
	global	_main
_main:
	jp	f30
f31:
	ld	(ix+-2),.low.5
	ld	(ix+1+-2),.high.5
	ld	(ix+-4),.low.3
	ld	(ix+1+-4),.high.3
	ld	l,(ix+-4)
	ld	h,(ix+1+-4)
	push	hl
	ld	l,(ix+-2)
	ld	h,(ix+1+-2)
	push	hl
	call	_add
	pop	bc
	pop	bc

	ld	(ix+-6),l
	ld	(ix+1+-6),h
	ld	l,(ix+-4)
	ld	h,(ix+1+-4)
	push	hl
	ld	l,(ix+-2)
	ld	h,(ix+1+-2)
	push	hl
	call	_multiply
	pop	bc
	pop	bc

	ld	(ix+-8),l
	ld	(ix+1+-8),h
	ld	e,(ix+-8)
	ld	d,(ix+1+-8)
	ld	l,(ix+-6)
	ld	h,(ix+1+-6)
	or	a
	sbc	hl,de
	ld	de,7
	add	hl,de
	jp	l6
l6:
	ld	sp,ix
	pop	ix
	ret
f30:
	push	ix
	ld	ix,0
	add	ix,sp
	push	bc
	push	bc
	push	bc
	push	bc
	jp	f31
