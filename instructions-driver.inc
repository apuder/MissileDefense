; Shared instruction border scheduler; periods are in eight-T-state units.
; This state is disjoint from the death cache and reused only on menu screens.
snd_border_timer: equ 0d7f1h
snd_border_dest: equ 0d7f3h
snd_border_source: equ 0d7f5h
snd_border_remaining: equ 0d7f7h
snd_border_stage: equ 0d7f8h
snd_border_delta: equ 0d7f9h
snd_border_job_timer: equ 0d7fbh

snd_instructions_init:
	ld hl,0
	ld (snd_border_timer),hl
	ld (snd_border_job_timer),hl
	ld a,4
	ld (snd_border_stage),a
	xor a
	ld (ext_ABL),a
	ret
snd_instructions_idle:
	call snd_instructions_quiet_work
	jp int_TTFRM_CONT
; Fixed 162-T gap CALL. Read the next pitch without moving the score pointer.
snd_instructions_gap:
	call snd_stop
	push hl
	push af
	inc hl
	inc hl
	ld a,(hl)
	sub SND_INSTRUCTIONS_HIGH_SUB
	ld d,a
	pop af
	pop hl
	ret

; Restore the original 26*G+5-T rest budget while servicing the border in
; 1144-T quanta (=44 delay iterations). A 1..44-iteration tail always remains.
snd_instructions_rest:
	push hl
	push de
	ld h,b
	ld l,c
	ld de,SND_INSTRUCTIONS_REST_TICKS
	ld (snd_border_delta),de
	ld a,0
	ld a,0
	nop
	nop ; 22 T
	ld a,0
	inc bc
	dec bc
	inc bc ; 25 T
	ld de,0fff1h ; Fifteen native delay iterations pay all fixed overhead
	add hl,de
	ex de,hl
	ld bc,0
snd_instructions_rest_loop:
	ld hl,0ffd3h ; -45: continue only when at least 45 iterations remain
	add hl,de
	jp nc,snd_instructions_rest_tail
	inc hl
	ex de,hl ; Subtract 44 iterations
	call snd_instructions_quiet_work
	ld b,5
snd_instructions_rest_padding:
	djnz snd_instructions_rest_padding
	nop
	nop
	jp snd_instructions_rest_loop
snd_instructions_rest_tail:
	ld h,d
	ld l,e
	ld b,h
	ld c,l
	add hl,hl
	add hl,de
	add hl,hl
	add hl,hl
	add hl,de ; 13*remaining
	srl h
	rr l
	srl h
	rr l
	ld de,SND_INSTRUCTIONS_TAIL_TICKS
	add hl,de
	ex de,hl
	ld hl,(snd_border_timer)
	or a
	sbc hl,de
	ld (snd_border_timer),hl
	ld h,b
	ld l,c
snd_instructions_rest_native:
	dec hl
	ld a,h
	or l
	jr nz,snd_instructions_rest_native
	pop de
	pop hl
	jp snd_intro_note

; Repeating native border patterns. Horizontal regions copy sixteen bytes;
; vertical regions copy four, so only short pattern tables are needed.
snd_border_left_pattern:
	defb 080h,0b0h,08ch,083h,080h,0b0h,08ch,083h
snd_border_right_pattern:
	defb 080h,083h,08ch,0b0h,080h,083h,08ch,0b0h
snd_border_top_pattern:
	defb 08ch,080h,080h,080h,08ch,080h,080h,080h
	defb 08ch,080h,080h,080h,08ch,080h,080h,080h
	defb 08ch,080h,080h,080h
snd_border_bottom_pattern:
	defb 0b0h,080h,080h,080h,0b0h,080h,080h,080h
	defb 0b0h,080h,080h,080h,0b0h,080h,080h,080h
	defb 0b0h,080h,080h,080h
