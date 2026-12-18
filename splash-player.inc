; Tonal splash pickup. Drawing uses a fixed slot in each wave's high half.
; High-half count D subtracts the slot cost, preserving both jingle pitches
; and duty cycles exactly. Only the splash owns these temporary music hooks.
snd_splash_timer: equ 0d7f1h
snd_splash_dest: equ 0d7f3h
snd_splash_source: equ 0d7f5h
snd_splash_mode: equ 0d7f7h
snd_splash_left: equ 0d7f8h
snd_splash_columns: equ 0d7f9h
snd_splash_rows: equ 0d7fah
snd_splash_mask: equ 0d7fbh

snd_splash_play:
	push af
	push bc
	push de
	push hl
	call snd_stop
	ld hl,snd_splash_wave
	ld (snd_music_key_hook+1),hl
	ld hl,snd_splash_gap
	ld (snd_music_gap_hook+1),hl
	ld a,05ah ; LD E,D during the pickup; normal player uses LD E,C
	ld (snd_music_high_count),a
	ld hl,00000h
	ld (snd_splash_timer),hl
	ld hl,03cfah ; Pixel (117,9), moving right to left
	ld (snd_splash_dest),hl
	xor a
	ld (snd_splash_mode),a
	ld a,105
	ld (snd_splash_left),a
	ld a,2
	ld (snd_splash_mask),a
	ld d,SND_SPLASH_HIGH_E
	ld hl,snd_splash_notes
	jp snd_intro_note

snd_splash_restore:
	push af
	push hl
	ld hl,snd_intro_key
	ld (snd_music_key_hook+1),hl
	ld hl,snd_stop
	ld (snd_music_gap_hook+1),hl
	ld a,059h
	ld (snd_music_high_count),a
	pop hl
	pop af
	ret
snd_splash_key:
	ld a,(03840h)
	cp 001h
	jp z,snd_splash_skip_instructions
	cp 002h
	jp z,snd_splash_skip_game
	ret
snd_splash_skip_instructions:
	call snd_splash_restore
	jp snd_intro_skip_instructions
snd_splash_skip_game:
	call snd_splash_restore
	jp snd_intro_skip_game

snd_splash_wave:
	push af
	push bc
	push de
	push hl
	call snd_splash_key
	ld de,SND_SPLASH_TICKS_E
	ld a,c
	cp SND_SPLASH_COUNT_E
	jp z,snd_splash_e_ticks
	ld de,SND_SPLASH_TICKS_B
	jp snd_splash_ticks_ready
snd_splash_e_ticks:
	nop
	nop
	nop
	nop
	nop
snd_splash_ticks_ready:
	ld hl,(snd_splash_timer)
	or a
	sbc hl,de
	ld (snd_splash_timer),hl
	jp p,snd_splash_pad_idle
	ld a,(snd_splash_mode)
	or a
	jp z,snd_splash_line
	dec a
	jp z,snd_splash_close
	dec a
	jp z,snd_splash_pause
	dec a
	jp z,snd_splash_open
	jp snd_splash_pad_hold

snd_splash_line:
	ld hl,(snd_splash_dest)
	ld a,(snd_splash_mask)
	ld e,a
	or (hl)
	ld (hl),a
	ld a,(snd_splash_left)
	dec a
	ld (snd_splash_left),a
	jp z,snd_splash_line_done
	ld a,e
	xor 3
	ld (snd_splash_mask),a
	cp 2
	jp nz,snd_splash_line_odd
	dec hl
	ld (snd_splash_dest),hl
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_LINE_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_line_even
snd_splash_line_odd:
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_LINE_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_line_odd
snd_splash_line_done:
	ld a,1
	ld (snd_splash_mode),a
	ld hl,03cc6h
	ld (snd_splash_dest),hl
	ld a,8
	ld (snd_splash_rows),a
	ld a,53
	ld (snd_splash_columns),a
	ld a,083h
	ld (snd_splash_mask),a
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_LINE_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_line_done

snd_splash_close:
	ld de,(snd_splash_dest)
	ld a,(snd_splash_columns)
	cp 1
	jp z,snd_splash_close_last
	ld b,4
	ld a,(snd_splash_mask)
snd_splash_close_bytes:
	ld (de),a
	inc de
	djnz snd_splash_close_bytes
	ld (snd_splash_dest),de
	ld a,(snd_splash_columns)
	sub 4
	ld (snd_splash_columns),a
	jp snd_splash_pad_close_chunk
snd_splash_close_last:
	ld a,(snd_splash_mask)
	ld (de),a
	inc de
	cp 0bfh
	jp z,snd_splash_close_row
	rlca
	rlca
	or 083h
	ld (snd_splash_mask),a
	ld hl,0ffcbh ; Return to the same 53-byte row
	add hl,de
	ld (snd_splash_dest),hl
	ld a,53
	ld (snd_splash_columns),a
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_STRIP_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_close_strip
snd_splash_close_row:
	ld hl,11
	add hl,de
	ld (snd_splash_dest),hl
	ld a,53
	ld (snd_splash_columns),a
	ld a,083h
	ld (snd_splash_mask),a
	ld a,(snd_splash_rows)
	dec a
	ld (snd_splash_rows),a
	jp z,snd_splash_close_done
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_STRIP_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_close_row
snd_splash_close_done:
	ld a,2
	ld (snd_splash_mode),a
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_STRIP_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_close_done

snd_splash_pause:
	ld a,3
	ld (snd_splash_mode),a
	ld hl,int_SCRPIC+371
	ld (snd_splash_source),hl
	ld hl,03e86h
	ld (snd_splash_dest),hl
	ld a,8
	ld (snd_splash_rows),a
	ld a,53
	ld (snd_splash_columns),a
	ld a,00fh
	ld (snd_splash_mask),a
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_PAUSE_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_pause

snd_splash_open:
	ld hl,(snd_splash_source)
	ld de,(snd_splash_dest)
	ld a,(snd_splash_columns)
	cp 1
	jp z,snd_splash_open_last
	ld b,4
	ld a,(snd_splash_mask)
	ld c,a
snd_splash_open_bytes:
	ld a,(hl)
	or c
	ld (de),a
	inc hl
	inc de
	djnz snd_splash_open_bytes
	ld (snd_splash_source),hl
	ld (snd_splash_dest),de
	ld a,(snd_splash_columns)
	sub 4
	ld (snd_splash_columns),a
	jp snd_splash_pad_open_chunk
snd_splash_open_last:
	ld a,(snd_splash_mask)
	ld c,a
	or a
	jp nz,snd_splash_open_partial
	ld a,(snd_splash_rows)
	cp 1
	jp z,snd_splash_open_hold
snd_splash_open_partial:
	ld a,(hl)
	or c
	ld (de),a
	inc hl
	inc de
	ld a,53
	ld (snd_splash_columns),a
	ld a,c
	or a
	jp z,snd_splash_open_row
	srl a
	srl a
	ld (snd_splash_mask),a
	ld bc,0ffcbh
	add hl,bc
	ld (snd_splash_source),hl
	ex de,hl
	add hl,bc
	ld (snd_splash_dest),hl
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_STRIP_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_open_strip
snd_splash_open_row:
	ld bc,0ff96h ; Bitmap row above: -106 from the end of this row
	add hl,bc
	ld (snd_splash_source),hl
	ex de,hl
	ld bc,0ff8bh ; Screen row above: -117 from the end of this row
	add hl,bc
	ld (snd_splash_dest),hl
	ld a,00fh
	ld (snd_splash_mask),a
	ld a,(snd_splash_rows)
	dec a
	ld (snd_splash_rows),a
	ld hl,(snd_splash_timer)
	ld de,SND_SPLASH_STRIP_TICKS
	add hl,de
	ld (snd_splash_timer),hl
	jp snd_splash_pad_open_row
snd_splash_open_hold:
	ld a,4
	ld (snd_splash_mode),a
	jp snd_splash_pad_open_hold

snd_splash_wave_return:
	pop hl
	pop de
	pop bc
	pop af
	ret

; Constant-cost note gap. Finish the last curtain pixel at the final note's
; release, then hand the next downbeat to the original fanfare.
snd_splash_gap:
	push af
	ld a,d
	xor SND_SPLASH_HIGH_XOR
	ld d,a
	push bc
	push de
	push hl
	call snd_stop
	ld de,snd_splash_last_rest
	or a
	sbc hl,de
	jp z,snd_splash_gap_last
	jp snd_splash_pad_gap_plain
snd_splash_gap_last:
	ld hl,(snd_splash_source)
	ld de,(snd_splash_dest)
	ld a,(hl)
	ld (de),a
	ld a,5
	ld (snd_splash_mode),a
	jp snd_splash_pad_gap_last

	include "intro-pickup.inc"
