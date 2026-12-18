; Constant-time pixel mapper alternatives. Self-modified CALLs at l6257h
; have a 60-T body in every stage, so the static caller fee stays exact.
mvs_direct_pixel:
	or 03ch
	ld d,a
	call mvs_pixel_pad
	jr mvs_direct_finish
mvs_direct_finish:
	ret
mvs_pixel_pad:
	ret
