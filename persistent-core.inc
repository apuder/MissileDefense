; IY is reserved for the persistent voice while a game stage is running.
; All selected gameplay code is checked not to use IY. A span stub supplies
; DE = -(upcoming work + normal fast service). Extra service work is charged
; on the actual path, so every CPU cycle advances the phase budget.
	include "persistent-costs.inc"
snd_tick:
snd_tick_mode:
	jp snd_tick_regular
snd_tick_clock:
snd_tick_regular:
	add iy,de
	ld a,iyh
	or a
snd_tick_due:
	jp m,snd_tick_edge
snd_tick_return:
	pop de
	pop af
	ret
snd_tick_clock_idle:
	add iy,de
	ld a,iyh
	or a
	jp snd_tick_return
snd_tick_edge:
	push bc
	push hl
	ld b,iyh
	ld c,iyl
snd_tick_level:
	ld a,001h
	xor 003h
	ld (snd_tick_level+1),a
snd_tick_out:
	out (0ffh),a
snd_tick_pointer:
	ld hl,snd_async_shot_intervals
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld (snd_tick_pointer+1),hl
	ld a,d
	or e
snd_tick_terminator:
	jp z,snd_tick_finished
snd_edge_clock_mode:
	jp snd_edge_no_clock
snd_edge_add_clock:
	ld hl,(snd_clock16)
	add hl,de
	ld (snd_clock16),hl
snd_edge_no_clock:
	ex de,hl
	add hl,bc
	push hl
	pop iy
snd_edge_charge_mode:
	jp snd_edge_charge_normal
snd_edge_charge_normal:
	ld de,-SND_EDGE_EXTRA
	add iy,de
	jp snd_edge_return
snd_edge_charge_clock:
	ld de,-SND_FORCE_EDGE_EXTRA
	add iy,de
	jp snd_edge_return
snd_edge_return:
	pop hl
	pop bc
	jp snd_tick_return
snd_tick_finished:
	xor a
	ld (snd_voice_active),a
	ld a,(snd_force_clock)
	or a
snd_tick_force:
	jp nz,snd_tick_finish_clocked
	ld a,0c9h
	call snd_set_hooks
	pop hl
	pop bc
	jp snd_tick_return
snd_tick_finish_clocked:
	ld hl,snd_tick_clock_idle
	ld (snd_tick_mode+1),hl
	ld de,-SND_FORCE_FINISH_EXTRA
	add iy,de
	pop hl
	pop bc
	jp snd_tick_return

snd_shoot:
snd_start_shot:
	push af
	ld a,(snd_voice_active)
	or a
	jr nz,snd_shot_ignored
	push hl
	push de
	push bc
	ld hl,snd_async_shot_intervals
	jp snd_start_voice
snd_shot_ignored:
	pop af
	ret
snd_hit:
snd_start_hit:
	push af
	push hl
	push de
	push bc
	ld hl,snd_async_hit_intervals
snd_start_voice:
	push hl
	ld a,0f5h
	call snd_set_hooks
	ld a,001h
	ld (snd_voice_active),a
	ld (snd_tick_level+1),a
	ld hl,snd_tick_regular
	ld (snd_tick_mode+1),hl
	ld hl,snd_edge_charge_normal
	ld (snd_edge_charge_mode+1),hl
	ld hl,snd_edge_no_clock
	ld (snd_edge_clock_mode+1),hl
	pop hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld (snd_tick_pointer+1),hl
	ex de,hl
	ld de,SND_PHASE_BIAS-50
	add hl,de
	push hl
	pop iy
	ld a,001h
snd_voice_out:
	out (0ffh),a
	pop bc
	pop de
	pop hl
	pop af
	ret
snd_async_stop:
	push af
	push hl
	push de
	push bc
	ld a,(snd_voice_active)
	or a
	jr z,snd_async_stopped
	xor a
	ld (snd_voice_active),a
	ld (snd_force_clock),a
	ld a,0c9h
	call snd_set_hooks
snd_async_stopped:
	pop bc
	pop de
	pop hl
	pop af
	ret
snd_set_hooks:
	ld hl,snd_span_table
	ld de,00008h
	ld b,snd_span_count
snd_set_hook_loop:
	ld (hl),a
	add hl,de
	djnz snd_set_hook_loop
	jp snd_patch_branch_hooks
snd_delay_begin:
	push af
	push hl
	ld a,001h
	ld (snd_force_clock),a
	ld hl,snd_tick_clock
	ld (snd_tick_mode+1),hl
	ld hl,snd_edge_charge_clock
	ld (snd_edge_charge_mode+1),hl
	ld hl,snd_edge_add_clock
	ld (snd_edge_clock_mode+1),hl
	push iy
	pop hl
	ld (snd_clock16),hl
	ld a,(snd_voice_active)
	or a
	jp nz,snd_delay_begin_active
	push de
	push bc
	ld a,0f5h
	call snd_set_hooks
	ld hl,snd_tick_clock_idle
	ld (snd_tick_mode+1),hl
snd_delay_clock_origin:
	nop
	pop bc
	pop de
snd_delay_begin_active:
	pop hl
	pop af
	ret
snd_delay_end:
	push af
	push hl
	xor a
	ld (snd_force_clock),a
	ld hl,snd_tick_regular
	ld (snd_tick_mode+1),hl
	ld hl,snd_edge_charge_normal
	ld (snd_edge_charge_mode+1),hl
	ld hl,snd_edge_no_clock
	ld (snd_edge_clock_mode+1),hl
	ld a,(snd_voice_active)
	or a
	jp nz,snd_delay_end_active
	push de
	push bc
	ld a,0c9h
	call snd_set_hooks
	pop bc
	pop de
snd_delay_end_active:
	pop hl
	pop af
	ret
; With a clock running, offset - IY is elapsed time modulo 65536.
; Only an output edge changes the offset; fast services only debit IY.
snd_read_clock:
	ld hl,(snd_clock16)
	push iy
	pop de
	or a
	sbc hl,de
	ret
snd_voice_active: defb 0
snd_force_clock: defb 0
snd_clock16: defw 0
snd_delay_deadline: defw 0
snd_saved_iy: defw 0
