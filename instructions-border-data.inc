; Generated native border source pointers and constant-cost padding.
snd_border_destinations:
	defw 03f80h,03c00h,03c7fh,03fbeh
snd_border_sizes:
	defb 14,64,14,62
snd_border_first_corner:
	defb 08ch,080h,080h,0b0h
snd_border_last_corner:
	defb 0b0h,080h,080h,08ch
snd_border_sources:
	defw snd_border_left_pattern+0,snd_border_top_pattern+0
	defw snd_border_right_pattern+0,snd_border_bottom_pattern+17
	defw snd_border_left_pattern+1,snd_border_top_pattern+3
	defw snd_border_right_pattern+1,snd_border_bottom_pattern+18
	defw snd_border_left_pattern+2,snd_border_top_pattern+2
	defw snd_border_right_pattern+2,snd_border_bottom_pattern+19
	defw snd_border_left_pattern+3,snd_border_top_pattern+1
	defw snd_border_right_pattern+3,snd_border_bottom_pattern+16
