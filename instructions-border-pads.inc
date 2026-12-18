; Generated constant-cost border padding.
snd_border_pad_idle:
	ld b,51
snd_border_delay_idle:
	djnz snd_border_delay_idle
	inc de
	inc de
	jp snd_border_return
snd_border_pad_frame:
	ld b,40
snd_border_delay_frame:
	djnz snd_border_delay_frame
	ld a,0
	nop
	nop
	jp snd_border_return
snd_border_pad_init:
	ld b,18
snd_border_delay_init:
	djnz snd_border_delay_init
	ld a,0
	jp snd_border_return
snd_border_pad_corners:
	ld b,9
snd_border_delay_corners:
	djnz snd_border_delay_corners
	ld a,0
	ld a,0
	nop
	jp snd_border_return
snd_border_pad_left:
	ld b,9
snd_border_delay_left:
	djnz snd_border_delay_left
	inc de
	nop
	jp snd_border_return
snd_border_pad_left_done:
	ld b,16
snd_border_delay_left_done:
	djnz snd_border_delay_left_done
	ld a,0
	ld a,0
	nop
	jp snd_border_return
snd_border_pad_top:
	ld b,3
snd_border_delay_top:
	djnz snd_border_delay_top
	ld a,0
	ld a,0
	nop
	jp snd_border_return
snd_border_pad_top_done:
	ld b,2
snd_border_delay_top_done:
	djnz snd_border_delay_top_done
	ld a,0
	nop
	jp snd_border_return
snd_border_pad_right:
	ld b,7
snd_border_delay_right:
	djnz snd_border_delay_right
	nop
	nop
	jp snd_border_return
snd_border_pad_right_done:
	ld b,14
snd_border_delay_right_done:
	djnz snd_border_delay_right_done
	inc de
	inc de
	nop
	jp snd_border_return
snd_border_pad_bottom:
	ld b,1
snd_border_delay_bottom:
	djnz snd_border_delay_bottom
	jp snd_border_return
snd_border_pad_bottom_done:
	ld b,6
snd_border_delay_bottom_done:
	djnz snd_border_delay_bottom_done
	inc de
	nop
	jp snd_border_return
snd_border_pad_job_wait:
	ld b,47
snd_border_delay_job_wait:
	djnz snd_border_delay_job_wait
	ld a,0
	nop
	jp snd_border_return
