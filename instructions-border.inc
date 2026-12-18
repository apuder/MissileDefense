; Counted 1018-T work CALL. Musical waves and quiet/idle ticks share this
; renderer; padding keeps both sounding half waves equal to the old theme.
; BC/DE/HL and index/alternate registers are preserved; AF is scratch.
snd_instructions_wave:
	push bc
	push de
	push hl
	call snd_instructions_key
	ld l,c
	ld h,0
	add hl,hl
	add hl,hl
	ld de,15
	add hl,de
	ex de,hl ; floor((32*C+121)/8)
	jp snd_border_tick
snd_border_tick:
	ld hl,(snd_border_timer)
	or a
	sbc hl,de
	ld (snd_border_timer),hl
	ld a,(snd_border_stage)
	cp 4
	jp z,snd_border_wait
	jp snd_border_job_clock
snd_border_job_ready:
	ld a,(snd_border_remaining)
	or a
	jp z,snd_border_region_init
	ld a,(snd_border_stage)
	or a
	jp z,snd_border_left
	dec a
	jp z,snd_border_top
	dec a
	jp z,snd_border_right
	jp snd_border_bottom
snd_border_region_init:
	ld a,(snd_border_stage)
	add a,a
	ld e,a
	ld d,0
	ld hl,snd_border_destinations
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	ld (snd_border_dest),de
	ld a,(ext_ABL)
	add a,a
	add a,a
	add a,a
	ld e,a
	ld a,(snd_border_stage)
	add a,a
	add a,e
	ld e,a
	ld d,0
	ld hl,snd_border_sources
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	ld (snd_border_source),de
	ld a,(snd_border_stage)
	ld e,a
	ld d,0
	ld hl,snd_border_sizes
	add hl,de
	ld a,(hl)
	ld (snd_border_remaining),a
	ld a,e
	cp 2
	jp z,snd_border_corners
	jp snd_border_pad_init
snd_border_corners:
	ld a,(ext_ABL)
	ld e,a
	ld d,0
	ld hl,snd_border_first_corner
	add hl,de
	ld a,(hl)
	ld (03c00h),a
	ld hl,snd_border_last_corner
	add hl,de
	ld a,(hl)
	ld (03c3fh),a
	jp snd_border_pad_corners

snd_border_left:
	ld hl,(snd_border_source)
	ld de,(snd_border_dest)
	ld a,(snd_border_remaining)
	cp 4
	jp nc,snd_border_left_four
	ld b,a
	jp snd_border_left_bytes
snd_border_left_four:
	ld b,4
snd_border_left_bytes:
	ld c,b
snd_border_left_loop:
	ld a,(hl)
	ld (de),a
	inc hl
	ld a,e
	sub 040h
	ld e,a
	ld a,d
	sbc a,0
	ld d,a
	djnz snd_border_left_loop
	ld (snd_border_dest),de
	ld a,(snd_border_remaining)
	sub c
	ld (snd_border_remaining),a
	jp z,snd_border_left_done
	jp snd_border_pad_left
snd_border_left_done:
	ld a,1
	ld (snd_border_stage),a
	jp snd_border_pad_left_done

snd_border_top:
	ld hl,(snd_border_source)
	ld de,(snd_border_dest)
	ld bc,16
	ldir
	ld (snd_border_dest),de
	ld a,(snd_border_remaining)
	sub 16
	ld (snd_border_remaining),a
	jp z,snd_border_top_done
	jp snd_border_pad_top
snd_border_top_done:
	ld a,2
	ld (snd_border_stage),a
	jp snd_border_pad_top_done

snd_border_right:
	ld hl,(snd_border_source)
	ld de,(snd_border_dest)
	ld a,(snd_border_remaining)
	cp 4
	jp nc,snd_border_right_four
	ld b,a
	jp snd_border_right_bytes
snd_border_right_four:
	ld b,4
snd_border_right_bytes:
	ld c,b
snd_border_right_loop:
	ld a,(hl)
	ld (de),a
	inc hl
	ld a,e
	add a,040h
	ld e,a
	ld a,d
	adc a,0
	ld d,a
	djnz snd_border_right_loop
	ld (snd_border_dest),de
	ld a,(snd_border_remaining)
	sub c
	ld (snd_border_remaining),a
	jp z,snd_border_right_done
	jp snd_border_pad_right
snd_border_right_done:
	ld a,3
	ld (snd_border_stage),a
	jp snd_border_pad_right_done

snd_border_bottom:
	ld hl,(snd_border_source)
	ld de,(snd_border_dest)
	ld a,(snd_border_remaining)
	cp 16
	jp c,snd_border_bottom_last
	ld bc,16
	lddr
	ld (snd_border_dest),de
	ld a,(snd_border_remaining)
	sub 16
	ld (snd_border_remaining),a
	jp snd_border_pad_bottom
snd_border_bottom_last:
	ld bc,14
	lddr
	ld a,4
	ld (snd_border_stage),a
	jp snd_border_pad_bottom_done
snd_border_return:
	pop hl
	pop de
	pop bc
	ret
	include "instructions-border-pads.inc"
