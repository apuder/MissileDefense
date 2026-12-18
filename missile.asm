; Reconstructed unified source for missile.cmd
; Method: CFG-guided disassembly from entry 0A870H + legacy symbol/comment cross-reference
; Generated from current missile.cmd and historical module sources
; Data layouts cross-referenced against MOVSPR, INTRO, GAME1-3 and EXTENT.
; Current text, saved scores and initialized work areas are preserved.
; GALAXY firing/hit and COSMIC destruction cassette effects are integrated.
; Build with make: gen-gameplay-timing.py injects and verifies service calls.
	if not defined SND_TIMING_GENERATED
	.error Use make to generate and verify the gameplay sound timing
	endif

	org 05100h
cmd_load_0_start:
snd_instructions_image_start:
; This page is above stage two's final background buffer and below sprites.
; Arm the one-shot on every reveal, then return to the ordinary frame loop.
snd_instructions_reveal:
	call mvs_COPBUF
	push hl
	ld hl,snd_instructions_jingle
	ld (int_S2+1),hl
	pop hl
	ret
snd_instructions_jingle:
	call snd_instructions_play
	jp snd_instructions_reset
snd_instructions_play:
	push af
	push bc
	push de
	push hl
	ld hl,snd_instructions_idle
	ld (int_S2+1),hl
	ld hl,snd_instructions_wave
	ld (snd_music_key_hook+1),hl
	ld hl,snd_instructions_gap
	ld (snd_music_gap_hook+1),hl
	ld hl,snd_instructions_rest
	ld (snd_intro_rest+1),hl
	ld a,0c3h
	ld (snd_intro_rest),a
	ld a,05ah
	ld (snd_music_high_count),a
	call snd_instructions_init
	call snd_stop
	ld d,SND_INSTRUCTIONS_FIRST_HIGH
	ld hl,snd_instructions_notes
	jp snd_intro_note
snd_instructions_reset:
	push af
	push hl
	ld hl,snd_intro_key
	ld (snd_music_key_hook+1),hl
	ld hl,snd_stop
	ld (snd_music_gap_hook+1),hl
	ld hl,0780bh
	ld (snd_intro_rest),hl
	ld a,0b1h
	ld (snd_intro_rest+2),a
	ld a,059h
	ld (snd_music_high_count),a
	ld hl,SND_INSTRUCTIONS_IDLE_TICKS
	ld (snd_border_delta),hl
	pop hl
	pop af
	ret
snd_instructions_quiet_work:
	push bc
	push de
	push hl
	call snd_instructions_key
	ld de,(snd_border_delta)
	ld hl,0
	ld a,0
	ld a,0
	ld a,0
	ld a,0 ; Match the 58-T musical delta calculation
	jp snd_border_tick
snd_border_wait:
	bit 7,h
	jp z,snd_border_pad_idle
	ld de,SND_INSTRUCTIONS_FRAME_TICKS
	add hl,de
	ld (snd_border_timer),hl
	ld a,(ext_ABL)
	inc a
	and 3
	ld (ext_ABL),a
	xor a
	ld (snd_border_stage),a
	ld (snd_border_remaining),a
	ld hl,0
	ld (snd_border_job_timer),hl
	jp snd_border_pad_frame
; Schedule small drawing jobs at about two milliseconds in both modes.
snd_border_job_clock:
	ld hl,(snd_border_job_timer)
	or a
	sbc hl,de
	ld (snd_border_job_timer),hl
	jp p,snd_border_pad_job_wait
	ld de,SND_INSTRUCTIONS_JOB_TICKS
	add hl,de
	ld (snd_border_job_timer),hl
	jp snd_border_job_ready
	include "instructions-border-data.inc"
snd_instructions_image_end:
	defs (256 - ($ & 255)) & 255,0

	org 05200h
ext_TRYS:	equ 0x0003
ext_BUFFE:	equ 0x4500
g2_BUFF1:	equ 0x4580
g2_BUFF2:	equ 0x4940
g2_BUFF3:	equ 0x4d00
g3_BUFF4:	equ 0xf000
g3_BUFF5:	equ g3_BUFF4+960
int_STACK:	equ 0xf000

lvl_data_start:
	defb	001H,038H,001H,000H,000H,007H,0AEH,084H,03EH,0AAH,093H,000H,007H,088H,09DH,03FH
	defb	0B7H,081H,000H,00AH,0B8H,090H,03EH,0AAH,08CH,03EH,082H,081H,000H,009H,0A0H,0B4H
	defb	03FH,09DH,084H,03EH,083H,000H,009H,0A0H,03FH,0ABH,0B1H,03EH,08AH,084H,000H,00AH
	defb	001H,090H,03EH,082H,0B7H,090H,03EH,08DH,000H,002H,03BH,001H,000H,000H,007H,0AEH
	defb	084H,03EH,09AH,093H,000H,008H,088H,09DH,03EH,0A0H,0A7H,081H,000H,00AH,0B8H,090H
	defb	03EH,0AAH,08CH,03EH,081H,081H,000H,00AH,0A0H,0B4H,03FH,09DH,084H,03DH,082H,082H
	defb	000H,009H,0A0H,03FH,0ABH,0B1H,03EH,086H,084H,000H,00BH,001H,090H,03EH,082H,0B7H
	defb	090H,03DH,088H,089H,000H,003H,04DH,001H,000H,000H,009H,0B6H,094H,03DH,09DH,0A7H
	defb	08DH,095H,000H,009H,0A8H,0B9H,03DH,0AAH,08EH,09BH,0AEH,000H,00EH,098H,090H,03DH
	defb	0B4H,09FH,0B5H,094H,03CH,081H,082H,001H,081H,000H,00EH,0A0H,0A4H,03DH,0A8H,0BAH
	defb	0AFH,0B8H,03CH,082H,001H,081H,082H,000H,00DH,0A0H,03EH,090H,0BDH,095H,090H,03CH
	defb	087H,089H,083H,085H,000H,00EH,001H,090H,03DH,0A0H,0AAH,0BEH,0A0H,03CH,08AH,083H
	defb	086H,08BH,000H,004H,04DH,001H,000H,000H,009H,0B6H,094H,03DH,09DH,0AFH,08DH,095H
	defb	000H,009H,0A8H,0B9H,03DH,0AAH,08EH,09FH,0AEH,000H,00EH,098H,090H,03DH,0B4H,0BFH
	defb	0B5H,094H,03CH,081H,082H,001H,081H,000H,00EH,0A0H,0A4H,03DH,0A8H,0BAH,0BFH,0B8H
	defb	03CH,082H,001H,081H,082H,000H,00DH,0A0H,03EH,090H,0BDH,095H,090H,03CH,087H,08BH
	defb	083H,085H,000H,00EH,001H,090H,03DH,0A0H,0AAH,0BEH,0A0H,03CH,08AH,083H,087H,08BH
	defb	000H,005H,03CH,001H,000H,000H,007H,08DH,08CH,08CH,09CH,091H,000H,007H,08AH,08CH
	defb	08CH,0ACH,0A6H,000H,00AH,0B4H,0B0H,0B0H,0B0H,084H,03EH,081H,081H,000H,00AH,0A8H
	defb	0B0H,0B0H,0B0H,098H,03EH,082H,082H,000H,00BH,090H,003H,090H,03BH,083H,083H,083H
	defb	087H,084H,000H,00BH,0A0H,003H,0A0H,03BH,082H,083H,083H,08BH,089H,000H,006H,036H
	defb	001H,000H,000H,007H,08DH,08CH,08CH,09CH,084H,000H,007H,08AH,08CH,08CH,0ACH,08CH
	defb	000H,009H,0B4H,0B0H,0B0H,0B0H,090H,03EH,081H,000H,009H,0A8H,0B0H,0B0H,0B0H,0B0H
	defb	03EH,082H,000H,009H,090H,03FH,083H,083H,083H,087H,081H,000H,009H,0A0H,03FH,082H
	defb	083H,083H,08BH,083H,000H,007H,058H,001H,000H,000H,00DH,0B0H,08CH,08CH,0A4H,090H
	defb	03BH,08FH,0B0H,0B0H,09AH,085H,000H,00DH,0A0H,098H,08CH,08CH,0B0H,03BH,08AH,0A5H
	defb	0B0H,0B0H,08FH,000H,00FH,001H,0B0H,0B0H,090H,03CH,0BFH,002H,0AAH,095H,03CH,083H
	defb	083H,081H,000H,00FH,001H,0A0H,0B0H,0B0H,03CH,0AAH,095H,002H,0BFH,03CH,082H,083H
	defb	083H,000H,00EH,040H,0BCH,083H,083H,0A9H,094H,03BH,083H,08CH,08CH,086H,081H,000H
	defb	00EH,040H,0A8H,096H,083H,083H,0BCH,03BH,082H,089H,08CH,08CH,083H,000H,008H,05AH
	defb	001H,000H,000H,00DH,0B0H,09CH,08CH,0B4H,090H,03BH,08FH,0B5H,0B0H,09FH,085H,000H
	defb	00DH,0A0H,0B8H,08CH,0ACH,0B0H,03BH,08AH,0AFH,0B0H,0BAH,08FH,000H,010H,001H,0B0H
	defb	0B0H,090H,03CH,0BFH,095H,001H,0BFH,095H,03CH,083H,083H,081H,000H,010H,001H,0A0H
	defb	0B0H,0B0H,03CH,0AAH,0BFH,001H,0AAH,0BFH,03CH,082H,083H,083H,000H,00EH,040H,0BCH
	defb	097H,083H,0BDH,094H,03BH,083H,08DH,08CH,087H,081H,000H,00EH,040H,0A8H,0BEH,083H
	defb	0ABH,0BCH,03BH,082H,08BH,08CH,08EH,083H,000H,009H,05AH,001H,000H,000H,00DH,0B0H
	defb	0BCH,0ACH,0B4H,090H,03BH,08FH,0BFH,0BAH,09FH,085H,000H,00DH,0A0H,0B8H,09CH,0BCH
	defb	0B0H,03BH,08AH,0AFH,0B5H,0BFH,08FH,000H,010H,001H,0B0H,0B0H,090H,03CH,0BFH,0BFH
	defb	0AAH,0BFH,095H,03CH,083H,083H,081H,000H,010H,001H,0A0H,0B0H,0B0H,03CH,0AAH,0BFH
	defb	095H,0BFH,0BFH,03CH,082H,083H,083H,000H,00EH,040H,0BCH,0BFH,0ABH,0BDH,094H,03BH
	defb	083H,08FH,08EH,087H,081H,000H,00EH,040H,0A8H,0BEH,097H,0BFH,0BCH,03BH,082H,08BH
	defb	08DH,08FH,083H,000H,00AH,05AH,001H,000H,000H,00DH,0B0H,0BCH,0BCH,0B4H,090H,03BH
	defb	08FH,0BFH,0BFH,09FH,085H,000H,00DH,0A0H,0B8H,0BCH,0BCH,0B0H,03BH,08AH,0AFH,0BFH
	defb	0BFH,08FH,000H,010H,001H,0B0H,0B0H,090H,03CH,0BFH,0BFH,0BFH,0BFH,095H,03CH,083H
	defb	083H,081H,000H,010H,001H,0A0H,0B0H,0B0H,03CH,0AAH,0BFH,0BFH,0BFH,0BFH,03CH,082H
	defb	083H,083H,000H,00EH,040H,0BCH,0BFH,0BFH,0BDH,094H,03BH,083H,08FH,08FH,087H,081H
	defb	000H,00EH,040H,0A8H,0BEH,0BFH,0BFH,0BCH,03BH,082H,08BH,08FH,08FH,083H,000H,00BH
	defb	073H,001H,000H,000H,012H,098H,086H,083H,083H,089H,090H,03AH,089H,090H,002H,098H
	defb	086H,03BH,082H,083H,083H,000H,013H,0A0H,08CH,083H,083H,083H,0A4H,03AH,082H,0A4H
	defb	002H,0A0H,08CH,081H,03BH,083H,083H,081H,000H,011H,0A0H,098H,08CH,08CH,0A4H,03BH
	defb	0A5H,003H,0A0H,099H,03BH,089H,08CH,08CH,081H,000H,013H,001H,0B0H,08CH,08CH,08CH
	defb	090H,03AH,08AH,090H,003H,0B2H,084H,03AH,082H,08CH,08CH,086H,000H,014H,001H,0A0H
	defb	0B0H,0B0H,090H,03BH,096H,081H,002H,082H,0A4H,03AH,082H,0A4H,0B0H,0B0H,086H,081H
	defb	000H,012H,002H,0B0H,0B0H,0B0H,03BH,0A8H,083H,003H,089H,090H,03AH,089H,0B0H,0B0H
	defb	098H,083H,000H,00CH,055H,001H,000H,000H,00BH,0A0H,08CH,083H,083H,099H,03CH,089H
	defb	08CH,086H,000H,00DH,001H,098H,086H,083H,0A3H,084H,03BH,082H,08CH,08CH,081H,000H
	defb	00DH,001H,0B0H,08CH,08CH,0A4H,03BH,082H,0A4H,0B0H,098H,081H,000H,00DH,001H,0A0H
	defb	098H,08CH,08CH,090H,03BH,089H,0B0H,0B0H,086H,000H,010H,002H,0B0H,0B0H,090H,03BH
	defb	088H,093H,001H,0A0H,086H,03CH,082H,083H,081H,000H,00FH,002H,0A0H,0B0H,0B0H,03CH
	defb	0A6H,081H,001H,098H,081H,03CH,083H,083H,000H,00DH,045H,001H,000H,000H,009H,098H
	defb	083H,099H,03CH,082H,08CH,086H,000H,00AH,0A0H,086H,0A3H,084H,03CH,089H,08CH,081H
	defb	000H,00AH,0A0H,08CH,0A4H,03CH,088H,0B1H,098H,081H,000H,00AH,001H,098H,08CH,090H
	defb	03CH,0A6H,0B0H,086H,000H,00DH,001H,0B0H,090H,03CH,0A0H,086H,0A0H,086H,03DH,083H
	defb	081H,000H,00DH,001H,0A0H,0B0H,03DH,098H,081H,098H,081H,03CH,082H,083H,000H,00EH
	defb	03AH,001H,000H,000H,009H,0AFH,0B3H,085H,03DH,081H,001H,081H,000H,009H,08AH,0B7H
	defb	09BH,03DH,082H,001H,082H,000H,009H,0BCH,08CH,094H,03DH,086H,083H,084H,000H,009H
	defb	0A8H,09CH,0ACH,03DH,088H,083H,089H,000H,009H,0B0H,0B0H,090H,03DH,09BH,08CH,091H
	defb	000H,009H,0A0H,0B0H,0B0H,03DH,0A2H,08DH,0A6H,000H,00FH,036H,001H,000H,000H,008H
	defb	0A7H,0B7H,085H,03DH,082H,082H,000H,008H,08AH,0BBH,09BH,03EH,081H,081H,000H,008H
	defb	09CH,09CH,094H,03DH,08AH,08BH,000H,008H,0A8H,0ACH,0ACH,03EH,087H,085H,000H,009H
	defb	0B0H,0B0H,090H,03DH,0A9H,0ADH,081H,000H,009H,0A0H,0B0H,0B0H,03DH,082H,09EH,096H
	defb	000H,010H,034H,001H,000H,000H,007H,0A7H,0BBH,085H,03EH,081H,000H,007H,08AH,0B3H
	defb	09FH,03EH,082H,000H,008H,09CH,0ACH,094H,03DH,082H,087H,000H,008H,0A8H,08CH,0BCH
	defb	03EH,08BH,081H,000H,009H,0B0H,0B0H,090H,03DH,089H,09EH,081H,000H,009H,0A0H,0B0H
	defb	0B0H,03DH,082H,0ACH,087H,000H,011H,030H,001H,000H,000H,007H,090H,0A4H,03EH,082H
	defb	084H,000H,007H,0A0H,088H,090H,03EH,089H,000H,007H,001H,090H,03EH,089H,092H,000H
	defb	008H,001H,0A0H,03EH,082H,0A4H,081H,000H,007H,040H,0A4H,089H,03FH,081H,000H,008H
	defb	040H,088H,092H,084H,03EH,082H,000H,012H,03DH,001H,000H,000H,009H,0A4H,0A2H,088H
	defb	03DH,088H,001H,081H,000H,009H,088H,090H,091H,084H,03DH,084H,082H,000H,009H,090H
	defb	088H,0A0H,03DH,0A2H,082H,084H,000H,009H,0A0H,001H,084H,090H,03DH,091H,089H,000H
	defb	00AH,001H,0A0H,03EH,089H,088H,092H,03DH,082H,000H,00BH,002H,090H,03DH,082H,084H
	defb	0A4H,081H,03DH,081H,000H,013H,065H,001H,000H,000H,011H,090H,090H,088H,001H,090H
	defb	03BH,088H,090H,089H,088H,090H,03CH,084H,088H,081H,000H,010H,0A0H,0A0H,001H,084H
	defb	0A0H,03CH,0A4H,082H,084H,0A4H,03CH,088H,001H,086H,000H,00FH
l573ch:
	defb	002H,0A0H,03DH,0A1H,081H,0A4H,0A0H,081H,03CH,091H,0A0H,084H,081H,000H,00FH,003H
	defb	090H,03CH,082H,092H,088H,090H,092H,03CH,0A2H,001H,098H,082H,000H,011H,040H,084H
	defb	084H,092H,001H,084H,03BH,082H,084H,082H,092H,084H,03CH,081H,082H,000H,011H,040H
	defb	088H,088H,0A0H,081H,088H,03CH,089H,001H,0A1H,089H,03CH,082H,001H,081H,000H,014H
	defb	079H,001H,000H,000H,014H,084H,0A0H,088H,001H,0A4H,03BH,086H,0A0H,0A2H,088H,090H
	defb	084H,03AH,082H,088H,001H,081H,084H,000H,014H,088H,001H,090H,084H,088H,090H,03AH
	defb	088H,081H,090H,091H,0A4H,088H,03BH,081H,084H,082H,088H,000H,014H,090H,001H,0A0H
	defb	001H,090H,03BH,098H,082H,088H,0A0H,082H,090H,03AH,088H,0A2H,082H,084H,091H,000H
	defb	012H,0A0H,002H,090H,0A0H,03BH,0A0H,084H,081H,084H,090H,0A1H,03BH,084H,091H,089H
	defb	0A2H,000H,013H,040H,0A1H,088H,0A2H,001H,089H,03BH,0A1H,088H,088H,092H,084H,081H
	defb	03BH,082H,002H,081H,000H,014H,040H,082H,090H,084H,091H,082H,084H,03AH,082H,090H
	defb	084H,0A4H,089H,082H,03CH,081H,001H,082H,000H,015H,036H,001H,000H,000H,007H,0B0H
	defb	0B5H,090H,03EH,085H,000H,007H,0A0H,0BAH,0B0H,03EH,08AH,000H,008H,001H,094H,03EH
	defb	083H,097H,081H,000H,008H,001H,0A8H,03EH,082H,0ABH,083H,000H,00AH,001H,090H,03EH
	defb	08CH,09DH,084H,03EH,081H,000H,00AH,001H,0A0H,03EH,088H,0AEH,08CH,03EH,082H,000H
	defb	016H,040H,001H,000H,000H,009H,089H,098H,081H,03DH,086H,082H,084H,000H,009H,082H
	defb	0A4H,086H,03DH,088H,081H,089H,000H,009H,0A4H,0A0H,084H,03DH,098H,089H,090H,000H
	defb	009H,088H,090H,098H,03DH,0A0H,086H,0A4H,000H,00CH,090H,001H,090H,03DH,0A2H,0A6H
	defb	03EH,081H,001H,081H,000H,00CH,0A0H,001H,0A0H,03EH,099H,091H,03DH,082H,001H,082H
	defb	000H,017H,050H,001H,000H,000H,00BH,097H,093H,093H,095H,03CH,08DH,08CH,08CH,085H
	defb	000H,00BH,0AAH,0A3H,0A3H,0ABH,03CH,08AH,08CH,08CH,08EH,000H,00BH,09CH,08CH,08CH
	defb	094H,03CH,0B5H,0B1H,0B1H,095H,000H,00BH,0A8H,08CH,08CH,0ACH,03CH,0AAH,0B2H,0B2H
	defb	0BAH,000H,010H,0B0H,0B0H,0B0H,090H,03CH,095H,084H,084H,095H,03CH,083H,083H,083H
	defb	081H,000H,010H,0A0H,0B0H,0B0H,0B0H,03CH,0AAH,088H,088H,0AAH,03CH,082H,083H,083H
	defb	083H,000H,018H,050H,001H,000H,000H,00BH,0BFH,0AFH,0AFH,095H,03CH,08FH,08FH,08FH
	defb	085H,000H,00BH,0AAH,09FH,09FH,0BFH,03CH,08AH,08FH,08FH,08FH,000H,00BH,0BCH,0BCH
	defb	0BCH,094H,03CH,0BFH,0BEH,0BEH,095H,000H,00BH,0A8H,0BCH,0BCH,0BCH,03CH,0AAH,0BDH
	defb	0BDH,0BFH,000H,010H,0B0H,0B0H,0B0H,090H,03CH,0BFH,0BBH,0BBH,095H,03CH,083H,083H
	defb	083H,081H,000H,010H,0A0H,0B0H,0B0H,0B0H,03CH,0AAH,0B7H,0B7H,0BFH,03CH,082H,083H
	defb	083H,083H,000H,019H,040H,001H,000H,000H,009H,098H,0B3H,0A4H,03DH,082H,08CH,081H
	defb	000H,009H,0A0H,0A6H,099H,090H,03DH,089H,086H,000H,009H,0A0H,08CH,090H,03DH,089H
	defb	0B3H,086H,000H,00AH,001H,098H,0A4H,03DH,082H,0A6H,099H,081H,000H,00AH,001H,0B0H
	defb	03EH,0A6H,08CH,099H,03EH,083H,000H,00DH,001H,0A0H,090H,03DH,088H,099H,0A6H,084H
	defb	03DH,082H,081H,000H,01AH,046H,001H,000H,000H,009H,09EH,083H,0ADH,03DH,08BH,08CH
	defb	087H,000H,00BH,0A8H,087H,08BH,094H,03CH,082H,08DH,08EH,081H,000H,009H,0B8H,08CH
	defb	0B4H,03DH,0ADH,0B0H,09EH,000H,00BH,0A0H,09CH,0ACH,090H,03CH,08AH,0B4H,0B8H,085H
	defb	000H,00DH,0A0H,0B0H,090H,03DH,0B7H,001H,0BBH,03DH,082H,083H,081H,000H,00DH,001H
	defb	0B0H,0B0H,03DH,0AAH,091H,0A2H,095H,03DH,083H,083H,000H,000H
g1_TEXT1:
; Instruction text: screen offset, message, zero terminator.
	defw	217	; Screen offset
	defm	'** PLAYER 1 **'
	defb	0	; String terminator
	defw	276	; Screen offset
	defm	'You are now entering the'
	defb	0	; String terminator
	defw	582	; Screen offset
	defm	'Destroy strange looking objects and avoid obstacles.'
	defb	0	; String terminator
	defw	664	; Screen offset
	defm	'GOOD LUCK ! ! !'
	defb	0	; String terminator
	defw	384	; Screen offset
	defb	080h,080h,080h,080h,0b7h,0b3h,093h,081h,082h,0abh,083h,080h,0b7h,0b3h,0b3h,084h	; Graphics
	defb	0a6h,0b3h,0b3h,081h,083h,0abh,083h,081h
	defb	0	; String terminator
	defw	448	; Screen offset
	defb	080h,080h,080h,080h,085h,080h,080h,080h,088h,08eh,08ch,080h,085h,080h,089h,080h	; Graphics
	defb	08ch,08ch,08ch,081h,080h,08ah,080h,080h
	defb	0	; String terminator
	defw	0	; End of text
	defs	1,0	; Padding
g1_TEXT2:
; Instruction text: screen offset, message, zero terminator.
	defw	217	; Screen offset
	defm	'** PLAYER 1 **'
	defb	0	; String terminator
	defw	275	; Screen offset
	defm	'Find your way through the'
	defb	0	; String terminator
	defw	589	; Screen offset
	defm	"Destroy, but don't run into asteroids."
	defb	0	; String terminator
	defw	655	; Screen offset
	defm	"GOOD LUCK ! ! !   (You'll need it)"
	defb	0	; String terminator
	defw	384	; Screen offset
	defb	0a6h,0b3h,0b3h,081h,0b7h,0b3h,093h,081h,096h,083h,083h,084h,096h,083h,083h,094h	; Graphics
	defb	097h,0a4h,080h,095h,097h,083h,083h,094h
	defb	0	; String terminator
	defw	448	; Screen offset
	defb	08ch,08ch,08ch,081h,08dh,08ch,08ch,084h,089h,08ch,08ch,081h,089h,08ch,08ch,081h	; Graphics
	defb	085h,080h,089h,085h,08dh,08ch,08ch,081h
	defb	0	; String terminator
	defw	0	; End of text
	defs	1,0	; Padding
g1_TEXT3:
; Instruction text: screen offset, message, zero terminator.
	defw	217	; Screen offset
	defm	'** PLAYER 1 **'
	defb	0	; String terminator
	defw	275	; Screen offset
	defm	'Now at last you enter the'
	defb	0	; String terminator
	defw	593	; Screen offset
	defm	'Find and fulfill your mission.'
	defb	0	; String terminator
	defw	664	; Screen offset
	defm	'GOOD LUCK ! ! !'
	defb	0	; String terminator
	defw	384	; Screen offset
	defb	080h,080h,080h,080h,083h,0abh,083h,081h,0b5h,0b0h,0b0h,095h,082h,0abh,083h,080h	; Graphics
	defb	0b7h,0b3h,0b3h,084h,097h,083h,083h,094h
	defb	0	; String terminator
	defw	448	; Screen offset
	defb	080h,080h,080h,080h,080h,08ah,080h,080h,085h,080h,080h,085h,088h,08eh,08ch,080h	; Graphics
	defb	085h,080h,089h,080h,08dh,08ch,08ch,081h
	defb	0	; String terminator
	defw	0	; End of text
	defs	1,0	; Padding
g1_TEXT0:
; Graphics for the dimension title: screen offset, graphics, zero terminator.
	defw	412	; Screen offset
	defb	097h,083h,083h,094h,082h,0abh,083h,080h,097h,0a4h,086h,095h,0b7h,0b3h,093h,081h	; Graphics
	defb	097h,0a4h,080h,095h,0a6h,0b3h,0b3h,081h,082h,0abh,083h,080h,096h,083h,083h,094h
	defb	097h,0a4h,080h,095h
	defb	0	; String terminator
	defw	476	; Screen offset
	defb	08dh,08ch,08ch,081h,088h,08eh,08ch,080h,085h,080h,080h,085h,08dh,08ch,08ch,084h	; Graphics
	defb	085h,080h,089h,085h,08ch,08ch,08ch,081h,088h,08eh,08ch,080h,089h,08ch,08ch,081h
	defb	085h,080h,089h,085h
	defb	0	; String terminator
	defw	0	; End of text
int_SCRPIC:
	defb	080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,0B4H,080H,0A0H,094H,088H
	defb	08CH,09CH,08CH,080H,098H,08CH,08CH,090H,0A0H,08CH,08CH,0A4H,080H,08CH,0ACH,08CH
	defb	084H,0A8H,080H,080H,080H,080H,09CH,08CH,08CH,084H,080H,080H,080H,080H,080H,080H
	defb	080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H
	defb	095H,089H,081H,095H,080H,080H,095H,080H,080H,0A5H,0B0H,0B0H,080H,08AH,0B0H,0B0H
	defb	090H,080H,080H,0AAH,080H,080H,0AAH,080H,080H,080H,080H,09DH,08CH,08CH,080H,080H
	defb	080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H
	defb	080H,080H,080H,080H,080H,095H,080H,080H,095H,080H,080H,095H,080H,080H,080H,080H
	defb	080H,095H,080H,080H,080H,0AAH,080H,080H,0AAH,080H,080H,0AAH,080H,080H,080H,080H
	defb	095H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H
	defb	080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,085H,080H,080H,085H,088H,08CH
	defb	08DH,08CH,080H,089H,08CH,08CH,081H,082H,08CH,08CH,086H,080H,08CH,08EH,08CH,084H
	defb	08AH,08CH,08CH,08CH,080H,08DH,08CH,08CH,084H,080H,080H,080H,080H,080H,080H,080H
	defb	080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,09CH
	defb	08CH,0A4H,090H,0A8H,08CH,08CH,08CH,080H,09CH,08CH,08CH,084H,0A8H,08CH,08CH,08CH
	defb	080H,0B4H,080H,080H,094H,0A0H,08CH,08CH,0A4H,080H,09CH,08CH,08CH,084H,080H,080H
	defb	080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H
	defb	080H,080H,080H,080H,095H,080H,080H,095H,0AAH,08CH,08CH,084H,080H,09DH,08CH,08CH
	defb	080H,0AAH,08CH,08CH,084H,080H,095H,089H,090H,095H,08AH,0B0H,0B0H,090H,080H,09DH
	defb	08CH,08CH,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H
	defb	080H,080H,080H,080H,080H,080H,080H,080H,080H,095H,080H,080H,095H,0AAH,080H,080H
	defb	080H,080H,095H,080H,080H,080H,0AAH,080H,080H,080H,080H,095H,080H,082H,095H,080H
	defb	080H,080H,0AAH,080H,095H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H
	defb	080H,080H,080H
	defb	080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,080H,08DH,08CH,086H,081H,08AH
	defb	08CH,08CH,08CH,080H,085H,080H,080H,080H,08AH,08CH,08CH,08CH,080H,085H,080H,080H
	defb	085H,082H,08CH,08CH,086H,080H,08DH,08CH,08CH,084H,080H,080H,080H,080H,080H,080H
	defb	080H,080H,080H,080H,080H
;***************************************************
;* This assembler source code contains most sprite *
;* moving routines for GAME1/CMD, GAME2/CMD,	   *
;* GAME3/CMD and the texts for both introduction   *
;* screens.					   *
;*=================================================*
;* Program name       => MOVSPR/ASM		   *
;* Number of lines    => 1653			   *
;* Routine loads from => 5D8B			   *
;* to		      => 6BDC			   *
;*=================================================*
;* Routine written by Arno Puder		   *
;*		      Hohnerstr.16		   *
;*		      5206 Neunkirchen-S.1	   *
;* August 1983					   *
;***************************************************
mvs_INTRO:
	defm	'OBSTACLE RUN    Written by Arno Puder. '
	defm	'(C)(P) by Arno Puder 1983,84. '
	defm	'IT IS PROHIBITEDD TO COPY THIS '
	defm	'PROGRAM ! ! !'
;== SPRITE CONTROL BLOCK ==
mvs_SCB:	; POINTER TO ALTERATION SP.T.
; 30 sprite control blocks, 9 bytes each (MOVSPR/ASM).
	defb	0	; Alteration table
	defb	0	; Kind of sub-sprite
	defw	0	; Current screen location
	defb	0	; Movement table
	defb	0	; Movement table index
	defb	0	; Alteration table index
	defb	0,0	; X, Y coordinates
	defs	29*9,0	; Remaining control blocks
;== ALTERATION SPRITE TABLE ==
mvs_AST:	; SPRITE 1
; 10 alteration tables, 6 bytes each (MOVSPR/ASM).
	defb	0,0,0,0,0	; Sub-sprites
	defb	0	; Terminator
	defs	9*6,0	; Remaining alteration tables
;== SPRITE MOVING TABLE ==
mvs_SMT:
; 10 movement tables, 16 bytes each (MOVSPR/ASM).
	defb	0,0,0,0,0,0,0,0
	defw	0,0,0,0
	defs	9*16,0	; Remaining movement tables
;== FIND A SPRITE SEARCHING FROM 5200H ==
; Routine relocated to immutable high RAM.
;== ERASE A SUB-SPRITE ON SCREEN ==
mvs_ERSSP:
	push hl	
	push de	
	push bc	
	push af	
	ld bc,0803eh
	ld (mvs_ERSSP1),bc
	ld b,000h
	jr mvs_SETSS0
;== SET A SUB-SPRITE ON SCREEN ==
mvs_SETSSP:
	push hl	
	push de	
	push bc	
	push af	
	ld bc,000f6h
	ld (mvs_ERSSP1),bc
	xor a	
	ld (mvs_SETBUF),a
mvs_SETSS0:
	ex de,hl	
mvs_SETSS1:	; GET FIRST BYTE OF SPRITE
	ld a,(de)	
	or a	
	jr z,mvs_SETSS4
	cp 080h
	jr nc,mvs_SETSS2
	ld c,a	
	add hl,bc	
	inc de	
	jr mvs_SETSS1
mvs_SETSS2:	; SCREEN BYTE ALREADY OCCUPIED ?
	push af	
	and (hl)	
	and 03fh
	jr z,mvs_SETSS3
	ld (mvs_SETBUF),a
mvs_SETSS3:
	pop af	
	or (hl)	
mvs_ERSSP1:	; OR 0 and patched LD A,80h both take 7 T
	or 000h

	ld (hl),a	
	inc hl	
	inc de	
	jr mvs_SETSS1
mvs_SETSS4:
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
mvs_SETBUF:	; FLAG FOR COLLISIONS
	defb	000H
;== DIRECTION TABLE FOR SPRITES ==
;-- SPRITE 1 --
mvs_DTS:
	defb	2,2,4,5,0,2,0,3	; Sprite 1
	defb	0,1,4,6,1,1,0,4	; Sprite 2
	defb	2,4,0,1,0,4,0,5	; Sprite 3
	defb	0,3,0,2,1,3,0,6	; Sprite 4
	defb	2,6,0,3,0,6,3,1	; Sprite 5
	defb	0,5,0,4,1,5,3,2	; Sprite 6
;== FIND A GRAPHIC BLOCK IN SPRITE CONTROL BLOCK ==
mvs_FNDSCB:
	push de	
	push bc	
	ld b,a	
	ld hl,mvs_SCB-9
	ld de,00009h
mvs_FNDSC1:
	add hl,de	
	djnz mvs_FNDSC1
	pop bc	
	pop de	
	ret	
;== MOVE A SPRITE IN DESIRED DIRECTION ==
mvs_MOVSP:
	push hl	
	push de	
	push bc	
	push af	
	call mvs_FNDSCB
	push hl	
	ld bc,00007h
	add hl,bc	
	ld a,d	
	cp 004h
	jr nz,mvs_MOVSP1
	ld c,000h
	dec (hl)	
	jr mvs_MOVSP4
mvs_MOVSP1:
	cp 008h
	jr nz,mvs_MOVSP2
	ld c,002h
	inc hl	
	dec (hl)	
	jr mvs_MOVSP4
mvs_MOVSP2:
	cp 006h
	jr nz,mvs_MOVSP3
	ld c,004h
	inc (hl)	
	jr mvs_MOVSP4
mvs_MOVSP3:
	ld c,006h
	inc hl	
	inc (hl)	
mvs_MOVSP4:
	pop hl	
	inc hl	
	ld b,(hl)	
	push hl	
	ld hl,mvs_DTS-8
	ld de,00008h
mvs_MOVSP5:
	add hl,de	
	djnz mvs_MOVSP5
	add hl,bc	
	ld a,(hl)	
	inc hl	
	ld c,(hl)	
	pop hl	
	ld (hl),c	
	inc hl	
	ld e,(hl)	
	inc hl	
	ld d,(hl)	
	dec hl	
	or a	
	jr z,mvs_MVSP12
	dec a	
	jr nz,mvs_MOVSP6
	ld c,001h
	jr mvs_MVSP10
mvs_MOVSP6:
	dec a	
	jr nz,mvs_MOVSP7
	ld c,001h
	jr mvs_MOVSP9
mvs_MOVSP7:
	dec a	
	jr nz,mvs_MOVSP8
	ld c,040h
	jr mvs_MVSP10
mvs_MOVSP8:
	ld c,040h
mvs_MOVSP9:
	ex de,hl	
	xor a	
	sbc hl,bc
	jr mvs_MVSP11
mvs_MVSP10:
	ex de,hl	
	add hl,bc	
mvs_MVSP11:
	ex de,hl	
	ld (hl),e	
	inc hl	
	ld (hl),d	
mvs_MVSP12:
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;== MOVE A GRAPHIC ==
mvs_MOVGR:
	push de	
	push af	
	ld a,d	
	cp 005h
	jr z,mvs_MOVGR1
	cp 001h
	jr z,mvs_MOVGR2
	cp 003h
	jr z,mvs_MOVGR3
	cp 007h
	jr z,mvs_MOVGR4
	cp 009h
	jr z,mvs_MOVGR5
	pop af	
	pop de	
	jp mvs_MOVSP
mvs_MOVGR1:
	pop af	
	pop de	
	ret	
mvs_MOVGR2:
	pop af	
	ld d,002h
	call mvs_MOVSP
	ld d,004h
	call mvs_MOVSP
	pop de	
	ret	
mvs_MOVGR3:
	pop af	
	ld d,002h
	call mvs_MOVSP
	ld d,006h
	call mvs_MOVSP
	pop de	
	ret	
mvs_MOVGR4:
	pop af	
	ld d,004h
	call mvs_MOVSP
	ld d,008h
	call mvs_MOVSP
	pop de	
	ret	
mvs_MOVGR5:
	pop af	
	ld d,006h
	call mvs_MOVSP
	ld d,008h
	call mvs_MOVSP
	pop de	
	ret	
;== MOVE ALL SPRITES ==
mvs_MOVASP:
	push hl	
	push de	
	push bc	
	push af	
	ld a,001h
	ld b,01eh
	ld hl,mvs_SCB+1
mvs_MOVAS1:
	push bc	
	push hl	
	push af	
	ld a,(hl)	
	or a	
	jr z,mvs_MOVAS6
	inc hl	
	inc hl	
	inc hl	
mvs_MOVAS2:
	ld b,(hl)	
	inc hl	
	ld c,(hl)	
	push hl	
	ld de,00010h
	ld hl,mvs_SMT-16
mvs_MOVAS3:	; FIND DIRECTION IN SMT
	add hl,de	
	djnz mvs_MOVAS3
	add hl,bc	
	ld a,(hl)	
	or a	
	jr z,mvs_MOVAS5
	inc bc	
	pop hl	
	ld (hl),c	
	ld d,a	
	pop af	
	call mvs_MOVGR
mvs_MOVAS4:
	pop hl	
	pop bc	
	inc a	
	ld de,00009h
	add hl,de	
	djnz mvs_MOVAS1
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
mvs_MOVAS5:	; RESET POINTER TO SMT ELEMENT
	pop hl	
	ld (hl),000h
	dec hl	
	jr mvs_MOVAS2
mvs_MOVAS6:	; NEXT SCB
	pop af	
	jr mvs_MOVAS4
;== ERASE ALL SPRITES ==
mvs_ERSASP:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,mvs_ERSSP
	ld (mvs_ERSAS2+1),hl
	jr mvs_ERSAS1
;== SET ALL SPRITES ==
mvs_SETASP:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,mvs_SETSSP
	ld (mvs_ERSAS2+1),hl
mvs_ERSAS1:	; GO THROUGH ALL 30 SPRITES
	ld b,01eh
	ld hl,mvs_SCB
mvs_SETAS1:
	push bc	
	push hl	
	ld b,(hl)	
	inc hl	
	ld a,(hl)	
	or a	
	jr z,mvs_SETAS3
	push af	
	inc hl	
	ld e,(hl)	
	inc hl	
	ld d,(hl)	
	inc hl	
	inc hl	
	inc hl	
	ld c,(hl)	
	push de	
	ld de,00006h
	ld hl,mvs_AST-6
mvs_SETAS2:
	add hl,de	
	djnz mvs_SETAS2
	add hl,bc	
	ld a,(hl)	
	pop de	
	pop bc	
	call mvs_FNDSPR
mvs_ERSAS2:	; SET OR ERASE SUB-SPRITE
	call mvs_SETSSP
mvs_SETAS3:
	pop hl	
	ld de,00009h
	add hl,de	
	pop bc	
	djnz mvs_SETAS1
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;== ALTERNATE SPRITES ==
mvs_ALTSP:
	push hl	
	push de	
	push bc	
	push af	
	ld b,01eh
	ld de,00006h
	ld hl,mvs_SCB
mvs_ALTSP1:
	push bc	
	push hl	
	ld b,(hl)	
	inc hl	
	ld a,(hl)	
	or a	
	jr z,mvs_ALTSP5
	inc hl	
	inc hl	
	inc hl	
	inc hl	
	inc hl	
	ld c,(hl)	
	ld hl,mvs_AST-6
mvs_ALTSP2:
	add hl,de	
	djnz mvs_ALTSP2
	add hl,bc	
	inc hl	
	inc bc	
	ld a,(hl)	
	or a	
	jr nz,mvs_ALTSP3
	ld c,000h
mvs_ALTSP3:
	pop hl	
	add hl,de	
	ld (hl),c	
mvs_ALTSP4:
	inc hl	
	inc hl	
	inc hl	
	pop bc	
	djnz mvs_ALTSP1
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
mvs_ALTSP5:
	pop hl	
	add hl,de	
	jr mvs_ALTSP4
;== SET A GRAPHIC BLOCK ==
mvs_SET:
	push hl	
	push de	
	push bc	
	push af	
	ld a,080h
	jr mvs_MASK
;== RESET A GRAPHIC BLOCK ==
mvs_RESET:
	push hl	
	push de	
	push bc	
	push af	
	ld a,001h
	jr mvs_MASK
;== VERIFY A GRAPHIC BLOCK ==
mvs_POINT:
	push hl	
	push de	
	push bc	
	push af	
	xor a	
;** CALCULATE PIXEL POSITION **
mvs_MASK:
	push af	
	ld a,h	
	push af	
	ld a,l	
	ld d,0ffh
mvs_MASK1:
	inc d	
	sub 003h
	jr nc,mvs_MASK1
	add a,003h
	ld c,a	
	pop af	
	add a,a	
	ld e,a	
	ld b,002h
mvs_MASK2:
	ld a,d	
	rra	
	ld d,a	
	ld a,e	
	rra	
	ld e,a	
	djnz mvs_MASK2
	ld a,c	
	adc a,a	
	inc a	
	ld b,a	
	xor a	
	scf	
mvs_MASK3:
	adc a,a	
	djnz mvs_MASK3
	ld c,a	
	ld a,d	
l6257h:
	call mvs_direct_pixel
	ld a,(de)	
	or a	
	jp m,mvs_MASK4
	ld a,080h
mvs_MASK4:
	ld b,a	
	pop af	
	or a	
	ld a,b	
	jr z,mvs_MASPOI
	ld (de),a	
	jp m,mvs_MASSET
; RESET
	ld a,c	
	cpl	
	ld c,a	
	ld a,(de)	
	and c	
mvs_MASRE1:
	ld (de),a	
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
mvs_MASSET:	; SET
	or c	
	jr mvs_MASRE1
mvs_MASPOI:	; POINT
	and c	
	or a	
	pop hl	
	pop bc	
	pop de	
	pop hl	
	ret	
;== LINE, CONNECTS TWO POINTS ON SCREEN ==
mvs_SETLIN:
	push hl	
	push de	
	push bc	
	push af	
	push ix
	push iy
	push hl	
	ld hl,mvs_SET
	ld (mvs_UP11+1),hl
	pop hl	
	jr mvs_LINE
;== RESETS A LINE ON SCREEN ==
mvs_RESLIN:
	push hl	
	push de	
	push bc	
	push af	
	push ix
	push iy
	push hl	
	ld hl,mvs_RESET
	ld (mvs_UP11+1),hl
	pop hl	
;** SUBROUTINE TO CALCULATE POINTS FOR THE LINE **
mvs_LINE:
	ld a,h	
	ld (mvs_BUF13),a
	ld a,l	
	ld (mvs_BUF14),a
	ld a,d	
	ld (mvs_BUF1),a
	ld a,e	
	ld (mvs_BUF4),a
	call mvs_LINE0
	pop iy
	pop ix
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
mvs_LINE0:
	ld hl,00000h
	ld (mvs_BUF2),hl
	ld a,(mvs_BUF13)
	ld b,a	
	ld a,(mvs_BUF1)
	cp b	
	jp z,mvs_VERLIN
	ld a,(mvs_BUF4)
	ld b,a	
	ld a,(mvs_BUF14)
	cp b	
	jp z,mvs_HORLIN
	sub b	
	ld (mvs_BUF16),a
	jp p,mvs_LINE1
	neg
mvs_LINE1:
	cp 001h
	jr nz,mvs_LINE2
	ld a,002h
mvs_LINE2:
	ld (mvs_BUF6),a
	ld a,(mvs_BUF1)
	ld b,a	
	ld a,(mvs_BUF13)
	sub b	
	jp p,mvs_LINE3
	neg
mvs_LINE3:
	ld (mvs_BUF5),a
	cp 001h
	jr nz,mvs_LINE4
	ld a,(mvs_BUF6)
	rra	
	ld (mvs_BUF6),a
mvs_LINE4:
	ld a,(mvs_BUF5)
	ld d,a	
	ld a,(mvs_BUF6)
	ld c,a	
	res 7,d
	res 7,c
	ld ix,mvs_BUF7
	call mvs_UP3
	ld a,(mvs_BUF1)
	ld b,a	
	ld a,(mvs_BUF13)
	sub b	
	jp m,mvs_LINE11
	ld a,(mvs_BUF4)
	ld (mvs_BUF11),a
	ld a,(mvs_BUF16)
	bit 7,a
	jr nz,mvs_LINE5
	ld a,001h
	jr mvs_LINE6
mvs_LINE5:
	ld a,0ffh
mvs_LINE6:
	ld (mvs_BUF16),a
mvs_LINE7:
	ld a,(mvs_BUF1)
	ld e,a	
	ld (mvs_BUF12),a
	ld a,(mvs_BUF11)
	ld d,a	
	call mvs_UP1
	ld ix,mvs_BUF1
	ld iy,mvs_BUF7
	ld a,08eh
	ld (mvs_UP52+1),a
	call mvs_UP5
	ld a,(mvs_BUF1)
	ld b,a	
	ld a,(mvs_BUF13)
	sub b	
	jp p,mvs_LINE8
	ld a,(mvs_BUF13)
	ld (mvs_BUF1),a
mvs_LINE8:
	ld a,(mvs_BUF12)
	ld b,a	
	ld a,(mvs_BUF1)
	sub b	
	cp 001h
	jr z,mvs_LINE10
	ld a,(mvs_BUF12)
	ld (mvs_BUF10),a
mvs_LINE9:
	ld a,(mvs_BUF10)
	ld e,a	
	ld a,(mvs_BUF11)
	ld d,a	
	call mvs_UP1
	ld a,(mvs_BUF10)
	inc a	
	ld (mvs_BUF10),a
	ld b,a	
	ld a,(mvs_BUF1)
	sub b	
	jp p,mvs_LINE9
mvs_LINE10:
	call mvs_UP4
	jr mvs_LINE7
mvs_LINE11:
	ld a,(mvs_BUF4)
	ld (mvs_BUF11),a
	ld a,(mvs_BUF16)
	bit 7,a
	jr nz,mvs_LINE12
	ld a,001h
	jr mvs_LINE13
mvs_LINE12:
	ld a,0ffh
mvs_LINE13:
	ld (mvs_BUF16),a
mvs_LINE14:
	ld a,(mvs_BUF1)
	ld e,a	
	ld (mvs_BUF12),a
	ld a,(mvs_BUF11)
	ld d,a	
	call mvs_UP1
	ld a,09eh
	ld (mvs_UP52+1),a
	ld ix,mvs_BUF1
	ld iy,mvs_BUF7
	call mvs_UP5
	ld a,(mvs_BUF1)
	ld b,a	
	ld a,(mvs_BUF13)
	sub b	
	dec a	
	jp m,mvs_LINE15
	ld a,(mvs_BUF13)
	ld (mvs_BUF1),a
mvs_LINE15:
	ld a,(mvs_BUF1)
	ld b,a	
	ld a,(mvs_BUF12)
	sub b	
	cp 001h
	jr z,mvs_LINE17
	ld a,(mvs_BUF12)
	ld (mvs_BUF10),a
mvs_LINE16:
	ld a,(mvs_BUF10)
	ld e,a	
	ld a,(mvs_BUF11)
	ld d,a	
	call mvs_UP1
	ld a,(mvs_BUF10)
	dec a	
	ld (mvs_BUF10),a
	ld e,a	
	ld a,(mvs_BUF1)
	ld b,a	
	ld a,e	
	sub b	
	jp p,mvs_LINE16
mvs_LINE17:
	call mvs_UP4
	jr mvs_LINE14
mvs_VERLIN:
	ld a,(mvs_BUF4)
	ld (mvs_BUF10),a
mvs_VERLN1:
	ld a,(mvs_BUF10)
	ld d,a	
	ld a,(mvs_BUF1)
	ld e,a	
	call mvs_UP1
	ld a,(mvs_BUF4)
	ld b,a	
	ld a,(mvs_BUF14)
	sub b	
	jp m,mvs_VERLN2
	ld a,(mvs_BUF10)
	inc a	
	ld (mvs_BUF10),a
	ld b,a	
	ld a,(mvs_BUF14)
	sub b	
	jp p,mvs_VERLN1
	ret	
mvs_VERLN2:
	ld a,(mvs_BUF10)
	dec a	
	ld (mvs_BUF10),a
	ld e,a	
	ld a,(mvs_BUF14)
	ld b,a	
	ld a,e	
	sub b	
	jp p,mvs_VERLN1
	ret	
mvs_HORLIN:
	ld a,(mvs_BUF1)
	ld (mvs_BUF10),a
mvs_HORLN1:
	ld a,(mvs_BUF10)
	ld e,a	
	ld a,(mvs_BUF4)
	ld d,a	
	call mvs_UP1
	ld a,(mvs_BUF1)
	ld b,a	
	ld a,(mvs_BUF13)
	sub b	
	jp m,mvs_HORLN2
	ld a,(mvs_BUF10)
	inc a	
	ld (mvs_BUF10),a
	ld b,a	
	ld a,(mvs_BUF13)
	sub b	
	jp p,mvs_HORLN1
	ret	
mvs_HORLN2:
	ld a,(mvs_BUF10)
	dec a	
	ld (mvs_BUF10),a
	ld e,a	
	ld a,(mvs_BUF13)
	ld b,a	
	ld a,e	
	sub b	
	jp p,mvs_HORLN1
	ret	
mvs_UP1:
	push hl	
	ld h,e	
	ld l,d	
mvs_UP11:
	call mvs_SET
	pop hl	
	ret	
mvs_UP3:
	xor a	
	ld h,003h
mvs_UP31:
	ld b,007h
mvs_UP32:
	rl d
	rl a
	cp c	
	ex af,af'	
	ld l,b	
	sla l
	sla l
	sla l
	ld a,0c3h
	or l	
	ld (mvs_UP33+1),a
	res 6,a
	ld (mvs_UP34+1),a
	ex af,af'	
	jr c,mvs_UP34
	sub c	
mvs_UP33:
	rlc b
	jr mvs_UP35
mvs_UP34:
	rlc b
mvs_UP35:
	dec b	
	jp p,mvs_UP32
	ld (ix+000h),e
	inc ix
	ld d,000h
	dec h	
	jr nz,mvs_UP31
	ret	
mvs_UP4:
	ld a,(mvs_BUF16)
	ld b,a	
	ld a,(mvs_BUF11)
	add a,b	
	ld (mvs_BUF11),a
	ld a,b	
	cp 001h
	jr nz,mvs_UP41
	ld a,(mvs_BUF11)
	ld b,a	
	ld a,(mvs_BUF14)
	sub b	
	ret p	
	jr mvs_UP42
mvs_UP41:
	ld a,(mvs_BUF14)
	ld b,a	
	ld a,(mvs_BUF11)
	sub b	
	ret p	
mvs_UP42:
	ld a,(mvs_BUF15)
	ld (mvs_BUF1),a
	pop hl	
	ld a,(mvs_BUF14)
	ld d,a	
	ld a,(mvs_BUF13)
	ld e,a	
	call mvs_UP1
	ret	
mvs_UP5:
	ld de,00002h
	ld b,003h
	add ix,de
	add iy,de
	xor a	
mvs_UP51:
	ld a,(ix+000h)
mvs_UP52:
	adc a,(iy+000h)
	ld (ix+000h),a
	djnz mvs_UP53
	ret	
mvs_UP53:
	dec ix
	dec iy
	jr mvs_UP51
mvs_BUF0:
	defb	000H
mvs_BUF1:	; X2-COORDINATE
	defb	000H
mvs_BUF2:
	defb	000H
	defb	000H
mvs_BUF4:	; Y2-COORDINATE
	defb	000H
mvs_BUF5:
	defb	000H
mvs_BUF6:
	defb	000H
mvs_BUF7:
	defb	000H
	defb	000H
	defb	000H
mvs_BUF10:
	defb	000H
mvs_BUF11:
	defb	000H
mvs_BUF12:
	defb	000H
mvs_BUF13:	; X1-COORDINATE
	defb	000H
mvs_BUF14:	; Y1-COORDINATE
	defb	000H
mvs_BUF15:
	defb	000H
mvs_BUF16:
	defb	000H
;== GENERATE A RANDOM NUMBER IN 'A' ==
mvs_RANDOM:
	push hl	
	ld a,r
	add a,c	
	rrca	
	ld l,a	
	and 002h
	srl a
	ld h,a	
	add a,(hl)	
	rrca	
	add a,(hl)	
	srl a
	sub (hl)	
	add a,e	
	rrca	
	add a,c	
	pop hl	
	ret	
;== PREPARE TEXT IN BUFFER ==
mvs_LDTXT:
	push hl	
	push de	
	push bc	
	push af	
	push ix
	ld ix,mvs_INTRO-5
	ld a,(ix+025h)
	ld ix,int_SCR1+2
	cp 050h
	jr z,mvs_CPRGHT
	ld (ix+014h),a
mvs_CPRGHT:
	pop ix
	ld a,080h
	call mvs_CPYBUF
mvs_LDTXT_CONT:
	ld bc,ext_BUFFE
mvs_LDT1:	; GET ADDRESS
	ld e,(hl)	
	inc hl	
	ld d,(hl)	
	inc hl	
	ld a,d	
	or e	
	jr z,mvs_LDT3
	ex de,hl	
	add hl,bc	
	ex de,hl	
mvs_LDT2:	; COPY TEXT TO BUFFER
	ld a,(hl)	
	inc hl	
	or a	
	jr z,mvs_LDT1
	ld (de),a	
	inc de	
	jr mvs_LDT2
mvs_LDT3:
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;== FILL SCREEN EITHER WITH 128,191 OR NOTHING ==
; Slow line-pattern effects are removed; only choices 0..2 are selected.
mvs_PRSCR:
	push af	
mvs_PRS0:	; DO IT BY RANDOM
	call mvs_RANDOM
	and 00fh
mvs_PRS_REDUCE:
	cp 003h	; Map to choices 0..2 instead of retrying the ROM-dependent RNG
	jr c,mvs_PRS01
	sub 003h
	jr mvs_PRS_REDUCE ; At most five reductions, even if the RNG repeats forever
mvs_PRS01:
	or a	
	jr nz,mvs_PRS1
	pop af	
	ret	
mvs_PRS1:
	dec a	
	jr nz,mvs_PRS2
	ld a,0bfh
mvs_PRS11:
	call mvs_CPYBUF
	call mvs_COPBUF
	ld hl,04e20h
	call mvs_DELAY
	pop af	
	ret	
mvs_PRS2:
	ld a,080h
	jr mvs_PRS11
; The random-reveal RNG is the unwrapped GALAXY 51D5h / COSMIC 610Dh
; routine. COPY1 discards HL afterwards, so no save/restore is needed.
; Keeping the native instruction path preserves its data-dependent rasp.
snd_transition_random:
	ld a,r
	add a,c
	rrca
	ld l,a
	and 002h
	srl a
	ld h,a
	add a,(hl)
	rrca
	add a,(hl)
	srl a
	sub (hl)
	add a,e
	rrca
	add a,c
	ret
; Native transition waveforms share the fast eight-step scroll renderer.
; All setup precedes the first output; the interval records count every
; graphics call as well as the delay path. The alternate registers hold the
; copy pointers and are saved/restored by the BUFSCR scroll branches.
snd_scroll_left_start:
	ld hl,snd_scroll_left_shift
	ld (snd_scroll_kind+1),hl
	ld hl,snd_scroll_left_after_shift
	ld (snd_scroll_boundary+1),hl
	ld hl,snd_scroll_finish_left
	ld (snd_scroll_finish+1),hl
	ld hl,ext_BUFFE
	ld (snd_scroll_source),hl
	ld a,040h
	ld (snd_scroll_chunks),a
	exx
	ld hl,03c08h
	ld de,03c00h
	exx
	ld hl,snd_scroll_left_steps
	jp snd_scroll_play
snd_scroll_down_start:
	ld hl,snd_scroll_down_shift
	ld (snd_scroll_kind+1),hl
	ld hl,snd_scroll_down_after_shift
	ld (snd_scroll_boundary+1),hl
	ld hl,snd_scroll_finish_down
	ld (snd_scroll_finish+1),hl
	ld hl,04900h
	ld (snd_scroll_source),hl
	ld a,038h
	ld (snd_scroll_chunks),a
	exx
	ld hl,03f7fh
	ld de,03fffh
	exx
	ld hl,snd_scroll_down_steps
	jp snd_scroll_play
;== COPY BUFFER TO SCREEN BY RANDOM ==
mvs_COPBUF:
	push af	
	call mvs_RANDOM
	and 003h
	call mvs_BUFSCR
	pop af	
	ret	
;== COPY BUFFER TO SCREEN ==
mvs_BUFSCR:
	push hl	
	push de	
	push bc	
	push af	
	push ix
	push iy
mvs_BUFSC0:	; CALL DIFFERENT ROUTINES
	or a	
	jr z,mvs_BUFSC1
	dec a	
	jr z,mvs_BUFSC2
	dec a	
	jr z,mvs_BUFSC3
	jr mvs_BUFSC0
mvs_BUFSC1:
	call mvs_COPY1
	jr mvs_BUFS10
mvs_BUFSC2:
	exx
	push bc
	push de
	push hl
	exx
	call mvs_COPY2
	jr snd_scroll_restore_alt
mvs_BUFSC3:
	exx
	push bc
	push de
	push hl
	exx
	call mvs_COPY3
snd_scroll_restore_alt:
	exx
	pop hl
	pop de
	pop bc
	exx
	jr mvs_BUFS10
mvs_BUFS10:
	pop iy
	pop ix
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;** COPY1, COPY BUFFER BY RANDOM **
mvs_COPY1:	; BYTES TO COPY
	ld bc,00400h
mvs_COPY11:	; GET RANDOM NUMBER IN 'A'
	call snd_transition_random
	ld e,a	
	call snd_transition_random
	and 003h
	ld d,a	
	ld a,001h
	out (0ffh),a
mvs_COPY12:
	ld hl,ext_BUFFE
	add hl,de	
	ld a,(hl)	
	or a	
	jr z,mvs_COPY13
	ld (hl),000h
	push af
	ld a,002h
	out (0ffh),a
	pop af
	ld hl,03c00h
	add hl,de	
	ld (hl),a	
	dec bc	
	ld a,b	
	or c	
	jr nz,mvs_COPY11
	ret	
mvs_COPY13:	; GET A DIFFERENT LOCATION
	ld hl,0fff9h
	add hl,de	
	ex de,hl	
	ld a,d	
	and 003h
	ld d,a	
	jr mvs_COPY12
;** COPY2: EIGHT COLUMNS PER STEP, GALAXY ROW-REVEAL SOUND **
mvs_COPY2:
	jp snd_scroll_left_start
;** COPY3: TWO ROWS PER STEP, COSMIC CURTAIN SOUND **
mvs_COPY3:
	jp snd_scroll_down_start
;== COPY 'A' INTO WHOLE BUFFER ==
mvs_CPYBUF:
	push hl	
	push de	
	push bc	
	ld hl,ext_BUFFE
	ld de,04501h
	ld bc,00400h
	ld (hl),a	
	ldir
	pop bc	
	pop de	
	pop hl	
	ret	
;== COUNT UP TO 'HL' ==
mvs_DELAY:
	push hl	
	push af	
mvs_DELAY1:
	dec hl	
	ld a,h	
	or l	
	jr nz,mvs_DELAY1
	pop af	
	pop hl	
	ret	
; Gameplay's active block copies yield between eight-byte groups. Reserving the
; last byte lets the final LDI restore exactly the native LDIR flag result.
mvs_timed_ldir:
	push af
	ld a,(snd_voice_active)
	or a
	jp z,mvs_copy_quiet ; @snd_quiet: no voice or clock can run inside this copy
	pop af
	push af
	dec bc
	ld a,b
	or c
	jp z,mvs_timed_copy_last
mvs_timed_copy_prefix:
	bit 0,c
	jp z,mvs_timed_prefix_1
	ldi
mvs_timed_prefix_1:
	bit 1,c
	jp z,mvs_timed_prefix_2
	ldi
	ldi
mvs_timed_prefix_2:
	bit 2,c
	jp z,mvs_timed_prefix_3
	ldi
	ldi
	ldi
	ldi
mvs_timed_prefix_3:
	bit 3,c
	jp z,mvs_timed_prefix_done
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
mvs_timed_prefix_done:
	ld a,b
	or c
	jp z,mvs_timed_copy_last
mvs_timed_copy_bulk:
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ld a,b
	or c
	jp nz,mvs_timed_copy_bulk
mvs_timed_copy_last:
	inc bc ; Restore the reserved final byte before LDI decrements BC to zero
	pop af
	ldi
	ret
;== MESSAGE FOR TICKERTAPE ==
mvs_TEXT1:
	defm	'Program written by Arno Puder / September 1983.'
	defm	'        Press         for instructions,'
	defm	'         to start game.'
	defm	'                   '
	defb	0	; String terminator
mvs_TEXT2:
	defm	'Program written by Arno Puder / September 1983.'
	defm	'        Press <ENTER> for instructions,'
	defm	' <CLEAR> to start game.'
	defm	'                   '
	defb	0	; String terminator
mvs_TEXT3:
	defm	'Program written by Arno Puder  Hohner Str.16  '
	defm	'5206 Neunkirchen-S.1, W.-Germany.   *C*O*P*Y*'
	defm	' this program ! ! !             Press        '
	defm	' to start game.'
	defm	'                   '
	defb	0	; String terminator
mvs_TEXT4:
	defm	'Program written by Arno Puder  Hohner Str.16  '
	defm	'5206 Neunkirchen-S.1, W.-Germany.            '
	defm	' this program ! ! !             Press <CLEAR>'
	defm	' to start game.'
	defm	'                   '
	defb	0	; String terminator
;== TEXT FOR EXPLANATIONS ==
mvs_TEXT5:
; Each entry is a screen offset followed by a zero-terminated message; the saved high scores follow the instructions.
	defw	141	; Screen offset
	defm	' **MISSILE DEFENSE** '
	defb	0	; String terminator
	defw	205	; Screen offset
	defm	' '
	defb	083h,083h,083h,083h,083h,083h,083h,083h,083h,083h,083h,083h,083h,083h,083h,083h	; Graphics
	defb	083h,083h,083h
	defm	' '
	defb	0	; String terminator
	defw	269	; Screen offset
	defm	'Mission: Top Secret !'
	defb	0	; String terminator
	defw	387	; Screen offset
	defm	'Use arrow keys to move in all directions'
	defb	0	; String terminator
	defw	450	; Screen offset
mvs_HISCORE_POS:	equ mvs_TEXT5+141
	defm	'Press "SPACEBAR" to fire  missiles forward'
	defb	0	; String terminator
	defw	517	; Screen offset
	defm	'and left & right arrow keys together'
	defb	0	; String terminator
	defw	588	; Screen offset
	defm	'to shoot  to the sides'
	defb	0	; String terminator
	defw	646	; Screen offset
	defm	'Play until all ships are exhausted'
	defb	0	; String terminator
	defw	772	; Screen offset
	defm	'Depress "BREAK" & "CLEAR" to abort game'
	defb	0	; String terminator
	defw	110	; Screen offset
	defb	095h	; Graphics
	defm	' High  Scores '
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	174	; Screen offset
	defb	09dh,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,0aeh	; Graphics
	defb	0	; String terminator
	defw	238	; Screen offset
	defb	095h	; Graphics
mvs_HISCORE_TAB:	equ mvs_TEXT5+349
mvs_HISCORE_1:	equ mvs_TEXT5+351
	defm	'Arno   180,020'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	302	; Screen offset
	defb	095h	; Graphics
	defm	'ALL     91,760'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	366	; Screen offset
	defb	095h	; Graphics
	defm	'A&C     75,770'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	430	; Screen offset
	defb	095h	; Graphics
	defm	'A2      73,640'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	494	; Screen offset
	defb	095h	; Graphics
	defm	'A&P!    64,220'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	558	; Screen offset
	defb	095h	; Graphics
	defm	'Arno    49,990'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	622	; Screen offset
	defb	095h	; Graphics
	defm	'A.P.    23,500'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	686	; Screen offset
	defb	095h	; Graphics
	defm	'A1       9,920'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	750	; Screen offset
	defb	095h	; Graphics
mvs_HISCORE_9:
	defm	'UWE2     7,750'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	814	; Screen offset
	defb	095h	; Graphics
mvs_HISCORE_10:
	defm	'UWE2     6,900'
	defb	0aah	; Graphics
	defb	0	; String terminator
	defw	878	; Screen offset
	defb	08dh,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08eh	; Graphics
	defb	0	; String terminator
	defw	0	; End of text
;== TEXT FOR INTRODUCTION SCREEN ==
mvs_TEXT6:
	defw	85
	defm	'YOU ARE about to play:'
	defb	0	; String terminator
	defw	0
;== GET NUMBER OF PLAYERS ==
mvs_TEXT7:
	defw	527
	defm	'Enter number of players (1 or 2) ?'
	defb	0	; String terminator
	defw	0
snd_scroll_play:
	ld a,001h
	ld (snd_scroll_level+1),a
	out (0ffh),a
	jp snd_scroll_next
; For K=0: delta=16*N+140+P. For K>0, add sum(work T+33)-10.
snd_scroll_next:
	ld b,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld a,d
	or a
	jr z,snd_scroll_no_work
snd_scroll_jobs:
	call snd_scroll_work
	dec d
	jr nz,snd_scroll_jobs
snd_scroll_no_work:
	ld e,(hl)
	inc hl
	ld d,snd_scroll_pad_page / 256
	push de
snd_scroll_delay:
	dec b
	jr nz,snd_scroll_delay
	ret
snd_scroll_out:
snd_scroll_level:
	ld a,001h
	xor 003h
	ld (snd_scroll_level+1),a
	out (0ffh),a
	jp snd_scroll_next
snd_scroll_last_out: ; Both references end on level 2; same 38 T as normal OUT
	ld a,001h
	xor 003h
	ld (snd_scroll_level+1),a
	out (0ffh),a
snd_scroll_finish:
	jp snd_scroll_finish_left
snd_scroll_finish_left: ; JP 10 + padding 43 + RET 10 = native 63-T tail
	ld b,002h
snd_scroll_left_tail:
	djnz snd_scroll_left_tail
	ld a,000h
	nop
	nop
	ret
snd_scroll_finish_down: ; JP 10 + padding 609 + RET 10 = native 629-T tail
	ld b,02dh
snd_scroll_down_tail:
	djnz snd_scroll_down_tail
	ld b,000h
	ld b,000h
	nop
	nop
	ret

; Code may relocate: self-modification targets use symbols.
;*********************************************
;== SUB-PROGRAM FOR THE INTRODUCTION SCREEN ==
;*********************************************
int_SCR1:
	di
	ld sp,int_STACK
	call snd_async_stop
	call snd_stop	; Also silence an animation aborted by the keyboard
	ld hl,00001h
	ld (int_POITT),hl
	ld (int_POIFRM),hl
	ld hl,0003ch
	ld (int_COUMOV),hl
	ld hl,ext_BUFFE
	ld (int_POITT1),hl
	ld a,001h
	ld (int_POITT3),a
	ld (int_FLGSPR),a
	call int_MOVE1
	xor a	
	ld (int_POITT4),a
	ld (int_FRMBUF),a
	ld hl,mvs_TEXT1
	ld (int_POITT5),hl
	ld hl,mvs_TEXT2
	ld (int_POITT6),hl
	call mvs_PRSCR
	ld hl,mvs_TEXT6
	call mvs_LDTXT
	call mvs_COPBUF
	ld hl,00000h
	call mvs_DELAY
	call int_DRAW
	ld hl,ext_BUFFE
	ld de,04501h
	ld (hl),020h
	ld bc,00064h
	ldir
	ld hl,35000
	ld (mvs_BUF0),hl
	ld a,001h
	ld (mvs_BUF2),a
int_S1:	; FLASH FRAME, ADVANCE TICKERTAPE,
	call int_TTFRM
	ld hl,00032h
	call mvs_DELAY
	call int_MOVE
	call int_KEYSCN
	ld hl,(mvs_BUF0)
	dec hl	
	ld (mvs_BUF0),hl
	ld a,h	
	or l	
	jr nz,int_S1
	ld a,(mvs_BUF2)
	dec a	
	ld (mvs_BUF2),a
	jr nz,int_S1
;***************************************
;== SUB-PROGRAM FOR THE SECOND SCREEN ==
;***************************************
int_SCR2:
	ld sp,int_STACK
	ld hl,00001h
	ld (int_POITT),hl
	ld (int_POIFRM),hl
	ld hl,ext_BUFFE
	ld (int_POITT1),hl
	ld a,001h
	ld (int_POITT3),a
	xor a	
	ld (int_POITT4),a
	ld (int_FRMBUF),a
	ld hl,mvs_TEXT3
	ld (int_POITT5),hl
	ld hl,mvs_TEXT4
	ld (int_POITT6),hl
	call mvs_PRSCR
	ld hl,mvs_TEXT5
	call mvs_LDTXT
	call snd_instructions_reveal
	ld hl,ext_BUFFE
	ld de,04501h
	ld (hl),020h
	ld bc,00064h
	ldir
	ld hl,35000
	ld (mvs_BUF0),hl
	ld a,001h
	ld (mvs_BUF2),a
int_S2:	; Same border scheduler while and after the one-shot music
	call snd_instructions_jingle
	ld hl,0001eh
	call mvs_DELAY
	ld a,(03840h)
	cp 002h
	jp z,g1_GME1
	ld hl,(mvs_BUF0)
	dec hl	
	ld (mvs_BUF0),hl
	ld a,h	
	or l	
	jr nz,int_S2
	ld a,(mvs_BUF2)
	dec a	
	ld (mvs_BUF2),a
	jr nz,int_S2
	jp ext_SETATM
;== SUBROUTINE TO ADVANCE FRAME & TICKERTAPE ==
int_TTFRM:
	ld hl,(int_POIFRM)
	dec hl	
	ld (int_POIFRM),hl
	ld a,h	
	or l	
	call z,int_FRAME
int_TTFRM_CONT:
	ld hl,(int_POITT)
	dec hl	
	ld (int_POITT),hl
	ld a,h	
	or l	
	ret nz	
int_TICK_RESET:
	ld hl,000a0h
	ld (int_POITT),hl
	ld hl,(int_POITT1)
	ld de,03fc0h
	ld b,040h
int_T1:	; ADVANCE TICKERTAPE
	ld a,(hl)	
	or a	
	jr nz,int_T2
	ld hl,(int_POITT2)
	jr int_T1
int_T2:
	ld (de),a	
	inc hl	
	inc de	
	djnz int_T1
	ld hl,(int_POITT1)
	ld a,(hl)	
	inc hl	
	or a	
	jr nz,int_TT1
	ld hl,(int_POITT2)
int_TT1:
	ld (int_POITT1),hl
	ld a,(int_POITT3)
	dec a	
	ld (int_POITT3),a
	ret nz	
	ld a,003h
	ld (int_POITT3),a
	ld a,(int_POITT4)
	or a	
	jr z,int_TT2
	dec a	
	ld (int_POITT4),a
	ld hl,(int_POITT5)
	ld de,04541h
	ld bc,000c8h
	ldir
	ret	
int_TT2:
	inc a	
	ld (int_POITT4),a
	ld hl,(int_POITT6)
	ld de,04541h
	ld bc,000c8h
	ldir
	ret	
int_FRAME:	; ADVANCE FRAME
	ld hl,003e8h
	ld (int_POIFRM),hl
	ld a,(int_FRMBUF)
	or a	
	jr z,int_FR3
	dec a	
	ld (int_FRMBUF),a
	ld hl,03c00h
	ld de,03f80h
	ld b,040h
int_FR1:
	ld (hl),080h
	ex de,hl	
	ld (hl),080h
	ex de,hl	
	inc hl	
	inc de	
	djnz int_FR1
	ld hl,03c3fh
	ld de,0003fh
	ld b,00eh
int_FR2:
	ld (hl),080h
	inc hl	
	ld (hl),080h
	add hl,de	
	djnz int_FR2
	ret	
int_FR3:	; SET FRAME
	inc a	
	ld (int_FRMBUF),a
	ld a,0bfh
	ld (03c00h),a
	ld (03fbfh),a
	ld hl,03c01h
	ld de,03f81h
	ld b,03eh
int_FR4:
	ld (hl),083h
	ex de,hl	
	ld (hl),0b0h
	ex de,hl	
	inc hl	
	inc de	
	djnz int_FR4
	ld hl,03c3fh
	ld de,0003fh
	ld b,00eh
int_FR5:
	ld (hl),0bfh
	inc hl	
	ld (hl),0bfh
	add hl,de	
	djnz int_FR5
	ret	
int_POITT:	; COUNTDOWN FOR TICKERTAPE
	defw	0
int_POITT1:	; POSITION OF TICKERTAPE IN BUFFER
	defw	0
int_POITT2:	; BEGINNING OF BUFFER
	defw	ext_BUFFE+65
int_POITT3:	; COUNTDOWN FOR SWITCHING TICKERTAPE
	defb	000H
int_POITT4:	; KIND OF TEXT IN BUFFER
	defb	000H
int_POITT5:	; TEXT 1
	defw	0
int_POITT6:	; TEXT 2
	defw	0
int_POIFRM:	; COUNTDOWN FOR FRAME
	defw	0
int_FRMBUF:	; FLAG FOR FRAME
	defb	000H
;== SUBROUTINE TO DRAW 'MISSILE DEFENSE' ON SCREEN ==
int_DRAW:
	call snd_splash_play
	call snd_splash_restore
	jp snd_intro_jingle
;== MOVE MAN AND PLANE ==
int_MOVE:	; TIME TO MOVE PLANE OR MAN ?
	ld hl,(int_COUMOV)
	dec hl
	ld (int_COUMOV),hl
	ld a,h	
	or l
	ret nz
	ld hl,0003ch
	ld (int_COUMOV),hl
	call mvs_ERSASP
	call mvs_MOVASP
	call mvs_ALTSP
	ld a,(mvs_SCB+7)
	cp 07ch
	jr z,int_MOVE1
	jp mvs_SETASP
int_MOVE1:
	ld a,(int_FLGSPR)
	or a
	jr z,int_MOVE2
	dec a	
	ld (int_FLGSPR),a
	ld hl,int_PLNSCB
	ld de,mvs_SCB
	ld bc,00009h
	ldir
	ld a,005h
	ld (mvs_AST),a
	inc a
	ld (mvs_AST+1),a
	ld (mvs_SMT),a
	xor a
	ld (mvs_AST+2),a
	ld (mvs_SMT+1),a
	ret
int_MOVE2:	; INITIALIZE MAN SCB
	inc a
	ld (int_FLGSPR),a
	ld hl,int_MANSCB
	ld de,mvs_SCB
	ld bc,00009h
	ldir
	ld hl,int_MANMOV
	ld de,mvs_SMT
	ld bc,00008h
	ldir
	xor a	
	ld (mvs_AST+2),a
	inc a	
	ld (mvs_AST),a
	inc a	
	ld (mvs_AST+1),a
	ret	
int_PLNSCB:	; PLANE SCB
	defb	1,1	; Alteration table, kind of sub-sprite
	defw	16129	; Screen location
	defb	1	; Movement table
	defb	0,0	; Movement index, alteration index
	defb	8,0	; X, Y coordinates
int_MANSCB:	; MAN SCB
	defb	1,5	; Alteration table, kind of sub-sprite
	defw	16065	; Screen location
	defb	1	; Movement table
	defb	0,0	; Movement index, alteration index
	defb	4,0	; X, Y coordinates
int_MANMOV:	; MOVEMENT OF MAN
	defb	9,6,6,6,3,1,7,0
int_COUMOV:	; COUNTDOWN FOR MOVEMENT
	defw	0
int_FLGSPR:	; KIND OF SPRITE ON SCREEN
	defb	000H
;== KEYBOARD SCAN FOR SCREEN 1 ==
int_KEYSCN:
	ld a,(03840h)
	cp 001h
	jp z,int_SCR2
	cp 002h
	jr z,g1_GME1
	ret	
;**************************************
;* MAIN ROUTINE FOR ALL GAMES. FIRST  *
;* RESETS ALL POINTERS AND THEN CALLS *
;* THE VARIOUS DIMENSIONS             *
;**************************************
g1_GME1:	; HOW MANY PLAYERS?
	ld sp,int_STACK
	call mvs_PRSCR
	ld hl,mvs_TEXT7
	call mvs_LDTXT
	call mvs_COPBUF
	jp ext_ZZ1
g1_KEYSCN_INIT:
	ld b,004h
g1_KEYSCN:
	jp ext_ZZ2
g1_KEYSCN_LOOP:
	cp 002h
	push af	
	jr z,g1_PLY1
	cp 004h
	jr z,g1_PLY2
	pop af	
	dec hl	
	ld a,h	
	or l	
	jr nz,g1_KEYSCN
	djnz g1_KEYSCN
	jp int_SCR1
g1_PLY1:
	ld a,001h
	jr g1_PLY
g1_PLY2:
	ld a,002h
g1_PLY:	; STORE NUMBER OF PLAYERS
	ld (g1_NUMPLY),a
	ld hl,g1_SCRE1
	ld de,g1_SCRE1+1
	ld bc,0000dh
	ld (hl),030h
	ldir
	ld hl,g1_HISCR
	ld de,g1_OLDHSC
	ld bc,00007h
	ldir
	ld a,004h
	ld (g1_NUMSH1),a
	ld (g1_NUMSH2),a
	ld a,001h
	ld (g1_PLDME1),a
	ld (g1_PLDME2),a
	pop af	
	jr nz,g1_GMELOP
	xor a	
	ld (g1_NUMSH2),a
g1_GMELOP:	; GAME LOOP
	ld hl,(g1_NUMSH1)
	ld a,h	
	or l	
	jp z,ext_GMEOVR
	ld a,l	
	or a	
	jr z,g1_PLYER2
	ld a,001h
	ld (g1_CRNPLY),a
	ld a,(g1_PLDME1)
	dec a	
	jr z,g1_PLDM11
	dec a	
	jr z,g1_PLDM12
	call g3_DIMEN3
	jr g1_PLDM1
g1_PLDM11:	; GAME1
	call g1_DIMEN1
	jr g1_PLDM1
g1_PLDM12:	; GAME2
	call g2_DIMEN2
g1_PLDM1:	; WAS PLAYER 1 DESTROYED?
	ld a,(g1_DESTRY)
	or a	
	call nz,g1_DSTRSH
	jr nz,g1_PLYER2
	ld a,(g1_PLDME1)
	inc a	
	ld (g1_PLDME1),a
	cp 004h
	jr nz,g1_GMELOP
	ld a,001h
	ld (g1_PLDME1),a
	jr g1_GMELOP
g1_PLYER2:	; ROUTINE FOR PLAYER 2
	ld a,(g1_NUMPLY)
	dec a	
	jr z,g1_GMELOP
	ld hl,(g1_NUMSH1)
	ld a,h	
	or l	
	jp z,ext_GMEOVR
	or a	
	jr z,g1_GMELOP
	ld a,002h
	ld (g1_CRNPLY),a
	ld a,(g1_PLDME2)
	dec a	
	jr z,g1_PLDM21
	dec a	
	jr z,g1_PLDM22
	call g3_DIMEN3
	jr g1_PLDM2
g1_PLDM21:	; GAME1
	call g1_DIMEN1
	jr g1_PLDM2
g1_PLDM22:	; GAME2
	call g2_DIMEN2
g1_PLDM2:	; WAS PLAYER 2 DESTROYED?
	ld a,(g1_DESTRY)
	or a	
	call nz,g1_DSTRSH
	jr nz,g1_GMELOP
	ld a,(g1_PLDME2)
	inc a	
	ld (g1_PLDME2),a
	cp 004h
	jr nz,g1_PLYER2
	ld a,001h
	ld (g1_PLDME2),a
	jr g1_PLYER2
g1_DESTRY:	; DESTROY FLAG
	defb	000H
;== FLASH SCREEN AND DESTROY SHIP ==
g1_DSTRSH:
	call snd_async_stop
	push hl	
	push de	
	push bc	
	push af	
	ld a,(g1_CRNPLY)
	dec a	
	jr nz,g1_DSTR1
	ld a,(g1_NUMSH1)
	dec a	
	ld (g1_NUMSH1),a
	ld a,031h
	jr g1_DSTR2
g1_DSTR1:
	ld a,(g1_NUMSH2)
	dec a	
	ld (g1_NUMSH2),a
	ld a,032h
g1_DSTR2:
	ld (g1_DSTMES+20),a
	; Reduce the former 10,000-iteration pause (128 ms on a Model III) to
	; one iteration so explosion preparation starts immediately.
	ld hl,00001h
	call mvs_DELAY
	call mvs_ERSASP
	call g1_BFSCR
	ld a,007h
	ld (mvs_SCB),a
	xor a	
	ld (mvs_SCB+6),a
	ld hl,mvs_SCB+9
	ld de,mvs_SCB+10
	ld bc,000ffh
	ld (hl),000h
	ldir
	call snd_death_start
	call snd_cosmic_play
snd_death_finish:
	call g1_BFSCR
	ld hl,g1_SCORE
	ld de,03c00h
	ld bc,00040h
	ldir
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
g1_DSTMES:
	defm	'** GAME OVER PLAYER 1 **'
;== GAME OVER ROUTINE ==
g1_GMEOVR:	; WHOSE NAME FIRST?
	ld hl,g1_SCRE1
	ld de,g1_SCRE2
	call g1_CMPSCR
	jr nz,g1_GMEO2
	ld a,001h
	ld (g1_CRNPLY),a
	call g1_CNG
	ld a,002h
g1_GMEO1:
	ld (g1_CRNPLY),a
	call g1_CNG
	call g1_CLRSPR
	jp ext_SAVEHS
g1_GMEO2:	; FIRST GET NAME PLAYER 2
	ld a,002h
	ld (g1_CRNPLY),a
	call g1_CNG
	ld a,001h
	jr g1_GMEO1
;== COPY SCORE TO HI-SCORES OF TODAY ==
g1_CNG:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,g1_SCRE1+6
	ld a,(g1_CRNPLY)
	dec a	
	jr z,g1_CNG1
	ld hl,g1_SCRE2+6
g1_CNG1:
	ld de,g1_SCORE+8
	ld bc,ext_TRYS
	lddr
	ld a,02ch
	ld (de),a	
	dec de	
	ld bc,ext_TRYS
	lddr
	ld (de),a	
	dec de	
	ld a,(hl)	
	ld (de),a	
	ex de,hl	
	ld b,009h
g1_CNG2:	; ERASE ALL LEADING '0' & ','
	ld a,(hl)	
	cp 030h
	jr z,g1_CNG3
	cp 02ch
	jr z,g1_CNG3
	jr g1_CNG5
g1_CNG3:
	ld (hl),020h
	inc hl	
	djnz g1_CNG2
g1_CNG4:	; SCORE = 0, STOP
	ld a,007h
	ld (g1_CMP_LENGTH+1),a
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
g1_CNG5:	; SET PARAMETER FOR COMPARE
	ld a,009h
	ld (g1_CMP_LENGTH+1),a
	ld b,00ah
	ld hl,g1_SCORE
	ld de,mvs_HISCORE_TAB
g1_CNG6:	; FIND RIGHT PLACE IN TABLE
	call g1_CMPSCR
	jr z,g1_CNG7
	ex de,hl	
	push bc	
	ld bc,00013h
	add hl,bc	
	pop bc	
	ex de,hl	
	djnz g1_CNG6
	jr g1_CNG4
g1_CNG7:	; FOUND PLACE = LAST POSITION?
	dec b	
	ld hl,mvs_HISCORE_9
	ld de,mvs_HISCORE_10
	jr z,g1_CNG9
g1_CNG8:
	push bc	
	ld bc,0000eh
	ldir
	ld bc,00021h
	xor a	
	sbc hl,bc
	ex de,hl	
	sbc hl,bc
	ex de,hl	
	pop bc	
	djnz g1_CNG8
g1_CNG9:
	push de	
	push de	
	pop hl	
	inc de	
	call g1_KEY
	ld (hl),020h
	ldir
	pop hl	
	push hl	
	ld bc,00005h
	add hl,bc	
	ld de,g1_SCORE
	ex de,hl	
	ld bc,00009h
	ldir
	call mvs_PRSCR
	ld a,(g1_CRNPLY)
	add a,030h
	ld (g1_TEXT5+12),a
	ld a,(g1_CRNPLY)
	dec a	
	jr z,g1_CNG10
	ld a,(g1_PLDME2)
	jr g1_CNG11
;** GET NAME OF PLAYER **
g1_CNG10:
	ld a,(g1_PLDME1)
g1_CNG11:	; CONVERT NUMBER TO ASCII
	add a,030h
	ld (g1_TEXT51-2),a
	ld hl,g1_TEXT5
	call mvs_LDTXT
	call mvs_COPBUF
	pop ix
	ld hl,00001h
	ld (int_POITT),hl
	ld (int_POIFRM),hl
	ld hl,ext_BUFFE
	ld (int_POITT1),hl
	ld a,001h
	ld (int_POITT3),a
	xor a	
	ld (int_POITT4),a
	ld (int_FRMBUF),a
	ld hl,g1_TEXT6
	ld (int_POITT5),hl
	ld hl,g1_TEXT7
	ld (int_POITT6),hl
	ld hl,ext_BUFFE
	ld de,04501h
	ld bc,00064h
	ld (hl),020h
	ldir
	ld a,0c8h
	ld (g1_CRBF1),a
	xor a	
	ld (g1_CRBF3),a
	ld (g1_CRBF4),a
	ld (g1_NUMCHR),a
	ld (g1_KEY1+2),a
	ld (g1_KEY2+2),a
	ld hl,03edeh
	ld (g1_CRBF2),hl
	ld hl,g1_KEYDCB
	ld de,04015h
	ld bc,00008h
	ldir
	ld hl,35000
	ld (g1_DELBF1),hl
	ld a,002h
	ld (g1_DELBF2),a
	ld hl,00a00h
	ld (int_TICK_RESET+1),hl
g1_KEYLOP:	; INPUT ROUTINE
	call int_TTFRM
	xor a	
	xor a	
	xor a	
	xor a	
	xor a	
	xor a	
	or a	
	jr nz,g1_KEY
	ld hl,(g1_DELBF1)
	dec hl	
	ld (g1_DELBF1),hl
	ld a,h	
	or l	
	jr nz,g1_KEYLOP
	ld a,(g1_DELBF2)
	dec a	
	ld (g1_DELBF2),a
	jr nz,g1_KEYLOP
g1_KEYSTP:	; RESET DELAY FOR TICKERTAPE
	ld hl,000c8h
	ld (int_TICK_RESET+1),hl
	ld hl,(g1_CRBF2)
	ld (hl),020h
	jp g1_CNG4
g1_DELBF1:	; COUNTDOWN FOR INPUT ROUTINE
	defw	0
g1_DELBF2:
	defb	000H
;** KEYBOARD-DCB FOR INPUT ROUTINE **
g1_KEYDCB:
	defb	1,227,3,0,0,0,75,73
;== ANALYSE KEYBOARD-SCAN ==
g1_KEY:	; = <ENTER>?
	cp 00dh
	jr z,g1_KEYSTP
	ld b,a	
	cp 008h
	jr z,g1_BS
	cp 01fh
	jr c,g1_KEYLOP
	ld a,(g1_NUMCHR)
	cp 004h
	jr z,g1_KEYLOP
	inc a	
	ld (g1_NUMCHR),a
	ld hl,(g1_CRBF2)
	ld (hl),b	
	inc hl	
	ld (g1_CRBF2),hl
g1_KEY1:	; COPY CHAR. TO SCORE TABLE
	ld (ix+000h),b
	ld hl,g1_KEY1+2
	inc (hl)	
	ld hl,g1_KEY2+2
	inc (hl)	
	jr g1_KEYLOP
g1_BS:	; NO CHAR. PRESSED?
	ld a,(g1_NUMCHR)
	or a	
	jr z,g1_KEYLOP
	dec a	
	ld (g1_NUMCHR),a
	ld hl,(g1_CRBF2)
	ld (hl),020h
	dec hl	
	ld (g1_CRBF2),hl
	ld hl,g1_KEY1+2
	dec (hl)	
	ld hl,g1_KEY2+2
	dec (hl)	
	ld a,020h
g1_KEY2:	; ERASE LAST CHAR. IN TABLE
	ld (ix+000h),a
	jp g1_KEYLOP
g1_NUMCHR:	; NUMBER OF TYPED CHARACTERS
	defb	000H
;== FLASH CURSOR AND NUMBER OF PLAYER ==
; TIME TO FLASH?
	ld a,(g1_CRBF1)
	dec a	
	ld (g1_CRBF1),a
	ret nz	
	ld a,0c8h
	ld (g1_CRBF1),a
	ld hl,(g1_CRBF2)
	ld a,(g1_CRBF3)
	or a	
	jr z,g1_FLSCR1
	xor a	
	ld (g1_CRBF3),a
	ld (hl),08fh
	ret	
g1_FLSCR1:
	inc a	
	ld (g1_CRBF3),a
	ld (hl),0bch
	ld a,(g1_CRBF4)
	or a	
	jr z,g1_FLSCR2
	xor a	
	ld (g1_CRBF4),a
	ld a,020h
	ld (g1_TEXT5+126),a
	ret	
g1_FLSCR2:
	inc a	
	ld (g1_CRBF4),a
	ld a,(g1_CRNPLY)
	add a,030h
	ld (g1_TEXT5+126),a
	ret	
g1_CRBF1:	; COUNTDOWN FOR CURSOR
	defb	000H
g1_CRBF2:	; CURSOR POSITION
	defw	0
g1_CRBF3:	; KIND OF CURSOR ON SCREEN
	defb	000H
g1_CRBF4:	; FLAG FOR FLASHING PLAYER
	defb	000H
;** TEXT FOR GETTING PLAYER'S NAME **
g1_TEXT5:
; Each entry is a screen offset followed by a zero-terminated message.
	defw	153	; Screen offset
	defm	'** PLAYER 1 **'
	defb	0	; String terminator
	defw	216	; Screen offset
	defm	'CONGRATULATIONS !'
	defb	0	; String terminator
	defw	337	; Screen offset
	defm	'You made it up to Dimension 1,'
g1_TEXT51:
	defb	0	; String terminator
	defw	398	; Screen offset
	defm	'and your score is one of the Top Ten'
	defb	0	; String terminator
	defw	468	; Screen offset
	defm	'highest scores of today !'
	defb	0	; String terminator
	defw	527	; Screen offset
	defm	'                                  '	; Name prompt blanked in current image
	defb	0	; String terminator
	defw	595	; Screen offset
	defm	'                          '	; ENTER prompt blanked in current image
	defb	0	; String terminator
	defw	0	; End of text
;** TEXT FOR TICKERTAPE **
g1_TEXT6:
	defm	'CONGRATULATIONS ! ! !  '
	defb	0	; String terminator
g1_TEXT7:
	defm	'CONGRATULATIONS        '
	defb	0	; String terminator
;======================================
;= PLAY GAME FOR CURRENT PLAYER UNTIL =
;= ONE SHIP IS DESTROYED, OR PLAYER   =
;= REACHED END.                       =
;======================================
g1_DIMEN1:	; PLAY GAME1
	ld (snd_saved_iy),iy
g1_stage_call:
	call g1_DIME0
	call snd_async_stop
	ld iy,(snd_saved_iy)
	call g1_RESBMB
	ld a,0cdh
	ld (l6257h),a
	ld hl,mvs_direct_pixel
	ld (l6257h+1),hl
	ret	
g1_DIME0:	; GIVE INSTRUCTIONS
	ld hl,g1_TEXT1
	call mvs_LDTXT
	ld hl,g1_TEXT0
	call g1_LDTWC
	ld a,(g1_CRNPLY)
	add a,030h
	ld (045e3h),a
	call mvs_COPBUF
	ld hl,00000h
	ld b,002h
g1_DIME1:	; DELAY FOR INSTRUCTIONS
	call g1_ABRSCN
	ld a,(03840h)
	dec a	
	jr z,g1_DIME2
	dec hl	
	ld a,h	
	or l	
	jr nz,g1_DIME1
	djnz g1_DIME1
g1_DIME2:	; CLEAR ALL SPRITES
	call g1_CLRSPR
	ld hl,g1_CARSCB
	ld de,mvs_SCB
	ld bc,00009h
	ldir
	ld hl,g1_ASTFIX
	ld de,mvs_AST
	ld bc,0002ah
	ldir
	ld hl,g1_SMTFIX
	ld de,mvs_SMT
	ld bc,00060h
	ldir
	ld hl,g1_LAND
	ld (g1_MVBF2),hl
	ld a,006h
	ld (g1_MVBF1),a
	ld a,002h
	ld (g1_MVBF3),a
	ld a,0cdh
	ld (l6257h),a
	ld hl,g1_BUFSET
	ld (l6257h+1),hl
	ld hl,00000h
	ld (g1_BMBLEF),hl
	ld (g1_BMBRIG),hl
	ld (g1_BMBUP),hl
	ld a,080h
	call mvs_CPYBUF
	ld hl,ext_BUFFE
	call g1_SETFRM
	call g1_INISCR
	call mvs_COPBUF
	call mvs_SETASP
	call g1_CLRBUF
	ld hl,04540h
	call g1_SETFRM
	ld a,0bfh
	ld (ext_BUFFE),a
	ld (0453fh),a
g1_LOOP:	; GAME LOOP
	call ext_NEXCOM
	call g1_MOVSCR
	ld hl,(g1_MVBF2)
	ld a,(hl)	
	ld (g1_DESTRY),a
	or a	
	ret z	
	ld a,01dh
	ld hl,mvs_SCB+9
g1_SETAS1:	; SET ALL SPRITES IN BUFFER
	push af	
	push hl	
	ld b,(hl)	
	inc hl	
	ld a,(hl)	
	or a	
	jp z,g1_SETAS3
	push af	
	inc hl	
	ld e,(hl)	
	inc hl	
	ld d,(hl)	
	inc hl	
	inc hl	
	inc hl	
	ld c,(hl)	
	push de	
	ld de,00006h
	ld hl,mvs_AST-6
g1_SETAS2:	; FIND KIND OF SUB-SPRITE
	add hl,de	
	djnz g1_SETAS2
	add hl,bc	
	ld a,(hl)	
	pop de	
	pop bc	
	call mvs_FNDSPR
	call mvs_SETSSP
	ld a,(mvs_SETBUF)
	or a	
	jp z,g1_SETAS3
	pop ix
	push ix
	ld a,(ix+000h)
	cp 007h
	jp z,g1_SETAS3
	dec a	
	ld b,a	
	ld a,(g1_CRNPLY)
	call g1_ADDSCR
	call snd_hit	; Confirmed live-enemy collision
	push hl	
	call g1_RESBMB
	call mvs_SETSSP
	ld hl,(g1_BMBLEF)
	ld a,h	
	or l	
	jr z,g1_HIT4
	call mvs_POINT
	jr z,g1_HIT3
g1_HIT2:	; BOMB LEFT HIT SPRITE
	ld hl,00000h
	ld (g1_BMBLEF),hl
	jr g1_HIT8
g1_HIT3:
	dec h	
	call mvs_POINT
	jr nz,g1_HIT2
g1_HIT4:
	ld hl,(g1_BMBRIG)
	ld a,h	
	or l	
	jr z,g1_HIT7
	call mvs_POINT
	jr z,g1_HIT6
g1_HIT5:	; BOMB RIGHT HIT SPRITE
	ld hl,00000h
	ld (g1_BMBRIG),hl
	jr g1_HIT8
g1_HIT6:
	inc h	
	call mvs_POINT
	jr nz,g1_HIT5
g1_HIT7:	; BOMB UP HIT SPRITE
	ld hl,00000h
	ld (g1_BMBUP),hl
g1_HIT8:	; SET REMAINING BOMBS
	ld hl,(g1_BMBLEF)
	ld a,h	
	or l	
	push af	
	call nz,mvs_SET
	dec h	
	pop af	
	call nz,mvs_SET
	ld hl,(g1_BMBRIG)
	ld a,h	
	or l	
	push af	
	call nz,mvs_SET
	inc h	
	pop af	
	call nz,mvs_SET
	ld hl,(g1_BMBUP)
	ld a,h	
	or l	
	jr z,g1_HIT9
	call mvs_SET
	dec hl	
	call mvs_SET
g1_HIT9:	; ERASE SUB-SPRITE
	pop hl	
	call mvs_ERSSP
	pop hl	
	push hl	
	ld (hl),007h
	inc hl	
	inc hl	
	inc hl	
	inc hl	
	ld (hl),004h
	inc hl	
	ld (hl),000h
	inc hl	
	ld (hl),000h
	inc hl	
	inc hl	
	ld (hl),0fbh
g1_SETAS3:	; NEXT SPRITE
	pop hl	
	ld de,00009h
	add hl,de	
	pop af	
	dec a	
	jp nz,g1_SETAS1
	call g1_BFSCR
	ld a,(mvs_SCB+1)
	ld b,a	
	ld a,(mvs_SCB+6)
	or a	
	ld a,003h
	jr z,g1_SHIP1
	ld a,004h
g1_SHIP1:	; FIND SUB-SPRITE
	call mvs_FNDSPR
	ld de,(mvs_SCB+2)
	call mvs_SETSSP
	ld a,(mvs_SETBUF)
	ld (g1_DESTRY),a
	or a	
	ret nz	
	jp g1_LOOP
;== MOVE PLAYER'S CAR IF REQUIRED ==
g1_KEYMOV:
	push af
	xor a
	ld (snd_shot_pending),a
	pop af
	push af
	push de
	jp ext_ZZ5
g1_KEYMOV_CONT:
	rla	
	jr nc,g1_KEYMV1
	ld de,(g1_BMBUP)
	ld a,d	
	or e	
	jr nz,g1_KEYMV1
	ld a,(mvs_SCB+8)
	cp 005h
	jr c,g1_KEYMV1
	ld a,(mvs_SCB+7)
	dec a	
	dec a	
	ld (g1_BMBUP+1),a
	ld a,(mvs_SCB+8)
	dec a	
	ld (g1_BMBUP),a
	call snd_mark_shot
g1_KEYMV1:	; TEST FOR <LEFT> & <RIGHT>
	ld a,(ext_BUFCOM)
	and 060h
	cp 060h
	jr nz,g1_KEYMV3
	ld de,(g1_BMBLEF)
	ld a,d	
	or e	
	jr nz,g1_KEYMV2
	xor a	
	ld a,(mvs_SCB+7)
	sbc a,004h
	ld (g1_BMBLEF+1),a
	ld a,(mvs_SCB+8)
	inc a	
	inc a	
	ld (g1_BMBLEF),a
	call snd_mark_shot
g1_KEYMV2:
	ld de,(g1_BMBRIG)
	ld a,d	
	or e	
	jr nz,g1_KEYMV3
	ld a,(mvs_SCB+7)
	ld (g1_BMBRIG+1),a
	ld a,(mvs_SCB+8)
	inc a	
	inc a	
	ld (g1_BMBRIG),a
	call snd_mark_shot
g1_KEYMV3:	; TEST FOR MOVEMENT
	ld a,(ext_BUFCOM)
	cp 040h
	jr z,g1_RIG
	cp 020h
	jr z,g1_LEF
	cp 010h
	jr z,g1_DOW
	cp 008h
	jr z,g1_UP
	cp 028h
	jr z,g1_UPLEF
	cp 048h
	jr z,g1_UPRIG
	cp 030h
	jr z,g1_DOWLEF
	cp 050h
	jr z,g1_DOWRIG
	jr g1_KEYMV4
g1_RIG:
	ld a,001h
	ld d,006h
	call mvs_MOVGR
	call mvs_MOVGR
	jr g1_KEYMV4
g1_LEF:
	ld a,001h
	ld d,004h
	call mvs_MOVGR
	call mvs_MOVGR
	jr g1_KEYMV4
g1_DOW:
	ld a,(mvs_SCB+8)
	cp 029h
	jr z,g1_KEYMV4
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jr g1_KEYMV4
g1_UP:
	ld a,(mvs_SCB+8)
	cp 002h
	jr z,g1_KEYMV4
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g1_KEYMV4
g1_UPLEF:
	ld a,(mvs_SCB+8)
	cp 002h
	jr z,g1_LEF
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g1_LEF
g1_UPRIG:
	ld a,(mvs_SCB+8)
	cp 002h
	jr z,g1_RIG
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g1_RIG
g1_DOWLEF:
	ld a,(mvs_SCB+8)
	cp 029h
	jr z,g1_LEF
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jr g1_LEF
g1_DOWRIG:
	ld a,(mvs_SCB+8)
	cp 029h
	jr z,g1_RIG
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jr g1_RIG
g1_KEYMV4:
	pop af
	pop de
	push af
	ld a,(snd_shot_pending)
	or a
	call nz,snd_shoot	; One sound for simultaneous side launches
	pop af
g1_ABRSCN:	; TEST FOR <BREAK> & <CLEAR>
	push af	
	ld a,(03840h)
	cp 006h
	jr z,g1_ABRSC1
	pop af	
	ret	
g1_ABRSC1:	; CLEAR SPRITES
	call g1_CLRSPR
	ld a,0cdh
	ld (l6257h),a
	ld hl,mvs_direct_pixel
	ld (l6257h+1),hl
	ld hl,g1_OLDHSC
	ld de,g1_HISCR
	ld bc,00007h
	ldir
	jp ext_STOP
;== TABLE WITH ALL NECESSARY INFORMATION FOR LANDSHAPE ==
; Level-one landscape is stored with immutable high-RAM assets.
g1_CARSCB:	; SCB FOR PLAYER'S SHIP
	defb	1,4	; Alteration table, kind of sub-sprite
	defw	16030	; Screen location
	defb	1	; Movement table
	defb	0,0	; Movement index, alteration index
	defb	64,30	; X, Y coordinates
g1_SMTFIX:	; FIXED SMT
;-- TABLE 1 --
	defb	5
	defw	0,0,0,0,0,0,0
	defb	0
;-- TABLE 2 --
	defb	3,3,3,1,1,1
	defw	0,0,0,0,0
;-- TABLE 3 --
	defb	3,3,3,3,1,1,1,1
	defw	0,0,0,0
;-- TABLE 4 --
	defb	2,0
	defw	0,0,0,0,0,0,0
;-- TABLE 5 --
	defb	3,3,1,2,2,1,1,0
	defw	0,0,0,0
;-- TABLE 6 --
	defb	1,2,3,2
	defw	0,0,0,0,0,0
g1_ASTFIX:	; FIXED AST
	defb	3,4,0,0
	defw	0
	defb	7,8,9,10
	defw	0
	defb	7,10
	defw	0,0
	defb	21,22
	defw	0,0
	defb	23,24
	defw	0,0
	defb	25,26
	defw	0,0
g1_ASTFIX_REINIT:
	defb	17,18,19,20
	defw	0
g1_SCORE:
; Score display work area (GAME1/ASM: SCORE DEFS 64).
	defs	64,0
g1_SCRE1:	; SCORE PLAYER 1
	defm	'0000000'
g1_SCRE2:	; SCORE PLAYER 2
	defm	'0000000'
g1_HISCR:	; HIGH-SCORE
	defm	'0023500'
g1_OLDHSC:	; OLD HIGH-SCORE
	defm	'0000000'
g1_S20:	; TABLES FOR ADDING SCORES
	defm	'0000020'
	defm	'0000050'
	defm	'0000100'
	defm	'0000750'
	defm	'0001500'
g1_NUMPLY:	; NUMBER OF PLAYERS
	defb	000H
g1_CRNPLY:	; CURRENT PLAYER PLAYING
	defb	000H
g1_PLDME1:	; DIMENSION OF PLAYER 1
	defb	000H
g1_PLDME2:	; DIMENSION OF PLAYER 2
	defb	000H
g1_NUMSH1:	; NUMBER OF SHIPS PLY1
	defb	000H
g1_NUMSH2:	; NUMBER OF SHIPS PLY2
	defb	000H
;== CLEAR ALL POINTERS FOR SPRITES ==
g1_CLRSPR:	; CLEAR SCB
	ld hl,mvs_SCB
	ld de,mvs_SCB+1
	ld bc,0010dh
	ld (hl),000h
	ldir
	ld hl,mvs_SMT
	ld de,mvs_SMT+1
	ld bc,0009fh
	ld (hl),000h
	ldir
	ld hl,mvs_AST
	ld de,mvs_AST+1
	ld bc,0003bh
	ld (hl),000h
	ldir
	ret	
;== EXTENTION FOR SET ROUTINE ==
g1_BUFSET:
	or 03ch
	ld d,a	
	ex de,hl	
	ld de,0980h
	add hl,de	
	ex de,hl	
	jp g1_bufset_done
g1_bufset_done:
	ret	
;== SET FRAME WHERE 'HL' POINTS TO ==
g1_SETFRM:
	ld (hl),0bfh
	ld de,0003fh
	ld b,00ch
g1_SETFR1:
	add hl,de	
	ld (hl),0bfh
	inc hl	
	ld (hl),0bfh
	djnz g1_SETFR1
	ld (hl),0bfh
	inc hl	
	ld b,03eh
g1_SETFR2:
	ld (hl),0b0h
	inc hl	
	djnz g1_SETFR2
	ld (hl),0bfh
	ret	
;== LOAD TEXT WITHOUT CLEAR ==
g1_LDTWC:
	push hl	
	push de	
	push bc	
	push af	
	jp mvs_LDTXT_CONT
;== CLEAR BUFFER ==
g1_CLRBUF:
	ld hl,ext_BUFFE
	ld de,04501h
	ld bc,0053fh
	ld (hl),080h
	ldir
	ret	
;== COPY BUFFER TO SCREEN ==
g1_BFSCR:
	ld hl,g2_BUFF1
	ld de,03c40h
	ld bc,003c0h
	ldir
	ret	
g1_FLASH0:
	push hl	
	push bc	
	push af	
	ld hl,03c40h
	ld bc,003c0h
g1_FL1:
	ld a,(hl)	
	cp 080h
	jr c,g1_FL2
	xor 03fh
	ld (hl),a	
g1_FL2:
	inc hl	
	dec bc	
	ld a,b	
	or c	
	jr nz,g1_FL1
	pop af	
	pop bc	
	pop hl	
	ret	
;== ADD SOMETHING TO OLD SCORE ==
; Routine relocated to immutable high RAM.
;== FLASH SCORE ==
g1_FLSHSC:
	push hl	
	push de	
	push bc	
	push af	
	ld a,(g1_FLSBF1)
	dec a	
	ld (g1_FLSBF1),a
	jp nz,g1_FLSSTP
	ld a,(g1_FLSBF2)
	or a	
	jr z,g1_SETSCR
	xor a	
	ld (g1_FLSBF2),a
	ld a,002h
	ld (g1_FLSBF1),a
	ld a,(g1_CRNPLY)
	dec a	
	jr nz,g1_RESPL2
	ld hl,g1_SCORE
	ld b,007h
g1_FLS1:
	ld a,(hl)	
	cp 02ah
	jr z,g1_RESHS
	ld (hl),020h
	inc hl	
	djnz g1_FLS1
	jr g1_RESHS
g1_RESPL2:	; RESET SCORE PLAYER 2
	ld hl,g1_SCORE+63
	ld b,007h
g1_FLS2:
	ld a,(hl)	
	cp 02ah
	jr z,g1_RESHS
	ld (hl),020h
	dec hl	
	djnz g1_FLS2
g1_RESHS:	; RESET HIGH-SCORE
	ld a,(g1_FLSHS)
	or a	
	jp z,g1_FLSSTP
	ld hl,g1_SCORE+29
	ld de,g1_SCORE+30
	ld (hl),020h
	ld bc,00006h
	ldir
	jp g1_FLSSTP
g1_SETSCR:	; SET SCORE
	inc a	
	ld (g1_FLSBF2),a
	ld a,004h
	ld (g1_FLSBF1),a
	ld a,(g1_CRNPLY)
	dec a	
	jr nz,g1_SETPL2
g1_SETPL1:	; SET SCORE PLAYER 1
	ld hl,g1_SCORE
	ld de,g1_SCORE+1
	ld bc,0000fh
	ld (hl),020h
	ldir
	ld hl,g1_SCRE1
	ld b,007h
g1_FLS3:
	ld a,(hl)	
	cp 030h
	jr nz,g1_FLS4
	inc hl	
	djnz g1_FLS3
	dec hl	
	ld b,001h
g1_FLS4:
	ld de,g1_SCORE
g1_FLS5:
	ld a,(hl)	
	ld (de),a	
	inc hl	
	inc de	
	djnz g1_FLS5
	inc de	
	ld a,(g1_NUMSH1)
	or a	
	jr z,g1_SETHS
	ld b,a	
	ld a,02ah
g1_FLS6:
	ld (de),a	
	inc de	
	djnz g1_FLS6
	jr g1_SETHS
g1_SETPL2:	; SET SCORE PLAYER 2
	ld hl,g1_SCORE+47
	ld de,g1_SCORE+48
	ld bc,0000fh
	ld (hl),020h
	ldir
	ld hl,g1_SCRE2
	ld b,007h
g1_FLS7:
	ld a,(hl)	
	cp 030h
	jr nz,g1_FLS8
	inc hl	
	djnz g1_FLS7
	dec hl	
	ld b,001h
g1_FLS8:
	ld hl,g1_SCRE2+6
	ld de,g1_SCORE+63
g1_FLS9:
	ld a,(hl)	
	ld (de),a	
	dec hl	
	dec de	
	djnz g1_FLS9
	dec de	
	ld a,(g1_NUMSH2)
	or a	
	jr z,g1_SETHS
	ld b,a	
	ld a,02ah
g1_FLS10:
	ld (de),a	
	dec de	
	djnz g1_FLS10
g1_SETHS:	; SET HIGH-SCORE
	ld a,(g1_FLSHS)
	or a	
	jr z,g1_FLSSTP
	ld hl,g1_HISCR
	ld b,007h
g1_SETH1:	; FIND FIRST DIGIT <> 0
	ld a,(hl)	
	cp 030h
	jr nz,g1_SETH2
	inc hl	
	djnz g1_SETH1
	dec hl	
	ld b,001h
g1_SETH2:	; TRANSFER SCORE
	ld de,g1_SCORE+29
g1_SETH3:
	ld a,(hl)	
	ld (de),a	
	inc hl	
	inc de	
	djnz g1_SETH3
g1_FLSSTP:	; COPY SCORE TO SCREEN
	ld hl,g1_SCORE
g1_FLSSP1:
	ld de,03c00h
	ld bc,00040h
	ldir
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
g1_FLSBF1:	; COUNTDOWN FOR FLASH
	defb	000H
g1_FLSBF2:	; FLAG FOR SET OR RESET SCORE
	defb	000H
g1_FLSHS:	; FLAG FOR FLASH HIGH-SCORE
	defb	000H
;== SET ALL REQIRED SCORES ==
g1_INISCR:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,g1_SCORE
	ld de,g1_SCORE+1
	ld (hl),020h
	ld bc,0003fh
	ldir
	ld hl,ext_BUFFE
	ld (g1_FLSSP1+1),hl
	ld a,001h
	ld (g1_FLSHS),a
	ld hl,g1_INISC1
	push hl	
	push hl	
	push de	
	push bc	
	push af	
	jp g1_SETPL1
g1_INISC1:	; TWO PLAYERS?
	ld a,(g1_NUMPLY)
	dec a	
	jr z,g1_INISC2
	ld hl,g1_INISC2
	push hl	
	push hl	
	push de	
	push bc	
	push af	
	jp g1_SETPL2
g1_INISC2:	; RESET POINTER
	ld hl,03c00h
	ld (g1_FLSSP1+1),hl
	ld a,(g1_CRNPLY)
	dec a	
	ld de,g1_HISCR
	ld hl,g1_SCRE1
	jr z,g1_INISC3
	ld hl,g1_SCRE2
g1_INISC3:
	call g1_CMPSCR
	xor 001h
	ld (g1_FLSHS),a
	xor a	
	ld (g1_FLSBF2),a
	ld a,004h
	ld (g1_FLSBF1),a
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;== RESET ALL BOMBS ==
g1_RESBMB:
	push hl	
	push af	
	ld hl,(g1_BMBLEF)
	ld a,h	
	or l	
	jr z,g1_RESB1
	call mvs_RESET
	dec h	
	call mvs_RESET
g1_RESB1:
	ld hl,(g1_BMBRIG)
	ld a,h	
	or l	
	jr z,g1_RESB2
	call mvs_RESET
	inc h	
	call mvs_RESET
g1_RESB2:
	ld hl,(g1_BMBUP)
	ld a,h	
	or l	
	jr z,g1_RESB3
	call mvs_RESET
	dec hl	
	call mvs_RESET
g1_RESB3:
	pop af	
	pop hl	
	ret	
;== MOVE ALL BOMBS ==
g1_MOVBMB:
	push hl	
	push af	
	ld hl,(g1_BMBLEF)
	ld a,h	
	or l	
	jr z,g1_MOVB1
	ld a,(g1_BMBLEF+1)
	dec a	
	dec a	
	dec a	
	ld (g1_BMBLEF+1),a
g1_MOVB1:
	ld hl,(g1_BMBRIG)
	ld a,h	
	or l	
	jr z,g1_MOVB2
	ld a,(g1_BMBRIG+1)
	inc a	
	inc a	
	inc a	
	ld (g1_BMBRIG+1),a
g1_MOVB2:
	ld hl,(g1_BMBUP)
	ld a,h	
	or l	
	jr z,g1_MOVB4
	ld a,(g1_BMBUP)
	or a	
	jr z,g1_MOVB3
	dec a	
	jr z,g1_MOVB3
	dec a	
	ld (g1_BMBUP),a
	jr nz,g1_MOVB4
g1_MOVB3:	; RESET BOMB UP
	ld hl,00000h
	ld (g1_BMBUP),hl
g1_MOVB4:
	pop af	
	pop hl	
	ret	
g1_BMBLEF:	; LEFT BOMB
	defw	0
g1_BMBRIG:	; RIGHT BOMB
	defw	0
g1_BMBUP:	; FORWARD BOMB
	defw	0
;== MOVE SCREEN ==
g1_MOVSCR:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,g1_MOV
	push hl	
	push hl	
	push de	
	push bc	
	push af	
	ld hl,mvs_ERSSP
	ld (mvs_ERSAS2+1),hl
	ld b,01dh
	ld hl,mvs_SCB+9
	jp mvs_SETAS1
g1_MOV:
	ld b,01dh
	ld hl,mvs_SCB+00ah
	ld de,mvs_SCB+011h
g1_ERSHIT:	; RESET ALL DESTROYED SHIPS
	push bc	
	ld a,(de)
	inc a	
	jr nz,g1_ERSHT1
	ld (hl),000h
g1_ERSHT1:	; NEXT SCB
	ld bc,0009h
	add hl,bc	
	ex de,hl	
	add hl,bc	
	ex de,hl	
	pop bc	
	djnz g1_ERSHIT
	call g1_RESBMB
	call g1_DOWN
	call g1_FLSHSC
	call g1_MOVBMB
	ld hl,(g1_BMBLEF)
	ld a,h	
	or l	
	jr z,g1_BR
	call mvs_POINT
	jr z,g1_BL1
	ld hl,00000h
	ld (g1_BMBLEF),hl
	jr g1_BR
g1_BL1:
	call mvs_SET
	dec h	
	call mvs_POINT
	call z,mvs_SET
	jr z,g1_BL2
	inc h	
	call mvs_RESET
	ld hl,00000h
	ld (g1_BMBLEF),hl
	jr g1_BR
g1_BL2:
	dec h	
	call mvs_POINT
	jr z,g1_BR
	inc h	
	call mvs_RESET
	inc h	
	call mvs_RESET
	ld hl,00000h
	ld (g1_BMBLEF),hl
g1_BR:
	ld hl,(g1_BMBRIG)
	ld a,h	
	or l	
	jr z,g1_BU
	call mvs_POINT
	jr z,g1_BR1
	ld hl,00000h
	ld (g1_BMBRIG),hl
	jr g1_BU
g1_BR1:
	call mvs_SET
	inc h	
	call mvs_POINT
	call z,mvs_SET
	jr z,g1_BR2
	dec h	
	call mvs_RESET
	ld hl,00000h
	ld (g1_BMBRIG),hl
	jr g1_BU
g1_BR2:
	inc h	
	call mvs_POINT
	jr z,g1_BU
	dec h	
	call mvs_RESET
	dec h	
	call mvs_RESET
	ld hl,00000h
	ld (g1_BMBRIG),hl
g1_BU:
	ld hl,(g1_BMBUP)
	ld a,h	
	or l	
	jr z,g1_MOV0
	call mvs_POINT
	jr z,g1_BU1
	ld hl,00000h
	ld (g1_BMBUP),hl
	jr g1_MOV0
g1_BU1:
	call mvs_SET
	dec hl	
	call mvs_POINT
	jr z,g1_BU2
	inc hl	
	call mvs_RESET
	ld hl,00000h
	ld (g1_BMBUP),hl
	jr g1_MOV0
g1_BU2:
	call mvs_SET
	inc hl	
	inc hl	
	call mvs_POINT
	jr z,g1_MOV0
	dec hl	
	call mvs_RESET
	dec hl	
	call mvs_RESET
	ld hl,00000h
	ld (g1_BMBUP),hl
g1_MOV0:	; TIME TO ALTER SPRITES?
	ld a,(g1_MVBF3)
	dec a	
	ld (g1_MVBF3),a
	jr nz,g1_MOV1
	ld a,002h
	ld (g1_MVBF3),a
	call mvs_ALTSP
g1_MOV1:	; MOVE ALL SPRITES
	call mvs_MOVASP
	ld a,(g1_MVBF1)
	dec a	
	ld (g1_MVBF1),a
	jr nz,g1_STDEL
	ld a,006h
	ld (g1_MVBF1),a
	ld hl,mvs_SCB+00ah
	ld de,mvs_SCB+011h
	ld b,01dh
g1_MVS:	; RESET SPRITES GOING OUT OF SCREEN
	push bc	
	ld a,(de)
	cp 031h
	jr c,g1_MVS0
	cp 064h
	jr nc,g1_MVS0
	ld (hl),000h
g1_MVS0:	; NEXT SCB
	ld bc,0009h
	add hl,bc	
	ex de,hl	
	add hl,bc	
	ex de,hl	
	pop bc	
	djnz g1_MVS
	ld hl,(g1_MVBF2)
	ld de,ext_BUFFE
g1_MVS1:
	ld a,(hl)
	or a	
	jr z,g1_STOP
	dec a	
	jr z,g1_DLY
	dec a	
	jr z,g1_LIN
	dec a	
	jr z,g1_INISPR
	dec a	
	jr z,g1_BORD
g1_STOP:	; FINISHED
	inc hl	
	ld (g1_MVBF2),hl
g1_STOP1:
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
g1_STDEL:	; STOP WITH A DELAY
	ld hl,0046h
	call mvs_DELAY
	jr g1_STOP1
g1_DLY:
	inc hl	
	jr g1_MVS1
g1_BORD:	; DRAW BORDER AT SIDES OF BUFFER
	ld a,0bfh
	ld e,000h
	ld (de),a
	ld e,03fh
	ld (de),a
	inc de	
	ld (de),a
	ld e,07fh
	ld (de),a
	inc hl	
	jr g1_MVS1
g1_LIN:	; DRAW LINE
	inc hl	
	ld e,(hl)
	inc hl	
	ld b,(hl)
	inc hl	
	ld a,(hl)
	inc hl	
g1_LIN1:	; DRAW LINE
	ld (de),a
	inc de	
	djnz g1_LIN1
	jr g1_MVS1
g1_INISPR:
	push hl	
	push de	
	ld hl,mvs_SCB+00ah
	ld de,0009h
	ld b,01dh
g1_INI1:
	ld a,(hl)
	or a	
	jr z,g1_INI2
	add hl,de	
	djnz g1_INI1
g1_INI2:	; SETUP SCB
	dec hl	
	push hl	
	pop bc	
	pop de	
	pop hl	
	inc hl	
	ld a,(hl)
	ld (bc),a
	inc bc	
	ld a,001h
	ld (bc),a
	inc bc	
	inc hl	
	ld a,(hl)
	ld (bc),a
	inc hl	
	inc bc	
	ld a,d	
	ld (bc),a
	inc bc	
	ld a,(hl)
	ld (bc),a
	xor a	
	inc bc	
	ld (bc),a
	inc bc	
	ld (bc),a
	inc bc	
	ld (bc),a
	inc bc	
	ld (bc),a
	inc hl	
	jp g1_MVS1
g1_MVBF1:	; STATUS OF LAND
	defb	000H
g1_MVBF2:	; POINTER TO LAND
	defw	0
g1_MVBF3:	; POINTER FOR ASTSP
	defb	000H
;** SHIFT SCREEN ONE DOWN **
g1_DOWN:
	ld a,(snd_voice_active)
	or a
	jp z,g1_down_quiet ; @snd_quiet: this renderer cannot start a voice
	ld hl,ext_BUFFE+0400h
	ld de,ext_BUFFE+03c0h
	ld b,010h
g1_D1:
	push bc	
	ld b,040h
g1_D2:
	ld a,(de)
	srl a	
	srl a	
	srl a	
	srl a	
	and 003h
	or 080h
	ld c,a	
	ld a,(hl)
	sla a	
	sla a	
	and 03ch
	or c	
	ld (hl),a
	inc de	
	inc hl	
	djnz g1_D2
	xor a	
	ld bc,0080h
	sbc hl,bc
	ex de,hl	
	sbc hl,bc
	ex de,hl	
	pop bc	
	djnz g1_D1
	ld hl,ext_BUFFE
	ld b,040h
g1_D3:
	ld a,(hl)
	sla a	
	sla a	
	and 03ch
	or 080h
	ld (hl),a
	inc hl	
	djnz g1_D3
	ret	
;======================================
;= PLAY GAME FOR CURRENT PLAYER UNTIL =
;= ONE SHIP IS DESTROYED, OR PLAYER   =
;= REACHED END.			      =
;======================================
g2_DIMEN2:
	ld (snd_saved_iy),iy
	call sub_81f6h
	call snd_async_stop
	ld iy,(snd_saved_iy)
	call g2_RESBB1
	ld a,0cdh
	ld (l6257h),a
	ld hl,mvs_direct_pixel
	ld (l6257h+1),hl
	ret	
sub_81f6h:
	ld hl,g1_TEXT2
	call mvs_LDTXT
	ld hl,g1_TEXT0
	call g1_LDTWC
	ld a,(g1_CRNPLY)
	add a,030h
	ld (045e3h),a
	call mvs_COPBUF
	ld hl,00000h
	ld b,002h
g2_DIME1:	; DELAY FOR INSTRUCTIONS
	call g1_ABRSCN
	ld a,(03840h)
	dec a	
	jr z,g2_DIME2
	dec hl	
	ld a,h	
	or l	
	jr nz,g2_DIME1
	djnz g2_DIME1
g2_DIME2:	; SETUP BUFFER
	ld a,080h
	call mvs_CPYBUF
	ld hl,04880h
	ld b,040h
g2_DIME3:
	ld (hl),0b0h
	inc hl	
	djnz g2_DIME3
	call g1_INISCR
	call mvs_COPBUF
	ld hl,ext_BUFFE
	ld de,04501h
	ld bc,007ffh
	ld (hl),080h
	ldir
	ld a,0cdh
	ld (l6257h),a
	ld hl,g2_BUFSET
	ld (l6257h+1),hl
	ld hl,00000h
	ld (g2_BMB1),hl
	ld (g2_BMB2),hl
	ld (g2_BMB3),hl
	ld (g2_FLGB1),hl
	ld (g2_FLGB2),hl
	call g1_CLRSPR
	ld hl,g2_PLNSCB
	ld de,mvs_SCB
	ld bc,00009h
	ldir
	ld hl,g2_ASTFIX
	ld de,mvs_AST
	ld bc,0002ah
	ldir
	ld hl,g2_SMTFIX
	ld de,mvs_SMT
	ld bc,00060h
	ldir
	ld hl,g2_LAND
	ld (g2_MOVBF1),hl
	ld hl,03c40h
	ld de,g2_BUFF1
	ld bc,003c0h
	ldir
g2_LOOP:	; FLASH SCORE
	call g1_FLSHSC
	call g2_MOVSCR
	call g2_MOVBMB
	call g2_SETBB1
	call g2_RESBB1
	ld hl,00000h
	ld a,(g2_FLGB1)
	or a	
	jr z,g2_RSB2
	dec a	
	ld (g2_FLGB1),a
	jr nz,g2_RSB2
	ld (g2_BMB1),hl
g2_RSB2:	; RESET BOMB2?
	ld a,(g2_FLGB2)
	or a	
	jr z,g2_RSB3
	dec a	
	ld (g2_FLGB2),a
	jr nz,g2_RSB3
	ld (g2_BMB2),hl
g2_RSB3:	; RESET BOMB3?
	ld a,(g2_FLGB3)
	or a	
	jr z,g2_RSB
	dec a	
	ld (g2_FLGB3),a
	jr nz,g2_RSB
	ld (g2_BMB3),hl
g2_RSB:	; CLEAR BUFF2
	ld hl,g2_BUFF2
	ld de,04941h
	ld bc,003bfh
	ld (hl),080h
	ldir
	call g2_SETBB2
	call mvs_MOVASP
	call mvs_MOVASP
	ld hl,mvs_SCB+10
	ld de,mvs_SCB+16
	ld b,01dh
g2_RESS1:	; SPRITE OUT OF SCREEN?
	ld a,(de)	
	cp 005h
	jr c,g2_RESS2
	dec hl	
	ld a,(hl)	
	inc hl	
	cp 007h
	jr nz,g2_RESS3
	dec de	
	ld a,(de)	
	inc de	
	cp 003h
	jr nz,g2_RESS3
g2_RESS2:
	ld (hl),000h
g2_RESS3:
	push bc	
	ld bc,00009h
	add hl,bc	
	ex de,hl	
	add hl,bc	
	ex de,hl	
	pop bc	
	djnz g2_RESS1
	ld hl,mvs_SCB+16
	ld de,mvs_SCB+10
	ld b,01dh
g2_SETRIG:
	ld a,(de)	
	or a	
	jr z,g2_SETR1
	ld a,(hl)	
	cp 06eh
	jr c,g2_SETR1
	push hl	
	dec hl	
	dec hl	
	dec hl	
	dec hl	
	dec hl	
	dec hl	
	dec hl	
	call g2_SETSPR
	pop hl	
g2_SETR1:
	push bc	
	ld bc,00009h
	add hl,bc	
	ex de,hl	
	add hl,bc	
	ex de,hl	
	pop bc	
	djnz g2_SETRIG
	ld hl,04971h
	ld de,g2_BUFF3
	ld b,00fh
g2_COPRIG:
	push bc	
	ld bc,0000fh
	ldir
	ld bc,00031h
	add hl,bc	
	pop bc	
	djnz g2_COPRIG
	ld hl,g2_BUFF2
	ld de,04941h
	ld bc,003bfh
	ld (hl),080h
	ldir
	call g2_SETBB2
	ld hl,mvs_SCB+16
	ld de,mvs_SCB+10
	ld b,01dh
g2_SETLEF:
	ld a,(de)	
	or a	
	jr z,g2_SETL1
	ld a,(hl)	
	cp 082h
	jr nc,g2_SETL1
	push hl	
	dec hl	
	dec hl	
	dec hl	
	dec hl	
	dec hl	
	dec hl	
	dec hl	
	call g2_SETSPR
	pop hl	
g2_SETL1:
	push bc	
	ld bc,00009h
	add hl,bc	
	ex de,hl	
	add hl,bc	
	ex de,hl	
	pop bc	
	djnz g2_SETLEF
	ld hl,04971h
	ld de,g2_BUFF3
	ld b,00fh
g2_COPBF2:
	push bc	
	ld bc,0000fh
	ex de,hl	
	ldir
	ex de,hl	
	ld bc,00031h
	add hl,bc	
	pop bc	
	djnz g2_COPBF2
	ld hl,g2_BUFF2
	ld de,g2_BUFF1
	ld bc,03c40h
	exx	
	ld bc,003c0h
g2_COPSCR:
	call mvs_merge_buffers
	call mvs_ALTSP
	call g2_KEYMOV
	ld a,(mvs_SCB+001h)
	ld b,a	
	ld a,(mvs_SCB+006h)
	or a	
	ld a,005h
	jr z,g2_SHIP1
	inc a	
g2_SHIP1:	; FIND SUB-SPRITE
	call mvs_FNDSPR
	ld de,(mvs_SCB+002h)
	call mvs_SETSSP
	ld a,(mvs_SETBUF)
	ld (g1_DESTRY),a
	or a	
	ret nz	
	ld hl,(g2_MOVBF1)
	ld a,(hl)
	ld (g1_DESTRY),a
	or a	
	ret z	
	jp g2_LOOP
;== SET SPRITE WHERE HL POINTS TO ==
g2_SETSPR:
	push hl	
	push de	
	push bc	
	push af	
	push hl	
	ld b,(hl)	
	inc hl	
	ld a,(hl)	
	or a	
	jr z,g2_SETSP2
	push af	
	inc hl	
	ld e,(hl)	
	inc hl	
	ld d,(hl)	
	inc hl	
	inc hl	
	inc hl	
	ld c,(hl)	
	push de	
	ld de,00006h
	ld hl,mvs_AST-6
g2_SETSP1:	; FIND KIND OF SUB-SPRITE
	add hl,de	
	djnz g2_SETSP1
	add hl,bc	
	ld a,(hl)	
	pop de	
	pop bc	
	call mvs_FNDSPR
	call mvs_SETSSP
	ld a,(mvs_SETBUF)
	or a	
	jr z,g2_SETSP2
	pop ix
	push ix
	ld a,(ix+000h)
	cp 007h
	jr z,g2_SETSP2
	push af	
	call g2_RESBB2
	call mvs_SETSSP
	push hl	
	push de	
	push bc	
	ld hl,(g2_BMB1)
	ld de,g2_FLGB1
	call g2_TSTHIT
	ld hl,(g2_BMB2)
	ld de,g2_FLGB2
	call g2_TSTHIT
	ld hl,(g2_BMB3)
	ld de,g2_FLGB3
	call g2_TSTHIT
	pop bc	
	pop de	
	pop hl	
	call mvs_ERSSP
	call g2_SETBB2
	pop af	
	pop hl	
	push hl	
	ld (hl),007h
	inc hl	
	inc hl	
	inc hl	
	inc hl	
	ld (hl),002h
	inc hl	
	ld (hl),000h
	inc hl	
	ld (hl),000h
	dec a	
	ld b,a	
	ld a,(g1_CRNPLY)
	call g1_ADDSCR
	call snd_hit	; Start persistent hit voice, then continue rendering
g2_SETSP2:
	pop hl	
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;** TEST WHICH BOMB HIT SPRITE **
g2_TSTHIT:
	ld b,00ah
g2_TSTHT1:	; TEST PIXEL
	call mvs_POINT
	jr nz,g2_TSTHT2
	inc h	
	bit 7,h
	ret nz	
	djnz g2_TSTHT1
	ret	
g2_TSTHT2:	; RESET BOMB
	ld a,002h
	ld (de),a	
	ret	
;== FIXED TABLES ==
g2_PLNSCB:	; PLAYER'S PLANE
	defb	1,1	; Alteration table, kind of sub-sprite
	defw	15815	; Screen location
	defb	1	; Movement table
	defb	0,0	; Movement index, alteration index
	defb	18,22	; X, Y coordinates
g2_ASTFIX:	; FIXED AST
	defb	5,6
	defw	0,0
	defb	11,0
	defw	0,0
	defb	12,0
	defw	0,0
	defb	13,0
	defw	0,0
	defb	21,22
	defw	0,0
	defb	25,26
	defw	0,0
	defb	17,18,19,20
	defw	0
g2_SMTFIX:	; FIXED SMT
;-- TABLE 1 --
	defb	5,0
	defw	0,0,0,0,0,0,0
;-- TABLE 2 --
	defb	4,0
	defw	0,0,0,0,0,0,0
;-- TABLE 3 --
	defb	1,4,1,4,7,4,7,4
	defw	0,0,0,0
;-- TABLE 4 --
	defb	1,4,7,4
	defw	0,0,0,0,0,0
;-- TABLE 5 --
	defb	4,4,1,4,4,4,7,4
	defb	7,4,1,4
	defw	0,0
;-- TABLE 6 --
	defb	7,7,7,7,4,4,1,1
	defb	1,1
	defw	0,0,0
;== MOVE PLAYER'S PLANE IF REQUIRED ==
g2_KEYMOV:
	push hl	
	push de	
	push af	
	ld a,(03840h)
	and 07fh
	cp 040h
	jr z,g2_RIG
	cp 020h
	jr z,g2_LEF
	cp 010h
	jr z,g2_DOW
	cp 008h
	jr z,g2_UP
	cp 028h
	jr z,g2_UPLEF
	cp 048h
	jr z,g2_UPRIG
	cp 030h
	jr z,g2_DOWLEF
	cp 050h
	jr z,g2_DOWRIG
	jr g2_KEYMV0
g2_RIG:
	ld a,(mvs_SCB+007h)
	cp 064h
	jr z,g2_KEYMV0
	ld a,001h
	ld d,006h
	call mvs_MOVGR
	call mvs_MOVGR
	jr g2_KEYMV0
g2_LEF:
	ld a,(mvs_SCB+007h)
	cp 004h
	jr z,g2_KEYMV0
	ld a,001h
	ld d,004h
	call mvs_MOVGR
	call mvs_MOVGR
	jr g2_KEYMV0
g2_DOW:
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jr g2_KEYMV0
g2_UP:
	ld a,(mvs_SCB+008h)
	cp 004h
	jr z,g2_KEYMV0
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g2_KEYMV0
g2_UPLEF:
	ld a,(mvs_SCB+008h)
	cp 004h
	jr z,g2_LEF
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g2_LEF
g2_UPRIG:
	ld a,(mvs_SCB+008h)
	cp 004h
	jr z,g2_RIG
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g2_RIG
g2_DOWLEF:
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jr g2_LEF
g2_DOWRIG:
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jr g2_RIG
g2_KEYMV0:	; FIRE MISSILE?
	ld a,(03840h)
	bit 7,a
	jr z,g2_KEYMV4
	ld a,(g2_KEYBUF)
	or a	
	jr nz,g2_KEYMV5
	ld hl,(mvs_SCB+007h)
	ld a,l	
	ld l,h	
	ld h,a	
	inc h	
	inc h	
	dec l	
	dec l	
	dec l	
	ld de,(g2_BMB1)
	ld a,d	
	or e	
	jr nz,g2_KEYMV1
	ld (g2_BMB1),hl
	jr g2_KEYMV3
g2_KEYMV1:	; BOMB2 OCCUPIED?
	ld de,(g2_BMB2)
	ld a,d	
	or e	
	jr nz,g2_KEYMV2
	ld (g2_BMB2),hl
	jr g2_KEYMV3
g2_KEYMV2:	; BOMB3 OCCUPIED?
	ld de,(g2_BMB3)
	ld a,d	
	or e	
	jr nz,g2_KEYMV4
	ld (g2_BMB3),hl
g2_KEYMV3:	; SET FLAG FOR NEW MISSILE
	ld a,001h
	ld (g2_KEYBUF),a
	call snd_shoot	; A missile slot was assigned
	jr g2_KEYMV5
g2_KEYMV4:	; RESET FLAG FOR LAST MISSILE
	xor a	
	ld (g2_KEYBUF),a
g2_KEYMV5:
	pop af	
	pop de	
	pop hl	
	jp g1_ABRSCN
g2_KEYBUF:	; FLAG FOR <SPACE BAR>
	defb	000H
;== SET BOMBS IN BUFF1 ==
g2_SETBB1:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,00980h
	jr g2_SETB11
;== SET BOMBS IN BUFF2 ==
g2_SETBB2:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,00d40h
g2_SETB11:
	ld (g2_BUFOFF),hl
	ld hl,(g2_BMB1)
	ld a,h	
	or l	
	ld hl,g2_BMB1
	call nz,g2_SETBMB
	ld hl,(g2_BMB2)
	ld a,h	
	or l	
	ld hl,g2_BMB2
	call nz,g2_SETBMB
	ld hl,(g2_BMB3)
	ld a,h	
	or l	
	ld hl,g2_BMB3
	call nz,g2_SETBMB
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;== SET BOMB WHERE HL POINTS TO ==
g2_SETBMB:
	push hl	
	ld e,(hl)	
	inc hl	
	ld d,(hl)	
	ex de,hl	
	ld b,00ah
g2_SETB1:
	bit 7,h
	jr nz,g2_SETB3
	call mvs_POINT
	jr nz,g2_SETB5
	call mvs_SET
	inc h	
	djnz g2_SETB1
g2_SETB2:
	pop hl	
	ret	
g2_SETB3:
	ld a,b	
	cp 00ah
	jr nz,g2_SETB2
g2_SETB4:
	pop hl	
	ld (hl),000h
	inc hl	
	ld (hl),000h
	ret	
g2_SETB5:
	jp g2_dirt_hit
g2_dirt_hit:
	xor a	
	ld a,00ah
g2_hit_length:
	sbc a,b	
	jr z,g2_SETB4
	ld b,a	
g2_SETB6:
	dec h	
	call mvs_RESET
	djnz g2_SETB6
	jr g2_SETB4
;== RESET BOMBS IN BUFF1 ==
g2_RESBB1:
	push hl	
	push bc	
	push af	
	ld hl,00980h
	jr g2_RESB11
;== RESET BOMBS IN BUFF2 ==
g2_RESBB2:
	push hl	
	push bc	
	push af	
	ld hl,00d40h
g2_RESB11:
	ld (g2_BUFOFF),hl
	ld hl,(g2_BMB1)
	ld a,h	
	or l	
	call nz,g2_RESBMB
	ld hl,(g2_BMB2)
	ld a,h	
	or l	
	call nz,g2_RESBMB
	ld hl,(g2_BMB3)
	ld a,h	
	or l	
	call nz,g2_RESBMB
	pop af	
	pop bc	
	pop hl	
	ret	
;== RESET BOMB WHERE HL POINTS TO ==
g2_RESBMB:
	ld b,00ah
g2_RESB1:
	bit 7,h
	ret nz	
	call mvs_RESET
	inc h	
	djnz g2_RESB1
	ret	
;== MOVE ALL BOMBS ==
g2_MOVBMB:
	push hl	
	push af	
	ld hl,(g2_BMB1)
	ld a,h	
	or l	
	jr z,g2_MOVB1
	inc h	
	inc h	
	inc h	
	inc h	
	inc h	
	ld (g2_BMB1),hl
g2_MOVB1:
	ld hl,(g2_BMB2)
	ld a,h	
	or l	
	jr z,g2_MOVB2
	inc h	
	inc h	
	inc h	
	inc h	
	inc h	
	ld (g2_BMB2),hl
g2_MOVB2:
	ld hl,(g2_BMB3)
	ld a,h	
	or l	
	jr z,g2_MOVB3
	inc h	
	inc h	
	inc h	
	inc h	
	inc h	
	ld (g2_BMB3),hl
g2_MOVB3:
	pop af	
	pop hl	
	ret	
g2_BMB1:	; COORDINATES FOR BOMB1
	defw	0
g2_BMB2:	; COORDINATES FOR BOMB2
	defw	0
g2_BMB3:	; COORDINATES FOR BOMB3
	defw	0
g2_FLGB1:	; FLAG FOR BOMB1
	defb	000H
g2_FLGB2:	; FLAG FOR BOMB2
	defb	000H
g2_FLGB3:	; FLAG FOR BOMB3
	defb	000H
;== EXTENTION FOR SET ROUTINE ==
g2_BUFSET:
	or 03ch
	ld d,a	
	ex de,hl	
	ld de,(g2_BUFOFF)
	add hl,de	
	ex de,hl	
	ret	
g2_BUFOFF:	; OFFSET FOR COORDINATES
	defw	0
;== BUFFER THAT CONTAINS ALL INFORMATION FOR THE LANDSHAPE ==
g2_LAND:
; GAME2/ASM: DEFS 6272; initialized landscape data from missile.cmd.
	defb	08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H
	defb	08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H
	defb	08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H
	defb	08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H
	defb	08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,0B0H,08FH,098H,08FH,08CH
	defb	08FH,086H,04EH,0A0H,08FH,081H,08EH,086H,08DH,098H,04CH,0A8H,08DH,081H,04BH,0A8H
	defb	08CH,081H,04AH,0A0H,08BH,081H,08AH,086H,089H,09AH,047H,0A8H,088H,09AH,046H,0A0H
	defb	087H,081H,0C4H,002H,002H,045H,0A8H,086H,086H,085H,089H,085H,08CH,085H,0A4H,086H
	defb	089H,046H,0A4H,087H,082H,047H,0A4H,088H,082H,088H,08CH,048H,0A4H,089H,082H,089H
	defb	0A4H,049H,090H,08AH,08AH,04AH,090H,08BH,0AAH,04CH,0A9H,08DH,082H,08DH,0A4H,08DH
	defb	0B0H,08DH,0B0H,08DH,0B0H,042H,0A4H,04DH,090H,08EH,082H,042H,090H,043H,082H,08EH
	defb	083H,043H,089H,08EH,089H,043H,0A4H,08EH,0A4H,043H,090H,044H,08AH,08FH,083H,044H
	defb	090H,045H,0AAH,046H,082H,08FH,083H,046H,0A4H,08FH,083H,0C2H,009H,003H,047H,083H
	defb	08FH,083H,047H,083H,08FH,089H,047H,083H,08FH,08CH,047H,083H,08FH,08CH,047H,083H
	defb	08FH,08CH,047H,083H,08FH,08CH,047H,083H,08FH,08CH,047H,083H,08FH,08CH,047H,083H
	defb	08FH,08CH,047H,083H,08FH,08CH,047H,083H,08FH,08CH,047H,083H,08FH,08CH,047H,083H
	defb	08FH,086H,047H,089H,08FH,083H,047H,0A4H,048H,082H,08FH,083H,048H,0A4H,08FH,083H
	defb	048H,0B0H,04EH,0A0H,08FH,081H,0C4H,00BH,002H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH
	defb	0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH
	defb	0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH
	defb	0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH,0B0H,048H,0B0H,08EH
	defb	09AH,048H,0B0H,08DH,0B0H,048H,0B0H,08DH,0B0H,048H,0B0H,08DH,0B0H,048H,098H,08DH
	defb	098H,048H,086H,08DH,0A4H,047H,0A8H,048H,081H,08DH,0B0H,046H,0A0H,047H,081H,08DH
	defb	0B0H,046H,08CH,04DH,090H,08EH,082H,0C6H,00AH,002H,046H,08CH,08EH,083H,046H,08CH
	defb	08EH,089H,046H,08CH,08EH,0B0H,046H,08CH,08EH,0B0H,046H,08CH,08EH,0B0H,046H,08CH
	defb	08EH,0B0H,046H,08CH,08EH,0B0H,046H,08CH,08EH,0B0H,046H,08CH,08EH,0B0H,046H,08CH
	defb	08EH,0B0H,0C3H,008H,005H,046H,08CH,08EH,0B0H,046H,086H,08EH,0B0H,045H,0A0H,046H
	defb	081H,08EH,09AH,045H,098H,08DH,09AH,045H,086H,04BH,0A0H,08CH,09AH,044H,0A0H,045H
	defb	081H,08BH,08CH,044H,098H,08BH,08CH,042H,0A0H,043H,0AAH,044H
	defb	081H,08BH,08CH,042H,08CH,08BH,08CH,042H,08CH,08BH,086H,042H,08CH,04AH,0A8H,08BH
	defb	081H,042H,08CH,048H,0A0H,049H,0AAH,08AH,081H,042H,08CH,088H,086H,042H,08CH,088H
	defb	083H,042H,08CH,088H,083H,042H,08CH,088H,083H,042H,08CH,088H,083H,0C4H,005H,002H
	defb	042H,08CH,088H,083H,042H,08CH,088H,083H,042H,08CH,088H,083H,042H,08CH,088H,083H
	defb	042H,08CH,088H,083H,042H,08CH,088H,083H,042H,08CH,047H,0A0H,088H,081H,042H,08CH
	defb	087H,098H,042H,08CH,046H,0A0H,087H,081H,042H,08CH,045H,0A0H,086H,09AH,042H,08CH
	defb	085H,0A4H,042H,08CH,045H,090H,086H,082H,042H,08CH,086H,089H,0C6H,003H,002H,042H
	defb	08CH,086H,0A4H,042H,08CH,046H,090H,087H,082H,042H,08CH,087H,089H,042H,08CH,087H
	defb	0A4H,042H,08CH,088H,089H,042H,08CH,088H,08CH,042H,0A4H,088H,08CH,042H,090H,043H
	defb	082H,088H,08CH,043H,0A4H,044H,082H,088H,08CH,044H,0A4H,045H,082H,088H,08CH,045H
	defb	08CH,088H,08CH,045H,08CH,088H,08CH,045H,08CH,088H,08CH,045H,08CH,088H,08CH,045H
	defb	08CH,088H,08CH,045H,08CH,088H,08CH,045H,08CH,088H,08CH,045H,08CH,088H,0A4H,045H
	defb	08CH,048H,090H,089H,082H,045H,08CH,089H,083H,045H,08CH,089H,083H,045H,08CH,089H
	defb	083H,045H,08CH,089H,083H,045H,08CH,089H,083H,045H,08CH,048H,0A8H,089H,081H,045H
	defb	08CH,088H,083H,045H,08CH,088H,083H,045H,08CH,088H,083H,042H,0A8H,043H,0AAH,044H
	defb	0AAH,045H,086H,088H,0A9H,089H,089H,089H,0A4H,08AH,0A9H,08BH,0A9H,0C4H,005H,006H
	defb	08CH,089H,04CH,090H,08DH,082H,08DH,08CH,08DH,08CH,08DH,08CH,08DH,08CH,08DH,08CH
	defb	08DH,08CH,08DH,08CH,08DH,08CH,08DH,08CH,08DH,08CH,08DH,08CH,08DH,0A4H,08DH,09AH
	defb	0C6H,007H,002H,08CH,0B0H,08CH,0B0H,08CH,0B0H,08CH,0B0H,08CH,098H,04BH,0A0H,08CH
	defb	081H,08BH,0B0H,08BH,0B0H,08BH,0B0H,08BH,0B0H,08BH,098H,08BH,083H,08BH,083H,08BH
	defb	083H,0C5H,004H,005H,08BH,083H,08BH,083H,04AH,0A0H,08BH,081H,08AH,08CH,08AH,08CH
	defb	08AH,08CH,08AH,08CH,08AH,08CH,08AH,08CH,08AH,08CH,08AH,08CH,08AH,08CH,0C6H,007H
	defb	005H,08AH,08CH,08AH,08CH,08AH,08CH,08AH,08CH,08AH,08CH,08AH,08CH,08AH,08CH,042H
	defb	0A4H,08AH,0A4H,043H,089H,04AH,090H,08BH,082H,043H,0A4H,044H,082H,08BH,089H,044H
	defb	0A4H,045H,082H,08BH,0A4H,045H,0A4H,08BH,098H,045H,090H,046H,08AH,08BH,0A4H,046H
	defb	0B0H,04BH,090H,08CH,082H,046H,0B0H,08CH,083H,046H,0B0H,08CH,083H,046H,0B0H,08CH
	defb	083H,046H,0B0H,08CH,083H,046H,0B0H,08CH,083H,046H,0B0H,08CH,083H,046H,0B0H,04BH
	defb	0A0H,08CH,081H,046H,0B0H,08BH,0B0H,046H,0B0H,08BH,0B0H,046H,0B0H,08BH,0B0H,046H
	defb	098H,08BH,0B0H,046H,086H,08BH,098H,046H,083H,08BH,08CH,046H,083H,08BH,086H,0C4H
	defb	007H,002H,046H,083H,04AH,0A0H,08BH,081H,046H,083H,08AH,0B0H,046H,083H,08AH,0B0H
	defb	046H,083H,08AH,0B0H,046H,083H,08AH,098H,046H,083H,08AH,083H,046H,083H,049H,0A0H
	defb	08AH,081H,046H,083H,089H,0B0H,045H,0A0H,046H,081H,089H,098H,045H,098H,089H,083H
	defb	045H,086H,089H,083H,045H,083H,048H,0A0H,089H,081H,044H,0A0H,045H,081H,088H,098H
	defb	044H,098H,088H,086H,044H,086H,047H,0A0H,088H,081H,043H,0A0H,044H,081H,087H,098H
	defb	042H,0A8H,043H,09AH,087H,08CH,087H,08CH,087H,08CH,087H,086H,046H,0A0H,087H,081H
	defb	086H,08CH,086H,08CH,046H,0A4H,047H,0AAH,048H,0AAH,049H,0AAH,04AH,0AAH,08BH,082H
	defb	08BH,0A4H,08BH,0B0H,0C6H,004H,002H,08BH,0B0H,08BH,0B0H,08BH,0B0H,08BH,0B0H,08BH
	defb	0B0H,08BH,0B0H,04BH,090H,08CH,0AAH,08DH,083H,04CH,0A0H,08DH,081H,08CH,08CH,08CH
	defb	08CH,08CH,08CH,04CH,0A4H,08DH,082H,04DH,0A4H,08EH,08AH,04EH,090H,08FH,08AH,08FH
	defb	0B0H,04FH,090H,090H,082H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,042H
	defb	0A4H,090H,083H,042H,090H,043H,0AAH,090H,083H,044H,0A9H,090H,083H,0C2H,00AH,006H
	defb	045H,089H,090H,083H,045H,090H,046H,082H,090H,083H,046H,0A9H,090H,083H,047H,0A9H
	defb	090H,083H,048H,0A9H,090H,083H,049H,089H,04FH,0AAH,090H,081H,049H,08CH,08EH,0B0H
	defb	049H,08CH,08EH,0B0H,049H,08CH,04DH,0A0H,08EH,09AH,049H,08CH,08DH,08CH,049H,08CH
	defb	08DH,08CH,049H,08CH,04CH,0A8H,08DH,086H,049H,08CH,08CH,083H,049H,08CH,08CH,083H
	defb	049H,08CH,08CH,083H,049H,08CH,08CH,089H,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH
	defb	049H,086H,08CH,08CH,048H,0A8H,049H,081H,08CH,08CH,047H,0A0H,048H,081H,08CH,0A4H
	defb	047H,086H,08CH,0B0H,047H,083H,08CH,0B0H,0C4H,009H,002H,047H,083H,08CH,0B0H,047H
	defb	083H,08CH,0B0H,047H,083H,08CH,0B0H,047H,083H,08CH,098H,047H,083H,08CH,086H,047H
	defb	083H,08BH,098H,047H,083H,08BH,086H,046H,0A0H,047H,081H,08BH,083H,046H,098H,04AH
	defb	0A0H,08BH,081H,045H,0A0H,046H,081H,049H,0A0H,08AH,086H,045H,08CH,089H,086H,045H
	defb	086H,089H,089H,044H,0A0H,045H,081H,089H,08CH,044H,0B0H,089H,0A4H,044H,090H,045H
	defb	082H,049H,090H,08AH,082H,045H,083H,08AH,089H,045H,083H,08AH,086H,045H,083H,049H
	defb	0A0H,08AH,081H,045H,083H,089H,098H,0C6H,006H,002H,045H,083H,089H,086H,045H,083H
	defb	089H,083H,045H,083H,089H,083H,045H,083H,089H,083H,045H,083H,089H,083H,045H,083H
	defb	089H,083H,045H,083H,089H,083H,045H,083H,089H,083H,045H,083H,089H,083H,045H,083H
	defb	048H,0A0H,089H,081H,045H,083H,088H,086H,045H,083H,047H,0A0H,088H,081H,045H,083H
	defb	087H,08CH,045H,083H,087H,08CH,045H,083H,087H,08CH,045H,083H,087H,08CH,045H,083H
	defb	087H,08CH,044H,0A0H,045H,081H,087H,08CH,044H,0B0H,087H,08CH,044H,0B0H,087H,08CH
	defb	044H,0B0H,087H,08CH,044H,0B0H,087H,0A4H,044H,0B0H,087H,0B0H,044H,0B0H,047H,090H
	defb	088H,082H,044H,098H,088H,083H,044H,086H,088H,089H,043H,0A0H,044H,081H,088H,086H
	defb	043H,098H,087H,0B0H,042H,0A0H,043H,081H,087H,098H,042H,098H,087H,086H,042H,08CH
	defb	046H,0A0H,087H,081H,042H,086H,046H,090H,087H,082H,087H,089H,087H,086H,046H,0A0H
	defb	087H,081H,086H,098H,045H,0A0H,086H,086H,085H,086H,085H,083H,044H,0A0H,085H,081H
	defb	084H,098H,043H,0A0H,084H,081H,083H,08CH,083H,08CH,083H,08CH,083H,0A4H,083H,0B0H
	defb	083H,0B0H,0C4H,002H,002H,083H,0B0H,083H,0B0H,083H,0B0H,083H,0B0H,083H,0B0H,083H
	defb	0B0H,083H,0B0H,083H,0B0H,043H,090H,084H,082H,084H,089H,084H,0A4H,085H,089H,085H
	defb	0A4H,045H,090H,086H,082H,086H,089H,046H,090H,087H,082H,047H,0A4H,088H,082H,088H
	defb	0A4H,042H,0A4H,048H,090H,089H,082H,042H,090H,043H,082H,089H,089H,043H,0A9H,089H
	defb	0A4H,044H,0A9H,049H,090H,08AH,082H,045H,083H,08AH,0A4H,045H,083H,04AH,090H,08BH
	defb	082H,045H,0A9H,08BH,089H,046H,0A9H,047H,082H,08BH,0A4H,047H,0A4H,08CH,089H,047H
	defb	090H,048H,082H,04CH,0A4H,08DH,082H,048H,0A4H,08DH,0A4H,048H,090H,049H,082H,08EH
	defb	089H,049H,0A4H,08EH,0B0H,049H,090H,04AH,082H,08EH,0B0H,04AH,089H,08EH,0B0H,04AH
	defb	0B0H,08EH,0B0H,04AH,098H,08EH,0B0H,04AH,086H,08EH,0B0H,049H,098H,08EH,0B0H,0C6H
	defb	00BH,002H,048H,0A0H,049H,081H,08EH,0B0H,048H,098H,08EH,0B0H,048H,086H,08EH,0B0H
	defb	047H,0A0H,048H,081H,08EH,09AH,046H,0A0H,047H,086H,08DH,09AH,046H,086H,08CH,09AH
	defb	045H,098H,08BH,098H,044H,0A0H,045H,086H,04AH,0A0H,08BH,081H,044H,086H,08AH,098H
	defb	043H,098H,049H,0A0H,08AH,081H,043H,086H,089H,098H,043H,083H,089H,086H,042H,0A0H
	defb	043H,081H,048H,0A0H,089H,081H,042H,08CH,088H,098H,042H,08CH,088H,086H,042H,086H
	defb	047H,0A0H,088H,081H,087H,098H,046H,0A8H,087H,081H,045H,0A0H,086H,081H,085H,086H
	defb	084H,098H,044H,0A4H,045H,0AAH,046H,0AAH,047H,0AAH,048H,0AAH,049H,0AAH,04AH,0AAH
	defb	08BH,0AAH,04BH,0A0H,08CH,081H,08BH,0B0H,08BH,098H,08BH,086H,04AH,0A0H,08BH,081H
	defb	08AH,0B0H,04AH,090H,08BH,082H,08BH,083H,0C3H,003H,005H,08BH,089H,08BH,08CH,04AH
	defb	0A8H,08BH,086H,08AH,083H,08AH,083H,08AH,083H,049H,0A0H,08AH,081H,089H,086H,048H
	defb	0A0H,089H,081H,088H,098H,088H,0A4H,0C4H,005H,003H,048H,090H,089H,082H,089H,083H
	defb	048H,0A0H,089H,081H,088H,0B0H,088H,0B0H,088H,0B0H,088H,0B0H,088H,0B0H,088H,0B0H
	defb	088H,098H,088H,086H,047H,0A0H,088H,081H,087H,098H,087H,08CH,087H,08CH,087H,08CH
	defb	0C5H,004H,005H,087H,08CH,087H,08CH,087H,08CH,087H,08CH,087H,086H,046H,0A0H,087H
	defb	081H,086H,098H,086H,08CH,086H,08CH,086H,08CH,086H,08CH,086H,0A4H,046H,090H,087H
	defb	082H,087H,089H,087H,08CH,087H,08CH,087H,08CH,087H,08CH,087H,0A4H,047H,090H,088H
	defb	082H,088H,089H,088H,08CH,088H,08CH,088H,08CH,088H,08CH,088H,0A4H,048H,090H,089H
	defb	082H,089H,083H,0C6H,005H,004H,089H,083H,089H,083H,089H,083H,089H,083H,048H,0A0H
	defb	089H,081H,088H,0B0H,088H,098H,088H,083H,088H,083H,088H,083H,047H,0A0H,088H,081H
	defb	087H,098H,087H,08CH,087H,08CH,087H,08CH,087H,086H,086H,0B0H,086H,0B0H,086H,0B0H
	defb	045H,0A0H,086H,09AH,085H,08CH,085H,08CH,0C4H,003H,002H,085H,08CH,085H,08CH,045H
	defb	0A4H,086H,0AAH,087H,0A9H,088H,089H,048H,0A4H,089H,082H,089H,08CH,089H,08CH,089H
	defb	0A4H,049H,090H,08AH,082H,042H,0A4H,08AH,083H,043H,089H,08AH,083H,043H,0A4H,08AH
	defb	083H,043H,0B0H,08AH,083H,043H,0B0H,08AH,083H,043H,090H,044H,082H,08AH,083H,044H
	defb	089H,08AH,083H,0C2H,007H,003H,044H,08CH,08AH,083H,044H,0A4H,08AH,089H,044H,0B0H
	defb	08AH,0A4H,044H,0B0H,04AH,090H,08BH,082H,044H,090H,045H,082H,08BH,08CH,045H,089H
	defb	08BH,08CH,045H,08CH,08BH,08CH,045H,0A4H,08BH,08CH,045H,0B0H,08BH,08CH,045H,090H
	defb	046H,082H,08BH,08CH,046H,089H,08BH,08CH,046H,08CH,08BH,08CH,046H,08CH,08BH,08CH
	defb	046H,086H,08BH,08CH,045H,0A0H,046H,081H,08BH,08CH,045H,0B0H,08BH,08CH,045H,098H
	defb	08BH,086H,045H,0A4H,04AH,0A0H,08BH,081H,045H,098H,08AH,086H,045H,086H,049H,0A8H
	defb	08AH,081H,044H,0A0H,045H,081H,048H,0A0H,089H,081H,044H,090H,045H,082H,088H,08CH
	defb	044H,0A0H,045H,081H,088H,0A4H,044H,098H,089H,083H,0C4H,006H,002H,044H,086H,048H
	defb	0A0H,089H,081H,044H,089H,048H,090H,089H,082H,044H,0A4H,089H,089H,044H,090H,045H
	defb	082H,089H,098H,045H,083H,089H,086H,044H,0A0H,045H,081H,089H,089H,044H,098H,089H
	defb	0A4H,044H,086H,089H,09AH,044H,089H,088H,09AH,044H,08CH,047H,090H,088H,082H,044H
	defb	086H,088H,086H,043H,0A0H,044H,081H,088H,089H,043H,098H,088H,08CH,043H,0A4H,088H
	defb	086H,043H,090H,044H,082H,088H,083H,044H,089H,047H,0A0H,088H,081H,044H,086H,087H
	defb	098H,044H,089H,087H,086H,043H,0A0H,044H,086H,087H,089H,043H,08CH,087H,08CH,043H
	defb	08CH,087H,08CH,043H,0A4H,087H,08CH,043H,090H,044H,082H,087H,0A4H,044H,089H,047H
	defb	090H,088H,082H,044H,0A4H,088H,0A4H,044H,090H,045H,082H,088H,098H,045H,089H,088H
	defb	0A4H,045H,086H,048H,090H,089H,082H,044H,0A0H,045H,081H,089H,089H,044H,090H,045H
	defb	082H,089H,0A4H,045H,0A9H,049H,090H,08AH,082H,046H,089H,049H,0A0H,08AH,081H,046H
	defb	0A4H,049H,090H,08AH,082H,046H,098H,08AH,089H,046H,086H,08AH,08CH,045H,0A0H,046H
	defb	081H,08AH,086H,045H,090H,046H,082H,049H,0A0H,08AH,081H,046H,083H,089H,098H,046H
	defb	083H,089H,086H,045H,0A0H,046H,081H,048H,0A0H,089H,081H,045H,098H,088H,098H,045H
	defb	086H,088H,0A4H,045H,083H,088H,0B0H,045H,083H,088H,098H,044H,0A0H,045H,081H,088H
	defb	0A4H,044H,098H,048H,090H,089H,082H,044H,086H,089H,083H,0C6H,006H,002H,043H,0A0H
	defb	044H,081H,089H,083H,043H,098H,089H,083H,043H,086H,048H,0A0H,089H,081H,043H,089H
	defb	088H,098H,043H,0A4H,088H,086H,043H,090H,044H,082H,088H,089H,044H,089H,088H,08CH
	defb	044H,0A4H,088H,086H,044H,0A0H,045H,081H,088H,089H,044H,0B0H,088H,086H,044H,0B0H
	defb	088H,089H,044H,0B0H,088H,086H,044H,098H,088H,083H,044H,086H,047H,0A0H,088H,081H
	defb	043H,0A0H,044H,081H,087H,098H,043H,0B0H,087H,086H,043H,090H,044H,082H,087H,089H
	defb	044H,083H,087H,0A4H,044H,089H,087H,098H,044H,08CH,087H,0A4H,044H,086H,087H,098H
	defb	044H,083H,087H,0A4H,044H,089H,047H,090H,088H,082H,044H,086H,088H,0A4H,044H,083H
	defb	088H,0B0H,0C4H,006H,002H,044H,083H,048H,090H,089H,082H,044H,089H,049H,0A9H,04AH
	defb	0AAH,04BH,0AAH,04CH,0AAH,04DH,0AAH,08EH,0AAH,044H,0A4H,08FH,083H,044H,090H,045H
	defb	082H,08FH,089H,045H,089H,08FH,08CH,045H,0A4H,08FH,0A4H,045H,090H,046H,082H,08FH
	defb	0B0H,046H,089H,04FH,090H,090H,082H,046H,08CH,090H,083H,046H,0A4H,047H,08AH,090H
	defb	083H,047H,090H,048H,0AAH,049H,0AAH,04AH,0AAH,04BH,0AAH,090H,083H,04CH,083H,04FH
	defb	0A0H,090H,081H,04CH,083H,08FH,0B0H,04CH,083H,08FH,0B0H,04CH,083H,08FH,098H,04CH
	defb	083H,08FH,08CH,04CH,083H,08FH,086H,04CH,083H,08FH,083H,04CH,083H,08FH,083H,04CH
	defb	083H,08FH,083H,046H,0A0H,047H,0AAH,048H,0AAH,049H,0AAH,04AH,0AAH,04BH,0AAH,04CH
	defb	081H,08FH,083H,046H,0A4H,04EH,0A0H,08FH,081H,046H,0B0H,08EH,0B0H,046H,098H,08EH
	defb	0B0H,046H,086H,08EH,0B0H,045H,0A0H,046H,081H,08EH,0B0H,045H,0B0H,08EH,098H,045H
	defb	0B0H,08EH,086H,045H,098H,08DH,098H,045H,086H,08DH,08CH,044H,0A0H,045H,081H,08DH
	defb	086H,044H,0B0H,08DH,083H,0C6H,009H,002H,044H,090H,045H,082H,08DH,083H,044H,0A0H
	defb	045H,081H,08DH,083H,044H,098H,08DH,083H,044H,0A4H,04CH,0A0H,08DH,081H,044H,090H
	defb	045H,082H,08CH,0B0H,045H,089H,08CH,0B0H,045H,08CH,04CH,090H,08DH,082H,045H,086H
	defb	08DH,089H,044H,0A0H,045H,081H,08DH,08CH,044H,090H,045H,082H,08DH,08CH,045H,089H
	defb	08DH,08CH,045H,0A4H,04DH,0A4H,08EH,082H,0C3H,00AH,004H,045H,090H,046H,082H,08EH
	defb	08CH,046H,089H,08EH,0A4H,046H,086H,08EH,0B0H,046H,083H,04EH,090H,08FH,082H,046H
	defb	083H,04EH,0A0H,08FH,081H,045H,0A0H,046H,081H,08EH,0B0H,045H,0B0H,08EH,098H,045H
	defb	098H,04DH,0A0H,08EH,086H,045H,086H,04DH,0A4H,08EH,08AH,045H,083H,08EH,0B0H,044H
	defb	0A0H,045H,081H,08EH,098H,044H,0B0H,04DH,0A8H,08EH,081H,044H,0B0H,08DH,083H,044H
	defb	090H,045H,082H,08DH,083H,045H,089H,08DH,083H,045H,08CH,08DH,083H,045H,086H,04DH
	defb	0A9H,08EH,082H,045H,089H,04EH,0A4H,08FH,082H,045H,0A4H,08FH,08CH,0C4H,008H,005H
	defb	045H,098H,08FH,086H,045H,086H,08FH,083H,045H,083H,08FH,083H,044H,0A0H,045H,081H
	defb	08FH,083H,044H,098H,04EH,0AAH,08FH,081H,044H,08CH,08DH,0B0H,044H,086H,08DH,0B0H
	defb	044H,089H,08DH,0B0H,044H,086H,04DH,090H,08EH,0AAH,043H,0A0H,044H,081H,08FH,089H
	defb	043H,098H,08FH,0A4H,043H,086H,08FH,0B0H,042H,0A0H,043H,081H,08FH,0B0H,042H,090H
	defb	043H,082H,08FH,0B0H,043H,083H,08FH,098H,043H,089H,08FH,08CH,0C5H,008H,005H,043H
	defb	086H,08FH,086H,042H,0A0H,043H,081H,08FH,083H,042H,090H,043H,082H,08FH,083H,042H
	defb	0A0H,043H,081H,08FH,083H,042H,090H,043H,082H,04BH,0A8H,04CH,0AAH,04DH,0AAH,04EH
	defb	0AAH,08FH,081H,043H,089H,08BH,083H,043H,0A4H,08BH,083H,043H,0B0H,08BH,083H,043H
	defb	090H,044H,082H,08BH,089H,044H,0A9H,08BH,0A4H,045H,0A9H,08BH,0B0H,046H,089H,04BH
	defb	090H,08CH,0AAH,046H,090H,047H,08AH,04DH,0A9H,08EH,082H,047H,0B0H,08EH,08CH,047H
	defb	0B0H,08EH,08CH,047H,090H,048H,08AH,08EH,08CH,048H,090H,049H,08AH,08EH,0A4H,049H
	defb	090H,04AH,082H,08EH,0B0H,04AH,089H,08EH,098H,04AH,0A4H,08EH,08CH,04AH,0B0H,08EH
	defb	086H,04AH,0B0H,04DH,0A0H,08EH,081H,04AH,0B0H,04DH,090H,08EH,082H,04AH,0B0H,08EH
	defb	083H,04AH,090H,04BH,082H,08EH,083H,04BH,089H,08EH,083H,04BH,08CH,08EH,089H,04BH
	defb	08CH,08EH,0A4H,04BH,08CH,08EH,0B0H,04BH,08CH,08EH,098H,04BH,086H,08EH,08CH,04AH
	defb	0A0H,04BH,081H,08EH,086H,04AH,086H,08EH,083H,049H,0A0H,04AH,081H,04DH,0A0H,08EH
	defb	081H,049H,098H,08DH,0B0H,045H,0AAH,046H,0AAH,047H,0AAH,048H,0AAH,049H,081H,08DH
	defb	0B0H,0C4H,00BH,002H,044H,098H,08DH,0B0H,044H,0A4H,08DH,0B0H,044H,098H,08DH,098H
	defb	044H,08CH,08DH,086H,044H,08CH,04CH,0A0H,08DH,081H,044H,086H,04BH,0A0H,08CH,086H
	defb	043H,0A0H,044H,081H,08BH,08CH,043H,098H,08BH,08CH,042H,0A0H,043H,086H,08BH,086H
	defb	042H,08CH,04AH,0A0H,08BH,081H,042H,08CH,047H,0A8H,048H,0AAH,049H,0AAH,08AH,09AH
	defb	0C6H,004H,002H,042H,0A4H,087H,083H,042H,0B0H,046H,0A0H,087H,081H,042H,090H,043H
	defb	082H,086H,098H,043H,083H,086H,086H,043H,089H,086H,089H,043H,08CH,086H,08CH,043H
	defb	086H,086H,08CH,043H,083H,086H,0A4H,043H,089H,046H,090H,087H,082H,043H,0A4H,087H
	defb	089H,043H,0B0H,087H,08CH,043H,090H,044H,082H,087H,0A4H,044H,083H,047H,090H,088H
	defb	082H,044H,089H,088H,083H,044H,08CH,088H,083H,044H,08CH,088H,083H,044H,0A4H,088H
	defb	083H,045H,089H,088H,083H,045H,08CH,088H,083H,045H,086H,088H,083H,044H,0A0H,045H
	defb	081H,088H,083H,044H,098H,088H,089H,044H,086H,088H,0A4H,0C4H,006H,002H,044H,089H
	defb	048H,090H,089H,082H,044H,0A4H,048H,0A0H,089H,081H,044H,098H,088H,0B0H,044H,08CH
	defb	048H,090H,089H,082H,044H,0A4H,048H,0A0H,089H,081H,044H,090H,045H,082H,048H,090H
	defb	089H,082H,045H,089H,089H,083H,045H,090H
	defb	046H,082H,089H,083H,046H,089H,089H,089H,046H,0A4H,089H,0A4H,046H,098H,08AH,089H
	defb	046H,086H,08AH,08CH,046H,089H,08AH,0A4H,046H,08CH,04AH,090H,08BH,082H,046H,0A4H
	defb	08BH,083H,046H,090H,047H,082H,08BH,089H,047H,089H,08BH,0A4H,047H,08CH,04BH,090H
	defb	08CH,082H,047H,0A4H,048H,082H,08CH,089H,048H,08CH,04CH,090H,08DH,082H,048H,0A4H
	defb	08DH,08CH,048H,090H,049H,082H,08DH,0A4H,049H,083H,08DH,0B0H,049H,083H,04DH,090H
	defb	08EH,082H,048H,0A0H,049H,081H,08EH,0A4H,048H,0B0H,08EH,0B0H,0C6H,00BH,003H,048H
	defb	090H,049H,082H,04EH,090H,08FH,082H,049H,083H,08FH,089H,048H,0A0H,049H,081H,08FH
	defb	08CH,048H,098H,08FH,086H,048H,0A4H,08FH,083H,048H,090H,049H,082H,04EH,0A0H,08FH
	defb	081H,049H,083H,08EH,098H,049H,089H,08EH,08CH,049H,0A4H,08EH,0A4H,049H,090H,04AH
	defb	082H,04EH,090H,08FH,082H,04AH,089H,08FH,083H,04AH,0A4H,08FH,083H,04AH,0B0H,08FH
	defb	083H,04AH,098H,08FH,0A9H,04AH,086H,090H,083H,04AH,083H,090H,083H,04AH,083H,090H
	defb	083H,049H,0A0H,04AH,081H,04FH,0A0H,090H,081H,049H,098H,08FH,0B0H,049H,08CH,08FH
	defb	098H,0C2H,00CH,004H,049H,086H,08FH,08CH,049H,089H,08FH,0A4H,049H,086H,04FH,090H
	defb	090H,082H,048H,0A0H,049H,081H,090H,083H,048H,098H,04FH,0A0H,090H,081H,048H,08CH
	defb	08FH,098H,048H,0A4H,08FH,08CH,048H,0B0H,08FH,08CH,048H,098H,08FH,08CH,048H,086H
	defb	08FH,08CH,048H,083H,08FH,086H,047H,0A0H,048H,081H,08FH,083H,047H,098H,08FH,083H
	defb	047H,086H,04EH,0A0H,08FH,081H,047H,083H,08EH,098H,047H,083H,08EH,086H,047H,083H
	defb	04DH,0A0H,08EH,081H,046H,0A0H,047H,081H,08DH,098H,046H,098H,04CH,0A0H,08DH,081H
	defb	046H,08CH,08CH,086H,046H,086H,08BH,098H,0C4H,008H,002H,045H,0AAH,046H,081H,08BH
	defb	086H,044H,0B0H,08AH,098H,044H,098H,08AH,086H,044H,0A4H,08AH,083H,044H,090H,045H
	defb	082H,08AH,083H,045H,089H,049H,0A8H,08AH,081H,045H,08CH,048H,0A0H,089H,081H,045H
	defb	086H,088H,0B0H,044H,0A0H,045H,081H,088H,0B0H,044H,0B0H,088H,098H,044H,098H,088H
	defb	08CH,044H,08CH,088H,0A4H,044H,08CH,088H,098H,044H,0A4H,088H,08CH,044H,090H,045H
	defb	082H,088H,08CH,045H,089H,088H,08CH,045H,0A4H,088H,08CH,045H,0B0H,088H,08CH,045H
	defb	098H,048H,0A4H,049H,0AAH,04AH,0AAH,04BH,0AAH,08CH,08AH,045H,08CH,04CH,090H,08DH
	defb	082H,045H,086H,08DH,089H,044H,0A0H,045H,081H,08DH,0A4H,044H,098H,04DH,090H,08EH
	defb	082H,044H,0A4H,08EH,089H,044H,090H,045H,08AH,08EH,0B0H,045H,090H,046H,082H,08EH
	defb	0B0H,046H,083H,08EH,0B0H,046H,0A9H,08EH,0B0H,047H,089H,08EH,0B0H,047H,0A4H,048H
	defb	0AAH,049H,0AAH,04AH,0AAH,04EH,090H,08FH,082H,04BH,083H,08FH,083H,0C6H,00CH,002H
	defb	04BH,083H,08FH,089H,04BH,083H,08FH,0A4H,04BH,083H,08FH,098H,04BH,083H,08FH,086H
	defb	04AH,0A0H,04BH,081H,08FH,083H,04AH,098H,04EH,0A0H,08FH,081H,04AH,086H,08EH,08CH
	defb	04AH,083H,08EH,08CH,049H,0A0H,04AH,081H,08EH,08CH,049H,098H,08EH,08CH,049H,086H
	defb	08EH,086H,048H,0A0H,049H,081H,04DH,0A0H,08EH,081H,048H,0B0H,08DH,0B0H,048H,0B0H
	defb	08DH,09AH,046H,0AAH,047H,0AAH,048H,09AH,08CH,098H,045H,098H,04BH,0A0H,08CH,081H
	defb	045H,086H,08BH,098H,044H,0A0H,045H,081H,08BH,08CH,044H,098H,08BH,08CH,0C4H,009H
	defb	002H,044H,0A4H,08BH,08CH,044H,0B0H,08BH,08CH,044H,090H,045H,082H,08BH,08CH,044H
	defb	0A0H,045H,081H,08BH,08CH,044H,090H,045H,082H,08BH,08CH,045H,089H,049H,0AAH,04AH
	defb	0AAH,08BH,086H,045H,0A4H,088H,0B0H,045H,0A0H,046H,081H,088H,0B0H,045H,098H,088H
	defb	0B0H,044H,0A0H,045H,086H,088H,098H,044H,086H,088H,08CH,043H,098H,088H,086H,043H
	defb	0A4H,088H,089H,043H,090H,044H,082H,088H,08CH,044H,089H,088H,0A4H,044H,08CH,048H
	defb	090H,089H,082H,044H,086H,089H,083H,0C3H,006H,004H,044H,083H,089H,083H,044H,083H
	defb	089H,089H,044H,089H,089H,08CH,044H,08CH,089H,0A4H,044H,08CH,089H,098H,044H,08CH
	defb	089H,086H,044H,0A4H,089H,083H,044H,0B0H,089H,089H,044H,090H,045H,082H,089H,08CH
	defb	045H,089H,089H,08CH,045H,08CH,089H,086H,045H,0A4H,089H,083H,045H,0B0H,089H,083H
	defb	045H,0B0H,049H,0A9H,04AH,0AAH,04BH,0AAH,04CH,0AAH,08DH,082H,045H,090H,046H,082H
	defb	08DH,08CH,046H,083H,08DH,08CH,046H,089H,08DH,0A4H,046H,0A4H,04DH,090H,08EH,08AH
	defb	046H,0B0H,04EH,090H,08FH,082H,046H,0B0H,08FH,089H,046H,090H,047H,082H,08FH,0A4H
	defb	047H,083H,04FH,0A0H,090H,081H,047H,0A9H,048H,0AAH,049H,0AAH,04AH,0AAH,04BH,0AAH
	defb	08FH,098H,04CH,083H,08FH,08CH,04CH,083H,08FH,086H,04CH,083H,08FH,083H,04CH,083H
	defb	08FH,089H,04BH,0A0H,04CH,081H,08FH,0A4H,04BH,098H,08FH,098H,04BH,086H,08FH,086H
	defb	04AH,0A8H,04BH,081H,08EH,098H,049H,0A8H,04AH,081H,08EH,08CH,048H,0A0H,049H,081H
	defb	08EH,086H,047H,0A0H,048H,086H,08EH,083H,047H,086H,08EH,083H,046H,0A8H,047H,081H
	defb	08EH,083H,045H,0A0H,046H,081H,04DH,0A0H,08EH,081H,045H,0B0H,08DH,098H,045H,0B0H
	defb	08DH,086H,045H,098H,04CH,0A0H,08DH,081H,045H,086H,08CH,098H,045H,083H,08CH,086H
	defb	045H,083H,04BH,0AAH,08CH,081H,045H,089H,08AH,09AH,045H,08CH,089H,098H,045H,08CH
	defb	089H,086H,045H,086H,048H,0A0H,089H,081H,045H,083H,088H,098H,044H,0A0H,045H,081H
	defb	088H,086H,044H,0B0H,047H,0A0H,088H,081H,044H,098H,087H,098H,044H,086H,087H,08CH
	defb	044H,083H,087H,08CH,043H,0A0H,044H,081H,087H,0A4H,043H,090H,044H,082H,047H,090H
	defb	088H,082H,044H,089H,047H,0A0H,088H,081H,044H,08CH,087H,098H,044H,0A4H,087H,0A4H
	defb	044H,0B0H,047H,090H,088H,082H,044H,090H,045H,082H,088H,083H,045H,083H,088H,083H
	defb	045H,089H,088H,083H,045H,08CH,088H,089H,045H,0A4H,088H,0A4H,045H,0B0H,048H,090H
	defb	089H,082H,045H,0B0H,089H,089H,045H,090H,046H,082H,089H,08CH,046H,089H,089H,08CH
	defb	046H,0A4H,089H,0A4H,046H,098H,049H,090H,08AH,082H,046H,086H,08AH,083H,046H,083H
	defb	049H,0A0H,08AH,081H,046H,089H,089H,0B0H,046H,08CH,089H,0B0H,046H,0A4H,089H,0B0H
	defb	046H,090H,047H,082H,089H,0B0H,046H,0A0H,047H,081H,089H,0B0H,046H,0B0H,049H,090H
	defb	08AH,082H,046H,098H,08AH,089H,046H,08CH,08AH,0A4H,046H,086H,04AH,090H,08BH,082H
	defb	045H,0A0H,046H,081H,08BH,089H,0C4H,008H,005H,045H,098H,08BH,0A4H,045H,086H,04BH
	defb	090H,08CH,082H,045H,083H,08CH,089H,045H,089H,04CH,0A4H,08DH,08AH,045H,0A4H,08DH
	defb	0B0H,045H,090H,046H,082H,08DH,0B0H,046H,083H,08DH,0B0H,046H,089H,04DH,090H,08EH
	defb	082H,046H,0A4H,08EH,089H,046H,090H,047H,082H,08EH,08CH,047H,083H,08EH,0A4H,047H
	defb	089H,08EH,0B0H,047H,08CH,04EH,090H,08FH,082H,047H,0A4H,08FH,089H,047H,0B0H,08FH
	defb	08CH,047H,0B0H,08FH,08CH,0C5H,00AH,003H,047H,098H,08FH,08CH,047H,08CH,08FH,086H
	defb	047H,08CH,08FH,083H,047H,08CH,04EH,0A0H,08FH,081H,047H,086H,04EH,090H,08FH,082H
	defb	046H,0A0H,047H,081H,08FH,083H,046H,0B0H,08FH,089H,046H,090H,047H,082H,08FH,0A4H
	defb	047H,083H,04FH,090H,090H,082H,047H,089H,090H,083H,047H,0A4H,090H,083H,046H,0AAH
	defb	047H,09AH,090H,083H,045H,0B0H,090H,083H,045H,0B0H,090H,083H,045H,0B0H,090H,083H
	defb	045H,0B0H,090H,083H,0C4H,009H,002H,045H,0B0H,04FH,0A0H,090H,081H,045H,0B0H,04FH
	defb	090H,090H,082H,045H,0B0H,04FH,0A0H,090H,081H,045H,0B0H,08FH,098H,045H,0B0H,08FH
	defb	086H,045H,0B0H,08FH,083H,045H,0B0H,08FH,083H,045H,0B0H,08FH,089H,045H,0B0H,08FH
	defb	08CH,045H,0B0H,08FH,0A4H,045H,0B0H,04AH,0A8H,04BH,0AAH,04CH,0AAH,04DH,0AAH,04EH
	defb	0AAH,04FH,0AAH,090H,081H,045H,0B0H,08AH,083H,045H,0B0H,08AH,083H,045H,0B0H,08AH
	defb	083H,045H,0B0H,08AH,083H,045H,0B0H,08AH,083H,045H,0B0H,08AH,083H,045H,0B0H,08AH
	defb	083H,045H,0B0H,08AH,083H,045H,0B0H,08AH,083H,045H,0B0H,08AH,083H,045H,0B0H,08AH
	defb	083H,045H,0B0H,08AH,083H,045H,0B0H,08AH,083H,045H,0B0H,08AH,083H,045H,0B0H,08AH
	defb	083H,045H,0B0H,08AH,083H,0C6H,007H,002H,045H,0B0H,08AH,083H,045H,0B0H,04AH,0A9H
	defb	04BH,0AAH,04CH,0AAH,04DH,0AAH,08EH,0AAH,045H,0B0H,08FH,083H,045H,0B0H,08FH,083H
	defb	045H,0B0H,08FH,083H,045H,0B0H,08FH,083H,045H,0B0H,08FH,083H,045H,0B0H,08FH,083H
	defb	045H,0B0H,08FH,083H,045H,0B0H,08FH,083H,045H,090H,046H,0AAH,047H,0AAH,048H,0AAH
	defb	049H,0AAH,04AH,0AAH,04BH,0AAH,08FH,083H,0C4H,00DH,002H,04CH,083H,08FH,083H,04CH
	defb	083H,08FH,083H,04CH,083H,08FH,083H,04CH,083H,08FH,083H,046H,0A0H,047H,0AAH,048H
	defb	0AAH,049H,0AAH,04AH,0AAH,04BH,0AAH,04CH,081H,08FH,083H,046H,08CH,08FH,083H,046H
	defb	08CH,08FH,083H,046H,08CH,08FH,083H,046H,08CH,08FH,083H,046H,08CH,08FH,083H,046H
	defb	08CH,08FH,083H,046H,08CH,08FH,083H,046H,08CH,08FH,083H,046H,08CH,04AH,0A8H,04BH
	defb	0AAH,04CH,0AAH,04DH,0AAH,04EH,0AAH,08FH,081H,046H,08CH,08AH,083H,0C6H,007H,002H
	defb	046H,08CH,08AH,083H,046H,08CH,08AH,083H,044H,0A0H,045H,0AAH,046H,086H,08AH,083H
	defb	044H,08CH,08AH,083H,044H,08CH,08AH,083H,044H,08CH,08AH,083H,044H,08CH,08AH,083H
	defb	044H,08CH,08AH,083H,044H,08CH,048H,0A0H,049H,0AAH,08AH,081H,044H,08CH,088H,08CH
	defb	044H,08CH,088H,08CH,044H,08CH,088H,08CH,044H,08CH,088H,08CH,044H,08CH,088H,08CH
	defb	044H,08CH,088H,08CH,044H,08CH,088H,08CH,044H,08CH,088H,08CH,044H,08CH,088H,08CH
	defb	044H,08CH,088H,08CH,044H,08CH,048H,0A4H,089H,0AAH,044H,08CH,08AH,083H,044H,08CH
	defb	08AH,083H,044H,08CH,08AH,083H,044H,08CH,08AH,083H,044H,08CH,08AH,083H,0C4H,007H
	defb	002H,044H,0A4H,045H,08AH,08AH,083H,045H,0B0H,08AH,083H,045H,0B0H,04AH,0A9H,04BH
	defb	0AAH,08CH,082H,045H,0B0H,08CH,08CH,045H,0B0H,08CH,08CH,045H,0B0H,08CH,08CH,045H
	defb	0B0H,08CH,08CH,045H,0B0H,08CH,08CH,045H,0B0H,08CH,08CH,045H,0B0H,08CH,08CH,045H
	defb	0B0H,08CH,08CH,045H,090H,046H,0AAH,047H,0AAH,048H,0AAH,049H,082H,08CH,08CH,0C6H
	defb	00AH,002H,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH
	defb	08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,049H,08CH,08CH,08CH,042H,0A0H
	defb	043H,0AAH,044H,0AAH,045H,0AAH,046H,0AAH,047H,0AAH,048H,0AAH,049H,086H,08CH,08CH
	defb	042H,08CH,08CH,08CH,042H,08CH,08CH,08CH,0C4H,00AH,002H,042H,08CH,08CH,08CH,042H
	defb	08CH,08CH,08CH,042H,08CH,08CH,08CH,042H,08CH,08CH,08CH,042H,08CH,08CH,08CH,042H
	defb	08CH,08CH,08CH,042H,08CH,08CH,08CH,042H,08CH,08CH,08CH,042H,08CH,08CH,08CH,042H
	defb	08CH,046H,0AAH,047H,0AAH,048H,0AAH,049H,0AAH,04AH,0AAH,04BH,0AAH,08CH,086H,042H
	defb	08CH,085H,0B0H,042H,08CH,085H,0B0H,042H,08CH,085H,0B0H,042H,08CH,085H,0B0H,042H
	defb	08CH,085H,0B0H,042H,08CH,085H,0B0H,042H,08CH,085H,0B0H,042H,08CH,085H,0B0H,042H
	defb	08CH,085H,0B0H,042H,08CH,085H,0B0H,042H,08CH,045H,090H,046H,0AAH,047H,0AAH,048H
	defb	0AAH,049H,0AAH,04AH,0AAH,08BH,082H,042H,08CH,08BH,08CH,0C6H,003H,002H,042H,08CH
	defb	08BH,08CH,042H,08CH,08BH,08CH,042H,08CH,08BH,08CH,042H,08CH,08BH,08CH,042H,08CH
	defb	08BH,08CH,042H,08CH,08BH,08CH,042H,08CH,08BH,08CH,042H,0A4H,043H,0AAH,044H,0AAH
	defb	045H,0AAH,046H,0AAH,047H,0AAH,048H,082H,08BH,08CH,048H,08CH,08BH,08CH,0C4H,009H
	defb	002H,048H,08CH,08BH,08CH,048H,08CH,08BH,08CH,048H,08CH,08BH,08CH,048H,08CH,08BH
	defb	08CH,048H,08CH,08BH,08CH,048H,08CH,08BH,08CH,048H,08CH,08BH,08CH,048H,08CH,08BH
	defb	08CH,044H,0A0H,045H,0AAH,046H,0AAH,047H,0AAH,048H,086H,08BH,08CH,044H,08CH,08BH
	defb	08CH,044H,08CH,08BH,08CH,044H,08CH,08BH,08CH,044H,08CH,08BH,08CH,044H,08CH,04BH
	defb	0A4H,08CH,08AH,044H,08CH,08CH,0B0H,044H,08CH,08CH,0B0H,044H,08CH,08CH,0B0H,044H
	defb	08CH,08CH,0B0H,044H,08CH,08CH,0B0H,044H,08CH,046H,0A0H,047H,0AAH,048H,0AAH,049H
	defb	0AAH,04AH,0AAH,04BH,0AAH,08CH,09AH,044H,08CH,086H,08CH,044H,08CH,086H,08CH,044H
	defb	08CH,086H,08CH,044H,08CH,086H,08CH,044H,08CH,086H,08CH,044H,08CH,086H,08CH,044H
	defb	08CH,086H,08CH,044H,08CH,086H,08CH,044H,08CH,086H,08CH,044H,08CH,086H,08CH,044H
	defb	08CH,086H,08CH,044H,08CH,086H,08CH,044H,08CH,086H,08CH,044H,08CH,086H,08CH,044H
	defb	08CH,086H,08CH,044H,08CH,086H,08CH,044H,08CH,046H,0A4H,047H,0AAH,048H,0AAH,049H
	defb	0AAH,04AH,0AAH,04BH,0AAH,04CH,0AAH,04DH,0AAH,04EH,0AAH,08FH,0AAH,044H,08CH,090H
	defb	083H,044H,08CH,090H,083H,044H,08CH,090H,083H,044H,08CH,090H,083H,044H,08CH,090H
	defb	083H,044H,08CH,090H,083H,044H,08CH,090H,083H,044H,08CH,090H,083H,044H,08CH,090H
	defb	083H,044H,0A4H,045H,0AAH,046H,0AAH,047H,0AAH,048H,0AAH,049H,0AAH,04AH,0AAH,04BH
	defb	0AAH,04CH,08AH,090H,083H,04CH,0B0H,090H,083H,0C6H,00EH,002H,04CH,0B0H,090H,083H
	defb	04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H
	defb	04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H
	defb	04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H
	defb	04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H
	defb	04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H
	defb	04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H
	defb	04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,04CH,0B0H,090H,083H
	defb	04CH,0B0H,090H,083H,04CH,0B0H,090H,083H,047H,0A0H,048H,0AAH,049H,0AAH,04AH,0AAH
	defb	04BH,0AAH,04CH,09AH,090H,083H,047H,08CH,090H,083H,047H,08CH,090H,083H,047H,08CH
	defb	090H,083H,047H,08CH,090H,083H,047H,08CH,090H,083H,047H,08CH,090H,083H,047H,08CH
	defb	090H,083H,047H,08CH,090H,083H,047H,08CH,090H,083H,047H,08CH,090H,083H,047H,08CH
	defb	090H,083H,047H,08CH,04BH,0A0H,04CH,0AAH,04DH,0AAH,04EH,0AAH,04FH,0AAH,090H,081H
	defb	043H,0AAH,044H,0AAH,045H,0AAH,046H,0AAH,047H,086H,08BH,08CH,042H,0B0H,08BH,08CH
	defb	042H,0B0H,08BH,08CH,0C4H,008H,002H,042H,0B0H,08BH,08CH,042H,0B0H,08BH,08CH,042H
	defb	0B0H,08BH,08CH,042H,0B0H,08BH,08CH,042H,0B0H,08BH,08CH,042H,0B0H,08BH,08CH,042H
	defb	0B0H,08BH,08CH,042H,0B0H,08BH,08CH,042H,0B0H,08BH,08CH,042H,0B0H,08BH,08CH,042H
	defb	0B0H,08BH,08CH,042H,0B0H,045H,0A0H,046H,0AAH,047H,0AAH,048H,0AAH,049H,0AAH,04AH
	defb	0AAH,08BH,086H,042H,0B0H,085H,08CH,042H,0B0H,085H,08CH,042H,0B0H,085H,08CH,042H
	defb	0B0H,085H,08CH,042H,0B0H,085H,08CH,042H,0B0H,085H,08CH,042H,0B0H,085H,08CH,042H
	defb	0B0H,085H,08CH,042H,0B0H,085H,08CH,042H,0B0H,085H,08CH,042H,0B0H,085H,08CH,042H
	defb	0B0H,085H,08CH,042H,0B0H,085H,08CH,042H,0B0H,085H,08CH,042H,0B0H,085H,08CH,042H
	defb	0B0H,045H,0A4H,046H,0AAH,047H,0AAH,048H,0AAH,049H,0AAH,08AH,0AAH,042H,0B0H,08BH
	defb	083H,042H,0B0H,08BH,083H,042H,0B0H,08BH,083H,042H,0B0H,08BH,083H,042H,0B0H,08BH
	defb	083H,042H,0B0H,08BH,083H,042H,0B0H,08BH,083H,042H,0B0H,08BH,083H,042H,0B0H,08BH
	defb	083H,042H,0B0H,08BH,083H,042H,0B0H,08BH,083H,042H,0B0H,08BH,083H,042H,0B0H,08BH
	defb	083H,042H,090H,043H,0AAH,044H,0AAH,045H,0AAH,046H,0AAH,047H,082H,08BH,083H,047H
	defb	08CH,08BH,083H,047H,08CH,08BH,083H,047H,08CH,08BH,083H,047H,08CH,04BH,0A9H,04CH
	defb	0AAH,08DH,082H,047H,08CH,08DH,08CH,047H,08CH,08DH,08CH,0C6H,009H,004H,047H,08CH
	defb	08DH,08CH,047H,08CH,08DH,08CH,047H,08CH,08DH,08CH,047H,08CH,08DH,08CH,042H,0A8H
	defb	043H,0AAH,044H,0AAH,045H,0AAH,046H,0AAH,047H,086H,08DH,08CH,08DH,08CH,08DH,08CH
	defb	04DH,0A4H,04EH,0AAH,08FH,0AAH,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H
	defb	090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H
	defb	090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H
	defb	090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H
	defb	090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H
	defb	090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H
	defb	090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H
	defb	090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,090H,083H
	defb	090H,083H,090H,083H,090H,083H,090H,083H,090H,083H,000H,000H
;== MOVE SCREEN ==
g2_MOVSCR:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,04581h
	ld de,g2_BUFF1
	ld bc,003c0h
	ldir
	ld hl,045bfh
	ld de,00040h
	ld b,00fh
g2_MOVRGS:	; ERASE RIGHT SIDE OF BUFFER
	ld (hl),080h
	add hl,de	
	djnz g2_MOVRGS
	ld hl,(g2_MOVBF1)
g2_MOVLP1:
	ld a,(hl)	
	inc hl	
	ld b,a	
	and 0c0h
	rlca	
	rlca	
	dec a	
	jr z,g2_TOPLND
	dec a	
	jr z,g2_BTMLND
	dec a	
	jr z,g2_SPRITE
	jr g2_MOVLP1
g2_TOPLND:	; SET TOP OF LAND
	call g2_CALPOS
	ld a,(hl)	
	ld (de),a	
	inc hl	
	jr g2_MOVLP1
g2_BTMLND:	; SET BOTTOM OF LAND
	call g2_CALPOS
	ld a,(hl)	
	ld (de),a	
	inc hl	
	ld (g2_MOVBF1),hl
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
g2_CALPOS:	; DE=((BUFFER+63)+(64*B))
	push hl	
	ld a,b	
	and 03fh
	ld b,a	
	ld hl,0453fh
	ld de,00040h
g2_CALPS1:
	add hl,de	
	djnz g2_CALPS1
	ex de,hl	
	pop hl	
	ret	
g2_SPRITE:	; INITIALIZE SPRITE
	push hl	
	push bc	
	ld hl,mvs_SCB+10
	ld de,00009h
	ld b,01dh
g2_FDSPR:	; FIND EMPTY SCB
	ld a,(hl)	
	or a	
	jr z,g2_FOUNDS
	add hl,de	
	djnz g2_FDSPR
g2_FOUNDS:
	pop af	
	and 03fh
	dec hl	
	ld (hl),a	
	inc hl	
	ld (hl),003h
	pop de	
	ld a,(de)	
	ld b,a	
	push de	
	call g2_CALPOS
	ex de,hl	
	ld bc,003c0h
	add hl,bc	
	ex de,hl	
	inc hl	
	ld (hl),e	
	inc hl	
	ld (hl),d	
	inc hl	
	pop de	
	inc de	
	ld a,(de)	
	ld (hl),a	
	inc hl	
	ld (hl),000h
	inc hl	
	ld (hl),000h
	inc hl	
	ld (hl),09dh
	ex de,hl	
	inc hl	
	jr g2_MOVLP1
g2_MOVBF1:	; POINTER TO LAND
	defw	0
;======================================
;= PLAY GAME FOR CURRENT PLAYER UNTIL =
;= ONE SHIP IS DESTROYED, OR PLAYER   =
;= REACHED END.			      =
;======================================
g3_DIMEN3:	; PLAY GAME3
	ld (snd_saved_iy),iy
	call g3_DIME0
	call snd_async_stop
	ld iy,(snd_saved_iy)
	call g3_COPYBF
	call g2_RESBB1
	ld a,0cdh
	ld (l6257h),a
	ld hl,mvs_direct_pixel
	ld (l6257h+1),hl
	ld a,(g1_DESTRY)
	or a	
	call z,g3_GMESTP
	ld hl,g1_ASTFIX_REINIT
	ld de,mvs_AST+36
	ld bc,00006h
	ldir
	ret	
g3_DIME0:	; GIVE INSTRUCTIONS
	ld hl,g1_TEXT3
	call mvs_LDTXT
	ld hl,g1_TEXT0
	call g1_LDTWC
	ld a,(g1_CRNPLY)
	add a,030h
	ld (045e3h),a
	call mvs_COPBUF
	ld hl,00000h
	ld b,002h
g3_DIME1:	; DELAY FOR INSTRUCTIONS
	call g1_ABRSCN
	ld a,(03840h)
	dec a	
	jr z,g3_DIME2
	dec hl	
	ld a,h	
	or l	
	jr nz,g3_DIME1
	djnz g3_DIME1
g3_DIME2:	; CLEAR SPRITE TABLES
	call g1_CLRSPR
	ld hl,g3_MANSCB
	ld de,mvs_SCB
	ld bc,00009h
	ldir
	ld hl,g3_SMTFIX
	ld de,mvs_SMT
	ld bc,0002bh
	ldir
	ld hl,g3_ASTFIX
	ld de,mvs_AST
	ld bc,00018h
	ldir
	ld hl,g3_ASTFX1
	ld de,mvs_AST+36
	ld bc,00005h
	ldir
	ld a,040h
	ld (g3_COUNT),a
	xor a
	ld (g3_spawn_phase),a
	; Seed once per turn; gameplay/sound timing cannot bias later choices.
	ld a,r
	ld h,0a5h
	ld l,a
	ld (g3_robot_rng),hl
	ld hl,0493fh
	ld (g3_POIBF2),hl
	ld hl,04cffh
	ld (g3_POIBF3),hl
	ld a,0cdh
	ld (l6257h),a
	ld hl,g2_BUFSET
	ld (l6257h+1),hl
	ld hl,00000h
	ld (g2_BMB1),hl
	ld (g2_BMB2),hl
	ld (g2_BMB3),hl
	ld (g3_BAL1),hl
	ld (g3_BAL2),hl
	ld (g3_BAL3),hl
	call g1_CLRBUF
	call g1_INISCR
	call mvs_COPBUF
	ld hl,ext_BUFFE
	ld de,04501h
	ld bc,00bbfh
	ld (hl),080h
	ldir
	ld hl,g3_BUFF4
	ld de,g3_BUFF4+1
	ld bc,0077fh
	ld (hl),080h
	ldir
	ld hl,g3_SHAPE1
	ld de,04941h
	call mvs_SETSSP
	ld hl,g3_SHAPE2
	ld de,04da9h
	call mvs_SETSSP
g3_LOOP:	; DELAY FOR BOMBS
	; Retain the original 500/380-count allowance for each empty missile
	; slot, but spend the scrolling copy's time from the same delay budget.
	ld de,0
	ld hl,g2_BMB1
	ld bc,500
	call g3_delay_slots
	ld hl,g3_BAL1
	ld bc,380
	call g3_delay_slots
	ex de,hl
	ld a,(g3_COUNT)
	or a
	jr z,g3_delay_ready
	ld de,1600 ; 41,600 T: landscape shift minus the stationary delay
	sbc hl,de
	jr c,g3_delay_done ; Busy frames may have no spare delay to remove
g3_delay_ready:
	ld a,h
	or l
	call nz,mvs_DELAY ; HL=0 would otherwise wait for 65,536 iterations
g3_delay_done:
	ld hl,mvs_SCB+10
	ld de,mvs_SCB+15
	ld b,01dh
g3_RESS1:
	dec hl	
	ld a,(hl)	
	inc hl	
	cp 007h
	jr nz,g3_RESS2
	ld a,(de)	
	cp 003h
	jr nz,g3_RESS2
	ld (hl),000h
g3_RESS2:	; REPEAT
	push bc	
	ld bc,00009h
	add hl,bc	
	ex de,hl	
	add hl,bc	
	ex de,hl	
	pop bc	
	djnz g3_RESS1
	call g1_FLSHSC
	call mvs_ALTSP
	call mvs_MOVASP
	call g3_KEYMOV
	call g3_MOVLND
	call g3_SETBB4
	call g3_RESBB4
	call g3_SETBB5
	call g3_RESBB5
	call g3_spawn_tick
g3_SETAL4:	; FIND POSSIBLE COORDINATES
	call g3_FNDCOO
	ld a,h	
	or l	
	call nz,g3_INIBMB
	call g3_COPYBF
	call g2_SETBB1
	ld hl,mvs_SCB+9
	ld de,00009h
	ld b,01dh
g3_SHIP1:
	call g3_SETSPR
	add hl,de	
	djnz g3_SHIP1
	call g3_SETBAL
	call g1_BFSCR
	call g3_MOVBAL
	ld a,(mvs_SCB+1)
	ld b,a	
	ld a,(mvs_SCB+6)
	or a	
	ld a,001h
	jr z,g3_SHIP2
	inc a	
g3_SHIP2:
	call mvs_FNDSPR
	ld de,(mvs_SCB+2)
	call mvs_SETSSP
	ld a,(mvs_SETBUF)
	ld (g1_DESTRY),a
	or a	
	ret nz	
	call g2_MOVBMB
	ld a,(g3_COUNT)
	or a	
	jp nz,g3_LOOP
	ld a,(mvs_SCB+10)
	ld (g1_DESTRY),a
	or a	
	jp nz,g3_LOOP
	ret	
;== MOVE BOMBS OF ALIENS ==
g3_MOVBAL:
	push hl	
	push af	
	ld hl,(g3_BAL1)
	ld a,h	
	or l	
	jr z,g3_MOVB1
	dec h	
	dec h	
	dec h	
	ld (g3_BAL1),hl
g3_MOVB1:
	ld hl,(g3_BAL2)
	ld a,h	
	or l	
	jr z,g3_MOVB2
	dec h	
	dec h	
	dec h	
	ld (g3_BAL2),hl
g3_MOVB2:
	ld hl,(g3_BAL3)
	ld a,h	
	or l	
	jr z,g3_MOVB3
	dec h	
	dec h	
	dec h	
	ld (g3_BAL3),hl
g3_MOVB3:
	pop af	
	pop hl	
	ret	
;== SET ALIEN'S BOMBS IN BUFF1 ==
g3_SETBAL:
	push hl	
	push de	
	push af	
	ld hl,00980h
	ld (g2_BUFOFF),hl
	ld hl,(g3_BAL1)
	ld de,g3_BAL1
	ld a,h	
	or l	
	call nz,g3_SETBA1
	ld hl,(g3_BAL2)
	ld de,g3_BAL2
	ld a,h	
	or l	
	call nz,g3_SETBA1
	ld hl,(g3_BAL3)
	ld de,g3_BAL3
	ld a,h	
	or l	
	call nz,g3_SETBA1
	pop af	
	pop de	
	pop hl	
	ret	
g3_SETBA1:
	ld a,h	
	cp 080h
	jr nc,g3_SETBA2
	call mvs_SET
	dec h	
	ld a,h	
	cp 080h
	call c,mvs_SET
	dec h	
	ld a,h	
	cp 080h
	call c,mvs_SET
	ret	
g3_SETBA2:	; RESET BOMB
	xor a	
	ld (de),a	
	inc de	
	ld (de),a	
	ret	
g3_BAL1:	; BOMB ALIEN 1
	defw	0
g3_BAL2:	; BOMB ALIEN 2
	defw	0
g3_BAL3:	; BOMB ALIEN 3
	defw	0
;== INITIALIZE BOMB FOR ALIEN ==
g3_INIBMB:
	push de	
	push af	
	ld de,(g3_BAL1)
	ld a,d	
	or e	
	jr nz,g3_INIB1
	ld (g3_BAL1),hl
	jr g3_INIB3
g3_INIB1:
	ld de,(g3_BAL2)
	ld a,d	
	or e	
	jr nz,g3_INIB2
	ld (g3_BAL2),hl
	jr g3_INIB3
g3_INIB2:
	ld de,(g3_BAL3)
	ld a,d	
	or e	
	jr nz,g3_INIB4
	ld (g3_BAL3),hl
g3_INIB3:
	ld a,009h
	ld (g3_CNTBMB),a
g3_INIB4:
	pop af	
	pop de	
	ret	
;== FIND ALIEN THAT CAN SHOOT A BOMB ==
g3_FNDCOO:
	push de	
	push bc	
	push af	
	ld hl,g3_CNTBMB
	ld a,(hl)	
	or a	
	jr nz,g3_FNDCO9
	ld e,00ah
	ld b,005h
g3_FNDCO1:	; COMPARE COORDINATES
	call g3_FNDCO3
	ld a,006h
	add a,e	
	ld e,a	
	djnz g3_FNDCO1
g3_FNDCO2:	; NO COORDINATE FOUND
	ld hl,00000h
	pop af	
	pop bc	
	pop de	
	ret	
g3_FNDCO3:	; GET COORDINATE FROM PLAYER
	ld a,(mvs_SCB+8)
	dec a	
	dec a	
	ld c,006h
g3_FNDCO4:	; COMPARE
	cp e	
	jr z,g3_FNDCO5
	inc a	
	dec c	
	jr nz,g3_FNDCO4
	ret	
g3_FNDCO5:	; RESET STACK
	pop af	
	ld a,006h
	sub b	
	ld b,a	
	ld hl,mvs_SCB-17
	ld de,00024h
g3_FNDCO6:
	add hl,de	
	djnz g3_FNDCO6
	ld b,004h
	ld de,00009h
g3_FNDCO7:
	ld a,(hl)	
	or a	
	jr nz,g3_FNDCO8
	add hl,de	
	djnz g3_FNDCO7
	jr g3_FNDCO2
g3_FNDCO8:	; GET COORDINATES
	ld e,006h
	add hl,de	
	ld d,(hl)	
	inc hl	
	ld e,(hl)	
	ex de,hl	
	pop af	
	pop bc	
	pop de	
	ret	
g3_FNDCO9:
	dec (hl)	
	jr g3_FNDCO2
g3_CNTBMB:	; COUNTDOWN FOR NEXT BOMB
	defb	000H
;== PLAYER REACHED END OF GAME ==
g3_GMESTP:	; SMALL DELAY
	ld hl,00000h
	call mvs_DELAY
	call mvs_DELAY
	ld b,00dh
g3_GST:
	call g1_FLASH0
	ld hl,02710h
	call mvs_DELAY
	call g1_FLASH0
	ld hl,02710h
	call mvs_DELAY
	djnz g3_GST
	call mvs_DELAY
	ld hl,00000h
	call mvs_DELAY
	ld a,0bfh
	call mvs_CPYBUF
	call mvs_COPBUF
	ld d,07fh
	ld e,02fh
	ld hl,00000h
	ld b,040h
g3_GST1:
	call mvs_RESLIN
	inc h	
	inc h	
	dec d	
	dec d	
	djnz g3_GST1
	ld hl,0002fh
	ld d,07fh
	ld e,000h
	ld b,018h
g3_GST2:
	call mvs_RESLIN
	dec l	
	dec l	
	inc e	
	inc e	
	djnz g3_GST2
	ld hl,g1_TEXT6
	ld de,03dd6h
	ld bc,00015h
	ldir
	ld hl,g3_TEXT8
	ld de,03e16h
	ld bc,00015h
	ldir
	ld hl,00000h
	call mvs_DELAY
	call mvs_DELAY
	jp mvs_DELAY
g3_TEXT8:
	defm	'     YOU did it      '
;== TRY TO SPAWN A ROBOT IN ONE OF THE TWENTY FIELD POSITIONS ==
g3_spawn_tick:
	ld a,(g3_spawn_phase)
	inc a
	and 003h
	ld (g3_spawn_phase),a
	ret nz ; One attempt every four loops, including after scrolling stops
g3_spawn_robot:
g3_SETAL1:
	call g3_robot_random
	and 01fh
	cp 014h
	jr nc,g3_SETAL1 ; Reject 20..31 rather than biasing a modulo reduction
	inc a ; GETPOS and the SCB lookup both require 1..20, never zero
	push af
	ld hl,mvs_SCB+19
	ld de,00009h
g3_SETAL2:
	dec a
	jr z,g3_SETAL3
	add hl,de
	jr g3_SETAL2
g3_SETAL3:
	pop bc
	ld a,(hl)
	or a
	ret nz ; Keep live robots and unfinished explosions intact
	push hl
	call g3_GETPOS
	pop bc
	push hl
	ld h,b
	ld l,c
	pop bc
	dec hl
	ld (hl),004h
	inc hl
	ld (hl),004h
	inc hl
	ld (hl),c
	inc hl
	ld (hl),b
	inc hl
	ld (hl),001h
	inc hl
	ld (hl),000h
	inc hl
	ld (hl),000h
	inc hl
	ld (hl),e
	inc hl
	ld (hl),d
	ret
; Maximal-period 16-bit LFSR, advanced a byte per sample so successive
; positions do not just follow single-bit shifts of the previous choice.
; The high/low XOR is independent of refresh, ROM bytes and sound workload.
g3_robot_random:
	ld hl,(g3_robot_rng)
	ld b,008h
g3_robot_random_bit:
	add hl,hl
	jr nc,g3_robot_random_store
	ld a,l
	xor 02dh
	ld l,a
g3_robot_random_store:
	djnz g3_robot_random_bit
	ld (g3_robot_rng),hl
	ld a,h
	xor l
	ret
g3_spawn_phase:
	defb 0
g3_robot_rng:
	defw 0ace1h
;== CALCULATE POSITION FOR ALIEN ==
g3_GETPOS:	; POINTERS TO FIRST ALIEN
	ld hl,04614h
	ld e,028h
	ld d,008h
g3_GETPS1:	; REPEAT UNTIL B = 0
	dec b	
	ret z	
	call g3_GETPS2
	dec b	
	ret z	
	call g3_GETPS2
	dec b	
	ret z	
	call g3_GETPS2
	dec b	
	ret z	
	ld e,028h
	ld a,006h
	add a,d	
	ld d,a	
	push bc	
	ld bc,00074h
	add hl,bc	
	pop bc	
	jr g3_GETPS1
g3_GETPS2:	; INCREASE POINTERS
	inc hl	
	inc hl	
	inc hl	
	inc hl	
	ld a,008h
	add a,e	
	ld e,a	
	ret	
;== SET SPRITE WHERE HL POINTS TO ==
g3_SETSPR:
	push hl	
	push de	
	push bc	
	push af	
	push hl	
	ld b,(hl)	
	inc hl	
	ld a,(hl)	
	or a	
	jr z,g3_SETSP2
	push af	
	inc hl	
	ld e,(hl)	
	inc hl	
	ld d,(hl)	
	inc hl	
	inc hl	
	inc hl	
	ld c,(hl)	
	push de	
	ld de,00006h
	ld hl,mvs_AST-6
g3_SETSP1:	; FIND KIND OF SUB-SPRITE
	add hl,de	
	djnz g3_SETSP1
	add hl,bc	
	ld a,(hl)	
	pop de	
	pop bc	
	call mvs_FNDSPR
	call mvs_SETSSP
	ld a,(mvs_SETBUF)
	or a	
	jr z,g3_SETSP2
	pop ix
	push ix
	ld a,(ix+000h)
	cp 007h
	jr z,g3_SETSP2
	push af	
	call g2_RESBB1
	call mvs_SETSSP
	push hl	
	push de	
	push bc	
	ld hl,(g2_BMB1)
	ld de,g2_BMB1
	call g3_TSTHIT
	ld hl,(g2_BMB2)
	ld de,g2_BMB2
	call g3_TSTHIT
	ld hl,(g2_BMB3)
	ld de,g2_BMB3
	call g3_TSTHIT
	pop bc	
	pop de	
	pop hl	
	call mvs_ERSSP
	call g2_SETBB1
	pop af	
	pop hl	
	push hl	
	ld (hl),007h
	inc hl	
	inc hl	
	inc hl	
	inc hl	
	ld (hl),001h
	inc hl	
	ld (hl),000h
	inc hl	
	ld (hl),000h
	dec a	
	ld b,a	
	ld a,(g1_CRNPLY)
	call g1_ADDSCR
	call snd_hit	; Confirmed live-enemy collision
g3_SETSP2:
	pop hl	
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;** TEST WHICH BOMB HIT SPRITE **
g3_TSTHIT:
	ld b,00ah
g3_TSTHT1:	; TEST PIXEL
	call mvs_POINT
	jr nz,g3_TSTHT2
	inc h	
	bit 7,h
	ret nz	
	djnz g3_TSTHT1
	ret	
g3_TSTHT2:
	xor a	
	ld (de),a	
	inc de	
	ld (de),a	
	ret	
;== SET BOMBS IN BUFF4 ==
g3_SETBB4:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,g3_BUFF4-15360
	jp g2_SETB11
;== RESET BOMBS IN BUFF4 ==
g3_RESBB4:
	push hl	
	push bc	
	push af	
	ld hl,g3_BUFF4-15360
	jp g2_RESB11
;== SET BOMBS IN BUFF5 ==
g3_SETBB5:
	call g3_SETB5
	push hl	
	push af	
	ld a,0c3h
	ld (g2_SETB5),a
	ld hl,g2_dirt_hit
	ld (g2_SETB5+1),hl
	pop af	
	pop hl	
	ret	
g3_SETB5:
	push hl	
	push de	
	push bc	
	push af	
	ld a,0c3h
	ld (g2_SETB5),a
	ld hl,g3_SETB
	ld (g2_SETB5+1),hl
	ld hl,g3_BUFF5-15360
	jp g2_SETB11
g3_SETB:	; DESTROY SHIELD A LITTLE BIT
	ld b,001h
	ld a,(g1_CRNPLY)
	call g1_ADDSCR
	call mvs_RESET
	xor a	
	ld a,00ah
	; Scoring uses B=1. Resume at the length calculation (10-1), so all
	; nine trailing pixels are erased before the missile slot is released.
	jp g2_hit_length
;== RESET BOMBS IN BUFF5 ==
g3_RESBB5:
	push hl	
	push bc	
	push af	
	ld hl,g3_BUFF5-15360
	jp g2_RESB11
;== ACCUMULATE DELAY FOR THREE BOMB SLOTS ==
; HL addresses three consecutive two-byte bomb slots; BC is their idle
; allowance. Accumulate that allowance in DE without changing the slots.
g3_delay_slots:
	ld a,(hl)
	inc hl
	or (hl)
	inc hl
	jr nz,g3_delay_slot2
	ex de,hl
	add hl,bc
	ex de,hl
g3_delay_slot2:
	ld a,(hl)
	inc hl
	or (hl)
	inc hl
	jr nz,g3_delay_slot3
	ex de,hl
	add hl,bc
	ex de,hl
g3_delay_slot3:
	ld a,(hl)
	inc hl
	or (hl)
	inc hl
	ret nz
	ex de,hl
	add hl,bc
	ex de,hl
	ret
;== MOVE LANDSCAPE ONE POSITION ==
g3_MOVLND:
	push hl	
	push de	
	push bc	
	push af	
	ld hl,00078h
	ld a,(g3_COUNT)
	or a	
	push af	
	call z,mvs_DELAY
	pop af	
	jr z,g3_MOVSTP
	dec a	
	ld (g3_COUNT),a
	ld hl,g3_BUFF4+1
	ld de,g3_BUFF4
	ld bc,00780h
	ldir
	ld hl,(g3_POIBF2)
	inc hl	
	ld (g3_POIBF2),hl
	ld de,g3_BUFF4+63
	ld b,00fh
g3_MOV1:
	ld a,(hl)	
	ld (de),a	
	push bc	
	ld bc,00040h
	add hl,bc	
	ex de,hl	
	add hl,bc	
	ex de,hl	
	pop bc	
	djnz g3_MOV1
	ld hl,(g3_POIBF3)
	inc hl	
	ld (g3_POIBF3),hl
	ld de,g3_BUFF4+1023
	ld b,00fh
g3_MOV2:
	ld a,(hl)	
	ld (de),a	
	push bc	
	ld bc,00040h
	add hl,bc	
	ex de,hl	
	add hl,bc	
	ex de,hl	
	pop bc	
	djnz g3_MOV2
	ld a,(g3_COUNT)
	or a	
	jr nz,g3_MOVSTP
	ld hl,g3_ALNSCB
	ld de,mvs_SCB+9
	ld bc,00009h
	ldir
g3_MOVSTP:
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
;== COPY BUFF4 & BUFF5 TO BUFF1 ==
g3_COPYBF:
	push hl	
	push de	
	push bc	
	push af	
	ld bc,003c0h
	exx	
	ld hl,g3_BUFF4
	ld de,g3_BUFF5
	ld bc,g2_BUFF1
g3_COPY1:
	exx
	call mvs_merge_buffers
	pop af	
	pop bc	
	pop de	
	pop hl	
	ret	
g3_COUNT:	; COUNTDOWN FOR LANDSHAPE
	defb	000H
g3_POIBF2:	; POINTER TO BUFF2
	defw	0
g3_POIBF3:	; POINTER TO BUFF3
	defw	0
;== FIXED TABLES ==
g3_ALNSCB:	; "BIG-ALIEN"'S SCB
	defb	2,6
	defw	g2_BUFF1+241
	defb	2
	defw	0,0
g3_MANSCB:	; PLAYER'S SCB
	defb	1,1	; Alteration table, kind of sub-sprite
	defw	15815	; Screen location
	defb	1	; Movement table
	defb	0,0	; Movement index, alteration index
	defb	18,22	; X, Y coordinates
g3_ASTFIX:	; FIXED AST
	defb	1,0,2,0
	defw	0
	defb	7,8,9,10,10,9,8,7
	defw	0,0
	defb	14,15,16,0
	defw	0
g3_ASTFX1:
	defb	17,18,17,18,0
g3_SMTFIX:	; FIXED SMT
	defb	5,0
	defw	0,0,0,0,0,0,0
	defb	2,2,2,2,2,2,2,2
	defb	2,2,2,2,2,8,8,8
	defb	8,8,8,8,8,8,8,8
	defb	8,8,0
; GAME3/ASM reserves six bytes here; the current image initializes them.
	defb	1,0,2,0,0,0
;** INFORMATION FOR THE LANDSHAPE **
g3_SHAPE1:	; POINTER TO SHAPE1
; GAME3/ASM: DEFS 371, with SHAPE2 at SHAPE1+288; initialized graphics.
	defb	08BH,0B3H,0B3H,0B3H,0B3H,0B3H,0B3H,0B3H,0B3H,0B3H,0B3H,0B3H,083H,083H,083H,083H
	defb	083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H
	defb	083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H
	defb	083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,0ABH,00EH,083H
	defb	083H,083H,083H,083H,083H,083H,083H,083H,083H,08CH,08CH,08CH,08CH,08CH,08CH,08CH
	defb	08CH,08CH,08CH,08CH,08CH,08CH,08CH,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H
	defb	0B0H,0B0H,090H,00DH,0AAH,031H,082H,08BH,08CH,08CH,0ACH,090H,008H,0AAH,036H,08BH
	defb	0ACH,0B0H,090H,005H,0AAH,039H,083H,0ADH,090H,003H,0AAH,03BH,08BH,0B4H,002H,0AAH
	defb	03CH,0AAH,002H,0AAH,03CH,0AAH,002H,0AAH,03BH,0B8H,087H,002H,0AAH,039H,0B0H,09EH
	defb	081H,003H,0AAH,036H,0B8H,08EH,083H,081H,005H,0AAH,031H,0A0H,0B8H,08CH,08CH,08EH
	defb	081H,008H,0AAH,00EH,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H,0B0H,08CH,08CH
	defb	08CH,08CH,08CH,08CH,08CH,08CH,08CH,08CH,08CH,08CH,08CH,08CH,083H,083H,083H,083H
	defb	083H,083H,083H,083H,083H,083H,083H,081H,00DH,0AAH,002H,0A0H,08CH,08CH,08CH,083H
	defb	083H,083H,083H,083H,083H,083H,083H,031H,0AAH,002H,083H,083H,083H,083H,083H,083H
	defb	083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H
	defb	083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H
	defb	083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H,083H
	defb	083H,083H,083H,083H,083H,083H,083H,083H,000H,000H,002H,058H,002H,000H,000H,053H
g3_SHAPE2:	; POINTER TO SHAPE2
	defb	0A0H,0BEH,0BFH,0A9H,081H,03AH,0B8H,0BFH,0BFH,0A9H,081H,095H,039H,0BAH,0AFH,0BFH
	defb	0BFH,0AAH,001H,095H,038H,0BAH,081H,0AAH,0BFH,0BFH,0AAH,001H,095H,036H,0A0H,0BEH
	defb	095H,0A0H,0BEH,0BFH,0BFH,0AAH,001H,095H,036H,082H,0AFH,095H,082H,0AFH,0BFH,0BFH
	defb	0AAH,001H,095H,038H,0ABH,090H,0AAH,0BFH,0BFH,0AAH,001H,095H,039H,0ABH,0BEH,0BFH
	defb	0BFH,0AAH,001H,095H,03AH,08BH,0BFH,0BFH,09AH,090H,095H,03BH,082H,0AFH,0BFH,09AH
	defb	090H,000H,000H
;== MOVE PLAYER IF REQUIRED ==
g3_KEYMOV:
	push hl	
	push de	
	push af	
	ld a,(03840h)
	and 07fh
	cp 040h
	jr z,g3_RIG
	cp 020h
	jr z,g3_LEF
	cp 010h
	jr z,g3_DOW
	cp 008h
	jr z,g3_UP
	cp 028h
	jr z,g3_UPLEF
	cp 048h
	jr z,g3_UPRIG
	cp 030h
	jr z,g3_DOWLEF
	cp 050h
	jr z,g3_DOWRIG
	jp g3_KEYMV1
g3_RIG:
	ld a,(mvs_SCB+7)
	cp 01eh
	jp z,g3_KEYMV0
	ld a,001h
	ld d,006h
	call mvs_MOVGR
	call mvs_MOVGR
	jr g3_KEYMV0
g3_LEF:
	ld a,(mvs_SCB+7)
	cp 004h
	jr z,g3_KEYMV0
	ld a,001h
	ld d,004h
	call mvs_MOVGR
	call mvs_MOVGR
	jr g3_KEYMV0
g3_DOW:
	ld a,(mvs_SCB+8)
	cp 028h
	jr z,g3_KEYMV0
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jr g3_KEYMV0
g3_UP:
	ld a,(mvs_SCB+8)
	cp 005h
	jr z,g3_KEYMV0
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g3_KEYMV0
g3_UPLEF:
	ld a,(mvs_SCB+8)
	cp 005h
	jr z,g3_LEF
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g3_LEF
g3_UPRIG:
	ld a,(mvs_SCB+8)
	cp 005h
	jr z,g3_RIG
	ld a,001h
	ld d,008h
	call mvs_MOVGR
	jr g3_RIG
g3_DOWLEF:
	ld a,(mvs_SCB+8)
	cp 028h
	jr z,g3_LEF
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jr g3_LEF
g3_DOWRIG:
	ld a,(mvs_SCB+8)
	cp 028h
	jr z,g3_RIG
	ld a,001h
	ld d,002h
	call mvs_MOVGR
	jp g3_RIG
g3_KEYMV0:
	ld a,(g3_KEYBLK)
	xor 002h
	ld (mvs_SCB+6),a
	ld (g3_KEYBLK),a
g3_KEYMV1:	; FIRE MISSILE?
	ld a,(03840h)
	bit 7,a
	jr z,g3_KEYMV5
	ld a,(g3_KEYBUF)
	or a	
	jr nz,g3_KEYMV6
	ld hl,(mvs_SCB+7)
	ld a,l	
	ld l,h	
	ld h,a	
	dec l	
	ld de,(g2_BMB1)
	ld a,d	
	or e	
	jr nz,g3_KEYMV2
	ld (g2_BMB1),hl
	jr g3_KEYMV4
g3_KEYMV2:	; BOMB2 OCCUPIED?
	ld de,(g2_BMB2)
	ld a,d	
	or e	
	jr nz,g3_KEYMV3
	ld (g2_BMB2),hl
	jr g3_KEYMV4
g3_KEYMV3:	; BOMB3 OCCUPIED?
	ld de,(g2_BMB3)
	ld a,d	
	or e	
	jr nz,g3_KEYMV5
	ld (g2_BMB3),hl
g3_KEYMV4:	; SET FLAG FOR NEW MISSILE
	ld a,001h
	ld (g3_KEYBUF),a
	call snd_shoot	; A missile slot was assigned
	jr g3_KEYMV6
g3_KEYMV5:	; RESET FLAG FOR LAST MISSILE
	xor a	
	ld (g3_KEYBUF),a
g3_KEYMV6:
	pop af	
	pop de	
	pop hl	
	jp g1_ABRSCN
g3_KEYBUF:	; FLAG FOR <SPACE BAR>
	defb	000H
g3_KEYBLK:	; BLOCK FOR MOVEMENT
	defb	000H
ext_SAVEHS:
	push hl	
	push de	
	push bc	
	push af	
	nop	
	ld l,000h
	ld e,008h
	ld d,002h
	ld bc,mvs_HISCORE_POS
	call ext_WRITE
	or a	
	jr nz,ext_ERR
	ld e,009h
	inc b	
	call ext_WRITE
	or a	
	jr nz,ext_ERR
	pop af	
	pop bc	
	pop de	
	pop hl	
	jp int_SCR1
ext_ERR:
	ld hl,ext_TEXT
	call mvs_LDTXT
	ld hl,0454dh
	push af	
	rlca	
	rlca	
	rlca	
	rlca	
	call ext_PUTNIB
	pop af	
	call ext_PUTNIB
	ld (hl),048h
	call mvs_COPBUF
ext_ERRLOP:
	jr ext_ERRLOP
ext_PUTNIB:
	and 00fh
	cp 00ah
	jr nc,ext_PNAA1
	add a,030h
ext_PNAA2:
	ld (hl),a	
	inc hl	
	ret	
ext_PNAA1:
	add a,037h
	jr ext_PNAA2
ext_TEXT:
	defw	64
	defm	'Disk-error ='
	defb	0
	defw	0
entry_point:
	ld a,(mvs_HISCORE_TAB)
	ld (ext_BUFFER),a
	ld hl,mvs_HISCORE_1
	ld de,ext_BUFFER+1
	ld bc,ext_TRYS
	ldir
	inc hl	
	ld bc,ext_TRYS
	ldir
	ld hl,ext_BUFFER
ext_SETS:
	ld a,(hl)	
	cp 020h
	jr nz,ext_SETS1
	ld (hl),030h
	inc hl	
	jr ext_SETS
ext_SETS1:
	ld hl,ext_BUFFER
	ld de,g1_HISCR
	ld bc,00007h
	ldir
	jp int_SCR1
ext_BUFFER:
	defw	0,0,0
	defb	0
	defb	0,1,0,3,0	; Drive 0
	defb	1,2,0,3,0	; Drive 1
	defb	2,4,0,3,0	; Drive 2
	defb	3,8,0,3,0	; Drive 3
	defw	0
	defw	0
	defb	000H
	defw	0
	defb	03EH,0A9H,018H,002H
ext_WRITE:
	xor a
	ret
; The disabled disk driver used to occupy this space. Scroll playback and
; rendering are assembled here instead; no live disk-write code is removed.
; Every rendering path is independent of pixel values. The waveform compiler
; accounts for the exact path costs, including short tails and phase changes.
snd_scroll_work:
	exx
snd_scroll_kind:
	jp snd_scroll_left_shift
snd_scroll_left_shift:
	ld a,(snd_scroll_chunks)
	dec a
	jp z,snd_scroll_left_shift_tail
	rept 16
	ldi
	endm
	jp snd_scroll_account
snd_scroll_left_shift_tail:
	rept 8
	ldi
	endm
	jp snd_scroll_account
snd_scroll_left_insert:
	ld a,(snd_scroll_chunks)
	dec a
	rept 2
	rept 8
	ldi
	endm
	ld bc,00038h
	add hl,bc
	ex de,hl
	add hl,bc
	ex de,hl
	endm
	jp snd_scroll_account
snd_scroll_down_shift:
	ld a,(snd_scroll_chunks)
	dec a
	rept 16
	ldd
	endm
	jp snd_scroll_account
snd_scroll_down_insert:
	ld a,(snd_scroll_chunks)
	dec a
	rept 16
	ldi
	endm
	jp snd_scroll_account
snd_scroll_account:
	ld (snd_scroll_chunks),a
	or a
	jp nz,snd_scroll_work_done
snd_scroll_boundary:
	jp snd_scroll_left_after_shift
snd_scroll_left_after_shift:
	ld hl,snd_scroll_left_insert
	ld (snd_scroll_kind+1),hl
	ld hl,snd_scroll_left_after_insert
	ld (snd_scroll_boundary+1),hl
	ld hl,(snd_scroll_source)
	ld de,03c38h
	ld a,008h
	ld (snd_scroll_chunks),a
	jp snd_scroll_work_done
snd_scroll_left_after_insert:
	ld hl,(snd_scroll_source)
	ld bc,00008h
	add hl,bc
	ld (snd_scroll_source),hl
	ld hl,snd_scroll_left_shift
	ld (snd_scroll_kind+1),hl
	ld hl,snd_scroll_left_after_shift
	ld (snd_scroll_boundary+1),hl
	ld hl,03c08h
	ld de,03c00h
	ld a,040h
	ld (snd_scroll_chunks),a
	jp snd_scroll_work_done
snd_scroll_down_after_shift:
	ld hl,snd_scroll_down_insert
	ld (snd_scroll_kind+1),hl
	ld hl,snd_scroll_down_after_insert
	ld (snd_scroll_boundary+1),hl
	ld hl,(snd_scroll_source)
	ld bc,00080h
	xor a
	sbc hl,bc
	ld (snd_scroll_source),hl
	ld de,03c00h
	ld a,008h
	ld (snd_scroll_chunks),a
	jp snd_scroll_work_done
snd_scroll_down_after_insert:
	ld hl,snd_scroll_down_shift
	ld (snd_scroll_kind+1),hl
	ld hl,snd_scroll_down_after_shift
	ld (snd_scroll_boundary+1),hl
	ld hl,03f7fh
	ld de,03fffh
	ld a,038h
	ld (snd_scroll_chunks),a
	jp snd_scroll_work_done
snd_scroll_work_done:
	exx
	ret
snd_scroll_source: defw 0
snd_scroll_chunks: defb 0
ext_TTFRM:
	ld hl,(int_POIFRM)
	dec hl	
	ld (int_POIFRM),hl
	ld a,h	
	or l	
	call z,ext_FRAME
	jp int_TTFRM_CONT
ext_FRAME:
	ld hl,00032h
	ld (int_POIFRM),hl
	ld a,(ext_ABL)
	inc a	
	and 003h
	ld (ext_ABL),a
	call ext_AAQ
	call ext_AAW
	call ext_ABA
	call ext_ABH
	ret	
ext_AAQ:
	ld a,(ext_ABL)
	ld hl,03f80h
	ld de,0ffc0h
	ld b,00eh
ext_AAR:
	or a	
	jr z,ext_AAU
	cp 001h
	jr z,ext_AAT
	cp 002h
	jr z,ext_AAS
	ld (hl),083h
	jr ext_AAV
ext_AAS:
	ld (hl),08ch
	jr ext_AAV
ext_AAT:
	ld (hl),0b0h
	jr ext_AAV
ext_AAU:
	ld (hl),080h
ext_AAV:
	inc a	
	and 003h
	add hl,de	
	djnz ext_AAR
	ret	
ext_AAW:
	ld hl,03c00h
	ld a,(ext_ABL)
	ld b,040h
	cp 003h
	jr nz,ext_AAX
	ld (hl),0b0h
	jr ext_AAZ
ext_AAX:
	or a	
	jr nz,ext_AAY
	ld (hl),08ch
	jr ext_AAZ
ext_AAY:
	ld (hl),080h
ext_AAZ:
	inc hl	
	dec a	
	and 003h
	djnz ext_AAX
	ret	
ext_ABA:
	ld a,(ext_ABL)
	or a	
	jr nz,ext_ABB
	ld hl,03c3fh
	ld (hl),0b0h
ext_ABB:
	ld hl,03c7fh
	ld b,00eh
	ld de,00040h
ext_ABC:
	or a	
	jr z,ext_ABF
	cp 001h
	jr z,ext_ABE
	cp 002h
	jr z,ext_ABD
	ld (hl),0b0h
	jr ext_ABG
ext_ABD:
	ld (hl),08ch
	jr ext_ABG
ext_ABE:
	ld (hl),083h
	jr ext_ABG
ext_ABF:
	ld (hl),080h
ext_ABG:
	inc a	
	and 003h
	add hl,de	
	djnz ext_ABC
	ret	
ext_ABH:
	ld a,(ext_ABL)
	inc a	
	and 003h
	ld b,03eh
	ld hl,03fbeh
ext_ABI:
	or a	
	jr nz,ext_ABJ
	ld (hl),0b0h
	jr ext_ABK
ext_ABJ:
	ld (hl),080h
ext_ABK:
	dec hl	
	dec a	
	and 003h
	djnz ext_ABI
	ret	
ext_ABL:
	defb	000H
ext_ZZ1:
	ld hl,ext_FIXSCB
	ld de,mvs_SCB
	ld bc,00012h
	ldir
	ld hl,ext_FIXAST
	ld de,mvs_AST
	ld bc,00009h
	ldir
	ld hl,ext_BUFFE
	ld de,04501h
	ld bc,003ffh
	ld (hl),080h
	ldir
	ld a,009h
	ld (mvs_SMT),a
	ld a,007h
	ld (mvs_SMT+16),a
	xor a	
	ld (mvs_SMT+1),a
	ld (mvs_SMT+17),a
	ld a,01eh
	ld (ext_COUNT),a
	ld a,096h
	ld (ext_COUNT1),a
	ld hl,00000h
	jp g1_KEYSCN_INIT
ext_FIXSCB:
	defb	1,3
	defw	ext_BUFFE+480
	defb	1
	defw	0,0
	defb	2,4
	defw	ext_BUFFE+467
	defb	2
	defw	0,0
ext_FIXAST:
	defb	7,8,9,10
	defw	0
	defb	25,26,0
ext_COUNT:
	defb	000H
ext_COUNT1:
	defb	000H
ext_COUNT2:
	defb	005H
ext_ZZ2:
	ld a,(ext_COUNT1)
	dec a	
	ld (ext_COUNT1),a
	ld a,(03810h)
	jp nz,g1_KEYSCN_LOOP
	ld a,096h
	ld (ext_COUNT1),a
	call mvs_ERSASP
	push hl	
	push bc	
	ld hl,ext_COUNT2
	dec (hl)	
	call z,mvs_ALTSP
	jr nz,ext_LOOP3
	ld (hl),005h
ext_LOOP3:
	call mvs_MOVASP
	call mvs_SETASP
	ld hl,mvs_TEXT7+2
	ld de,0470eh
ext_LOOP1:
	ld a,(hl)	
	or a	
	jr z,ext_LOOP2
	inc hl	
	inc de	
	cp 020h
	jr z,ext_LOOP1
	ld (de),a	
	jr ext_LOOP1
ext_LOOP2:
	ld hl,ext_BUFFE
	ld de,03c00h
	ld bc,00400h
	ldir
	ld hl,ext_COUNT
	dec (hl)	
	pop bc	
	pop hl	
	ld a,(03810h)
	jp nz,g1_KEYSCN_LOOP
	ld a,03ch
	ld (ext_COUNT),a
	ld a,(mvs_SMT)
	cp 009h
	ld a,009h
	ld c,007h
	jr nz,ext_SPR1
	ld a,001h
	ld c,003h
ext_SPR1:
	ld (mvs_SMT),a
	ld a,c	
	ld (mvs_SMT+16),a
	ld a,(03810h)
	jp g1_KEYSCN_LOOP
	call ext_ADD
	jp g1_ABRSCN
ext_ZZ5:
	call ext_ADD
	ld a,(ext_BUFCOM)
	jp g1_KEYMOV_CONT
ext_ADD:
	push bc	
	push af	
	ld a,(ext_COUNT4)
	dec a	
	ld (ext_COUNT4),a
	jr nz,ext_ADD1
	ld a,014h
	ld (ext_COUNT4),a
	ld a,(g1_CRNPLY)
	ld b,001h
	call g1_ADDSCR
ext_ADD1:
	pop af	
	pop bc	
	ret	
ext_COUNT4:
	defb	014H
ext_NEXCOM:
	push af	
	ld a,(ext_ATMFLG)
	or a	
	jr nz,ext_NEXCM2
	ld a,(03840h)
	ld (ext_BUFCOM),a
ext_NEXCM1:
	pop af	
	jp g1_KEYMOV
ext_NEXCM2:
	call ext_GETNEX
	call ext_KEY
	jr ext_NEXCM1
ext_DESTRY:
	ld a,(ext_ATMFLG)
	or a	
	call nz,ext_KEY
	jp mvs_DELAY
ext_KEY:
	ld a,(03801h)
	or a	
	jr nz,ext_KEY1
	ld a,(03802h)
	or a	
	jr nz,ext_KEY1
	ld a,(03804h)
	or a	
	jr nz,ext_KEY1
	ld a,(03808h)
	or a	
	jr nz,ext_KEY1
	ld a,(03810h)
	or a	
	jr nz,ext_KEY1
	ld a,(03820h)
	or a	
	jr nz,ext_KEY1
	ld a,(03840h)
	or a	
	jr nz,ext_KEY1
	ld a,(03880h)
	or a	
	ret z	
ext_KEY1:	; GO TO ABRSCN
	jp g1_ABRSC1
ext_STOP:
	xor a	
	ld (ext_ATMFLG),a
	ld hl,g1_DIME0
	ld (g1_stage_call+1),hl
	jp int_SCR1
ext_GETNEX:
	push hl	
	ld hl,(ext_POIATM)
	ld a,(hl)	
	ld (ext_BUFCOM),a
	inc hl	
	ld (ext_POIATM),hl
	pop hl	
	ret	
ext_POIATM:
	defw	0
ext_ATMFLG:
	defb	000H
ext_BUFCOM:
	defb	000H
ext_SETATM:
	ld a,001h
	ld (ext_ATMFLG),a
	ld hl,ext_INIATM
	ld (g1_stage_call+1),hl
	ld a,002h
	jp g1_KEYSCN_LOOP
ext_GMEOVR:
	ld a,(ext_ATMFLG)
	or a	
	jr nz,ext_KEY1
	jp g1_GMEOVR
ext_INIATM:
	call mvs_RANDOM
	and 003h
	ld hl,ext_ATM+1
	or a
	jr z,ext_INIA1
	inc hl
	inc hl
	dec a
	jr z,ext_INIA1
	inc hl
	inc hl
	dec a
	jr z,ext_INIA1
	inc hl
	inc hl
ext_INIA1:
	ld a,(hl)
	ld (ext_POIATM),a
	inc hl
	ld a,(hl)
	ld (ext_POIATM+1),a
	jp g1_DIME2
	defb	000H,000H,000H,000H,000H,000H
ext_ATM:
	defb	000H
	defw	ext_ATM+09h,ext_ATM+08fh,ext_ATM+0150h,ext_ATM+025eh
	defb	000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,040H,040H,040H,040H,040H,040H,040H,040H,048H,048H,048H
	defb	048H,048H,048H,048H,008H,008H,008H,008H,008H,008H,008H,008H,008H,008H,008H,008H
	defb	008H,008H,008H,008H,008H,008H,000H,000H,000H,000H,000H,000H,000H,000H,020H,020H
	defb	020H,020H,020H,020H,020H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,020H
	defb	020H,020H,020H,020H,020H,020H,020H,020H,020H,020H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,020H,020H,020H,030H,030H,030H,030H,030H,030H,000H,000H,000H
	defb	008H,008H,008H,028H,020H,020H,020H,030H,030H,020H,020H,020H,020H,020H,020H,020H
	defb	020H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,008H,048H,020H,028H
	defb	028H,028H,028H,028H,028H,028H,028H,028H,028H,028H,028H,008H,008H,008H,008H,008H
	defb	008H,028H,028H,008H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,008H,008H,008H,008H,000H
	defb	000H,000H,000H,000H,000H,000H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H
	defb	050H,050H,050H,0D0H,0D0H,050H,050H,050H,050H,050H,050H,010H,000H,008H,008H,008H
	defb	008H,008H,008H,008H,008H,028H,028H,028H,028H,008H,008H,028H,028H,028H,030H,030H
	defb	030H,030H,030H,030H,030H,030H,030H,030H,030H,020H,020H,020H,000H,000H,000H,000H
	defb	000H,060H,060H,060H,020H,020H,020H,020H,020H,020H,030H,030H,030H,020H,000H,000H
	defb	000H,000H,000H,000H,080H,000H,000H,000H,040H,040H,040H,040H,040H,040H,048H,048H
	defb	048H,048H,048H,048H,040H,050H,050H,050H,050H,050H,0D0H,010H,010H,010H,040H,040H
	defb	040H,048H,048H,048H,048H,048H,048H,048H,048H,048H,048H,040H,040H,050H,050H,050H
	defb	050H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H,040H,048H,028H,028H,030H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,008H,008H,008H,008H,008H,048H,048H,048H
	defb	048H,048H,048H,048H,048H,048H,048H,048H,048H,048H,048H,048H,008H,008H,008H,008H
	defb	008H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,020H,020H,020H,020H,030H,030H,030H,020H,020H,000H
	defb	008H,008H,008H,008H,008H,008H,020H,020H,020H,020H,020H,020H,020H,030H,010H,010H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,020H,030H,030H,030H,030H
	defb	020H,020H,020H,020H,020H,020H,020H,000H,000H,000H,000H,000H,040H,040H,040H,040H
	defb	040H,040H,040H,040H,040H,040H,040H,040H,040H,040H,040H,040H,040H,040H,040H,040H
	defb	040H,000H,000H,000H,000H,000H,020H,020H,020H,000H,000H,000H,000H,000H,020H,020H
	defb	020H,020H,020H,020H,020H,000H,008H,008H,008H,040H,040H,040H,040H,040H,040H,040H
	defb	040H,040H,040H,040H,040H,040H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H
	defb	050H,050H,048H,008H,008H,008H,028H,028H,020H,030H,030H,030H,030H,030H,030H,030H
	defb	030H,030H,030H,020H,028H,008H,008H,008H,008H,008H,008H,008H,008H,008H,008H,008H
	defb	008H,008H,008H,008H,008H,030H,030H,030H,030H,030H,030H,030H,030H,030H,030H,000H
	defb	060H,060H,008H,008H,008H,008H,008H,020H,020H,030H,030H,030H,030H,030H,030H,030H
	defb	030H,030H,008H,008H,048H,048H,048H,048H,048H,048H,048H,048H,048H,050H,050H,050H
	defb	050H,050H,050H,050H,050H,040H,048H,048H,048H,008H,008H,008H,028H,008H,028H,028H
	defb	028H,028H,028H,028H,028H,028H,028H,028H,028H,008H,008H,008H,008H,008H,008H,028H
	defb	028H,028H,008H,008H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,008H,008H,008H,048H,040H,040H,050H,050H,050H,050H,000H,000H,060H,060H,020H
	defb	000H,000H,000H,040H,040H,040H,040H,040H,040H,040H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,020H,020H,030H,030H,030H
	defb	030H,030H,030H,030H,030H,030H,020H,000H,000H,000H,060H,060H,060H,000H,000H,020H
	defb	020H,020H,020H,020H,030H,030H,030H,030H,020H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,080H,000H,000H,000H,000H,000H,000H,040H,040H,048H,048H,048H,048H,048H
	defb	048H,048H,048H,050H,050H,050H,050H,050H,050H,050H,090H,010H,010H,010H,010H,000H
	defb	000H,008H,008H,008H,048H,048H,048H,048H,048H,048H,048H,048H,050H,050H,050H,050H
	defb	050H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H,050H
	defb	040H,048H,008H,008H,008H,028H,020H,030H,030H,030H,030H,030H,030H,030H,030H,030H
	defb	030H,030H,030H,020H,028H,008H,008H,008H,008H,008H,008H,008H,008H,008H,008H,008H
	defb	008H,008H,008H,008H,028H,020H,020H,030H,030H,030H,030H,030H,030H,060H,068H,008H
	defb	008H,000H,000H,020H,020H,030H,030H,030H,030H,030H,030H,030H,030H,030H,030H,028H
	defb	008H,008H,008H,008H,048H,048H,048H,050H,050H,050H,050H,050H,050H,050H,050H,050H
	defb	040H,040H,040H,040H,040H,040H,040H,040H,040H,040H,008H,008H,008H,040H,060H,020H
	defb	020H,030H,030H,030H,030H,030H,030H,020H,020H,028H,008H,008H,008H,008H,008H,008H
	defb	008H,008H,008H,008H,008H,048H,048H,048H,048H,048H,048H,048H,048H,048H,048H,048H
	defb	040H,050H,050H,050H,050H,050H,050H,048H,008H,008H,028H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
	defb	000H,000H,000H

;== GALAXY FIRING/HITS AND COSMIC SHIP-LOSS SOUND ==
; GALAXY.CMD relocates its game by -1000h. Runtime addresses: sequencer
; 572Eh..57A2h, init 57A3h; tables 6F50h (shot), 6F3Ch (hit), 6F90h (death).
; Each pair is (half-period in service calls, full-wave count). Bit 7 makes
; a rest by replacing OUT with NOPs; count zero ends the sequence.
;
; Shooting/hit events initialize a persistent voice. The build injects
; statically counted service calls into all three game loops and their helpers.
; persistent-waveforms.inc contains GALAXY's measured target edge intervals.
; Player destruction uses COSMIC's complete episode and fixed-duration render
; slots (cosmic-death.inc). No interrupts are used; int_SCR1 keeps them disabled.
; AF/BC/DE/HL, IX and alternate registers are preserved by the service.
; IY holds its phase budget; stage entry/exit saves/restores the caller's IY.

; Mark accepted stage-one launches; the keyboard routine combines side shots.
snd_mark_shot:
	push af
	ld a,001h
	ld (snd_shot_pending),a
	pop af
	ret
snd_shot_pending:
	defb 0

; Shooting/hit initialization and the persistent sequencer live in high RAM.
	include "persistent-events.inc"
; COSMIC's complete destruction episode. Visual frames are prepared before
; playback so sprite branches never stretch a cassette interval. Runtime
; scratch: 25*72 cached values at D800h..DF07h; preparation image F400h..F7FFh.
; Fixed header/sprite/message destinations avoid storing addresses per byte.
; These buffers are reused after stage three exits; its next turn initializes
; F000h..F77Fh again. The stack grows downward from F000h.
snd_cache_base: equ 0d800h
snd_cache_previous: equ 0f000h
snd_cache_dummy: equ 0d7f0h

snd_destroy: ; Audio-only preview with the same counted work slots
	push hl
	ld hl,snd_cosmic_idle_work
	ld (snd_cosmic_work+1),hl
	pop hl
	jp snd_cosmic_play
snd_stop:
	push af
	xor a
	out (0ffh),a
	pop af
	ret
snd_death_start:
	push ix
	push iy
	ld hl,03c00h
	ld de,0f400h
	ld bc,00400h
	ldir
	ld hl,(mvs_SCB+2)
	ld (snd_saved_ship_pos),hl
	push hl
	ld a,h
	cp 040h
	jr c,snd_death_row_ok_0
	ld hl,snd_cache_dummy-5
snd_death_row_ok_0:
	ld (snd_death_row0),hl
	pop hl
	ld de,00040h
	add hl,de
	push hl
	ld a,h
	cp 040h
	jr c,snd_death_row_ok_1
	ld hl,snd_cache_dummy-5
snd_death_row_ok_1:
	ld (snd_death_row1),hl
	pop hl
	ld de,00040h
	add hl,de
	push hl
	ld a,h
	cp 040h
	jr c,snd_death_row_ok_2
	ld hl,snd_cache_dummy-5
snd_death_row_ok_2:
	ld (snd_death_row2),hl
	pop hl
	ld de,00040h
	add hl,de
	push hl
	ld a,h
	cp 040h
	jr c,snd_death_row_ok_3
	ld hl,snd_cache_dummy-5
snd_death_row_ok_3:
	ld (snd_death_row3),hl
	pop hl
	ld de,00040h
	add hl,de
	ld a,(g1_CRNPLY)
	dec a
	ld hl,03c00h
	jr z,snd_death_header_ok
	ld hl,03c30h
snd_death_header_ok:
	ld (snd_death_header_dst),hl
	ld de,0b800h
	add hl,de
	ld (snd_death_header_src),hl
	ld hl,(snd_saved_ship_pos)
	ld de,0b800h
	add hl,de
	ld (mvs_SCB+2),hl
	ld hl,(g1_FLSSP1+1)
	ld (snd_saved_score_pos),hl
	ld hl,0f400h
	ld (g1_FLSSP1+1),hl
	xor a
	ld (snd_patch_max),a
	ld (snd_cache_overflow),a
	ld hl,snd_cache_base
	ld (snd_cache_write),hl
	ld b,019h
snd_prepare_frame:
	push bc
	call g1_ABRSCN
	call snd_prepare_ship
	ld a,(g1_CRNPLY)
	dec a
	ld a,(g1_NUMSH1)
	jr z,snd_prepare_lives
	ld a,(g1_NUMSH2)
snd_prepare_lives:
	or a
	jr nz,snd_prepare_capture
	ld hl,g1_DSTMES
	ld de,0f5d4h
	ld bc,00018h
	ldir
snd_prepare_capture:
	call snd_cache_frame
	; Reveal the first completed frame immediately; preparing later frames
	; must not leave the player looking at the intact ship or a blank screen.
	pop bc
	push bc
	ld a,b
	cp 019h
	jr nz,snd_prepare_hidden
	ld hl,0f400h
	ld de,03c00h
	ld bc,00400h
	ldir
snd_death_visible:
snd_prepare_hidden:
	call g1_FLSHSC
	; All three stages use four explosion table entries. Only the player's
	; SCB remains active here, so no need to scan all 30 SCBs twice per frame.
	ld a,(mvs_SCB+6)
	inc a
	and 003h
	ld (mvs_SCB+6),a
	call snd_prepare_erase
	pop bc
	djnz snd_prepare_frame
	ld hl,(snd_saved_ship_pos)
	ld (mvs_SCB+2),hl
	ld hl,(snd_saved_score_pos)
	ld (g1_FLSSP1+1),hl
	ld hl,snd_cache_base
	ld (snd_render_ptr),hl
	ld (snd_cache_pos),hl
	ld hl,snd_cosmic_patch
	ld (snd_render_kind+1),hl
	ld hl,snd_after_patch
	ld (snd_render_boundary+1),hl
	ld a,003h
	ld (snd_render_chunks),a
	ld a,(ext_ATMFLG)
	or a
	jr z,snd_prepare_mask
	ld a,0ffh
snd_prepare_mask:
	ld (snd_demo_mask+1),a
	ld hl,snd_cosmic_real_work
	ld (snd_cosmic_work+1),hl
	pop iy
	pop ix
	ret
snd_prepare_ship:
	ld a,(mvs_SCB+6)
	ld l,a
	ld h,000h
	ld de,mvs_AST+36 ; Alteration table 7, installed by each stage
	add hl,de
	ld a,(hl)
	ld hl,mvs_SCB+1
	ld b,(hl)
	ld de,(mvs_SCB+2)
	call mvs_FNDSPR
	jp mvs_SETSSP
snd_prepare_erase:
	ld de,(mvs_SCB+2)
	ld b,004h
snd_erase_row:
	push bc
	push de
	ld h,d
	ld l,e
	ld bc,0aec0h
	or a
	sbc hl,bc
	ld bc,00006h
	ldir
	pop de
	ld hl,00040h
	add hl,de
	ex de,hl
	pop bc
	djnz snd_erase_row
	ld hl,04714h
	ld de,0f5d4h
	ld bc,00018h
	ldir
	ret
snd_cache_frame:
	ld de,(snd_cache_write)
	ld hl,(snd_death_header_src)
	ld bc,00010h
	ldir
	ld hl,0f41dh
	ld bc,00007h
	ldir
	xor a
	ld (de),a
	inc de
	ld hl,(mvs_SCB+2)
	push hl
	ld bc,00006h
	ldir
	pop hl
	ld bc,00040h
	add hl,bc
	push hl
	ld bc,00006h
	ldir
	pop hl
	ld bc,00040h
	add hl,bc
	push hl
	ld bc,00006h
	ldir
	pop hl
	ld bc,00040h
	add hl,bc
	push hl
	ld bc,00006h
	ldir
	pop hl
	ld bc,00040h
	add hl,bc
	ld hl,0f5d4h
	ld bc,00018h
	ldir
	ld (snd_cache_write),de
	ret

snd_cosmic_play:
	push hl
	push af
	push bc
	push de
	ld hl,snd_cosmic_steps
	ld d,snd_cosmic_pad_page / 256
	ld a,001h
	ld (snd_cosmic_level+1),a
	out (0ffh),a
	jp snd_cosmic_next
; Normal edge spacing: 89*N + 141 + P. A work record adds 1764 T:
; conditional CALL extra 7 + dispatch JP 10 + constant work routine 1747.
snd_cosmic_next:
	ld b,(hl)
	inc hl
	ld a,b
	or a
	jr z,snd_cosmic_done
	ld e,(hl)
	inc hl
	bit 7,b
	call nz,snd_cosmic_work
	res 7,b
	push de
snd_cosmic_count:
	ex (sp),hl
	ex (sp),hl
	ex (sp),hl
	ex (sp),hl
	djnz snd_cosmic_count ; 4*19 + 13 = 89 T; final iteration 84 T
	ret
snd_cosmic_out:
snd_cosmic_level:
	ld a,001h
	xor 003h
	ld (snd_cosmic_level+1),a
	out (0ffh),a
	jp snd_cosmic_next
snd_cosmic_done:
	ld b,000h
	ld b,000h
	nop
	nop
	; Decode 43 + padding 22 + pops/RET 50 = native final return at +115 T.
	pop de
	pop bc
	pop af
	pop hl
	ret
snd_cosmic_work:
	jp snd_cosmic_idle_work
snd_cosmic_idle_work: ; Exactly 1747 T, including RET; preserve counted B
	push bc
	ld b,083h
snd_idle_work_loop:
	djnz snd_idle_work_loop
	pop bc
	ld a,000h ; 7, rather than clobbering the caller's restored B
	nop
	ret
snd_cosmic_real_work:
	push bc
	push de
	push hl
	ld a,(038ffh)
snd_demo_mask:
	and 000h
	jp nz,g1_ABRSC1
	ld a,(03840h)
	cp 006h
	jp z,g1_ABRSC1
	ld hl,(snd_render_ptr)
snd_render_kind:
	jp snd_cosmic_patch
snd_cosmic_patch:
	ld a,(snd_render_chunks)
	cp 003h
	jp z,snd_patch_header
	dec a
	jp nz,snd_patch_sprite
	ld de,03dd4h
	rept 24
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	endm
	ld b,036h
snd_patch_text_pad:
	djnz snd_patch_text_pad
	inc bc
	jp snd_render_account
snd_patch_sprite:
	ld de,(snd_death_row0)
	rept 6
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	endm
	ld de,(snd_death_row1)
	rept 6
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	endm
	ld de,(snd_death_row2)
	rept 6
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	endm
	ld de,(snd_death_row3)
	rept 6
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	endm
	ld b,030h
snd_patch_sprite_pad:
	djnz snd_patch_sprite_pad
	ld b,000h
	ld b,000h
	jp snd_render_account
snd_patch_header:
	ld de,(snd_death_header_dst)
	rept 16
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	endm
	ld de,03c1dh
	rept 7
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	endm
	inc hl
	ld b,037h
snd_patch_header_pad:
	djnz snd_patch_header_pad
	ld b,000h
	jp snd_render_account
snd_cosmic_invert:
	ld b,004h
snd_invert_loop:
	rept 8
	ld a,(hl)
	rlca
	sbc a,a
	and 03fh
	xor (hl)
	ld (hl),a
	inc hl ; 42 T: toggle graphics bits, preserve text, no variable branches
	endm
	djnz snd_invert_loop ; 4*8*42 + 7 + (4*13-5) = 1398 T
snd_render_account:
	ld (snd_render_ptr),hl
	ld a,(snd_render_chunks)
	dec a
	ld (snd_render_chunks),a
	jp z,snd_render_boundary
	ld b,008h
snd_render_padding:
	djnz snd_render_padding
	inc bc
	nop
	nop
	nop
	jp snd_render_done ; continuation path 134 T
snd_render_boundary:
	jp snd_after_patch
snd_after_patch: ; dispatch + this path = 134 T
	ld (snd_cache_pos),hl
	ld hl,03c40h
	ld (snd_render_ptr),hl
	ld hl,snd_cosmic_invert
	ld (snd_render_kind+1),hl
	ld hl,snd_after_invert
	ld (snd_render_boundary+1),hl
	ld a,01eh
	ld (snd_render_chunks),a
	jp snd_render_done
snd_after_invert: ; add 42 T to match boundary path
	inc bc
	inc bc
	inc bc
	inc bc
	inc bc
	inc bc
	inc bc
	ld hl,03c40h
	ld (snd_render_ptr),hl
	ld hl,snd_frame_end
	ld (snd_render_boundary+1),hl
	ld a,01eh
	ld (snd_render_chunks),a
	jp snd_render_done
snd_frame_end: ; add 10 T to match boundary path
	inc bc
	nop
	ld hl,(snd_cache_pos)
	ld (snd_render_ptr),hl
	ld hl,snd_cosmic_patch
	ld (snd_render_kind+1),hl
	ld hl,snd_after_patch
	ld (snd_render_boundary+1),hl
	ld a,003h
	ld (snd_render_chunks),a
	jp snd_render_done
snd_render_done:
	pop hl
	pop de
	pop bc
	ret
snd_death_row0: defw 0
snd_death_row1: defw 0
snd_death_row2: defw 0
snd_death_row3: defw 0
snd_death_header_dst: defw 0
snd_death_header_src: defw 0
snd_saved_ship_pos: defw 0
snd_saved_score_pos: defw 0
snd_cache_write: defw 0
snd_cache_pos: defw 0
snd_render_ptr: defw 0
snd_render_chunks: defb 0
snd_patch_count: defb 0
snd_patch_max: defb 0
snd_cache_overflow: defb 0

	include "persistent-waveforms.inc"
	defs (256 - ($ & 255)) & 255,0
snd_shot_pad_page:
	include "scroll-pads.inc"
	defs (256 - ($ & 255)) & 255,0
snd_hit_pad_page:
	include "cosmic-death.inc"
; Original GALAXY firing/hit tables retained as extraction references.
; Shot/hit tables are retained for provenance; playback uses the traced includes.
snd_shot_data:
	defb 001h,050h,002h,004h,003h,002h,004h,002h
	defb 005h,002h,006h,002h,007h,002h,002h,00ch,000h,000h
snd_hit_data:
	defb 009h,003h,008h,003h,00ah,003h,018h,003h,022h,003h
	defb 00fh,003h,00bh,003h,00ah,003h,00ch,003h,000h,000h
	include "splash-player.inc"
snd_end:
	defs (256 - ($ & 255)) & 255,0	; CMD generator writes whole pages

cmd_load_0_end:
; Immutable sound code/landscape follow the last death-cache byte DF07h.
; DF00h..DF1Fh is load padding; the final cache frame may overwrite that padding.
	org 0df00h
cmd_load_1_start:
	defs 020h,0
snd_persistent_image_start:
	include "persistent-core.inc"
	include "persistent-stubs.inc"
	include "persistent-landscape.inc"
mvs_timed_delay:
	push af
	ld a,(snd_voice_active)
	or a
	jp z,mvs_timed_delay_quiet
	pop af
	push af
	push bc
	push de
	push hl
	call snd_delay_begin
	ld b,h
	ld c,l
	dec bc ; Remaining count minus one; HL=0 retains the native 65536 count
mvs_timed_delay_chunk:
	ld h,b
	ld l,c
	ld de,001f3h
	or a
	sbc hl,de
	jp c,mvs_timed_delay_short
	dec hl
	ld b,h
	ld c,l
	ld hl,001f4h
	jp mvs_timed_delay_calculate
mvs_timed_delay_short:
	ld h,b
	ld l,c
	inc hl
	ld bc,0ffffh
mvs_timed_delay_calculate:
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	add hl,hl
	add hl,hl
	add hl,de
	add hl,hl ; Original delay budget: 26 T per count
	push hl
	call snd_read_clock
	pop de
	add hl,de
	ld (snd_delay_deadline),hl
mvs_timed_delay_wait:
	call snd_read_clock
	ld de,(snd_delay_deadline)
	or a
	sbc hl,de
	jp m,mvs_timed_delay_wait
	ld a,b
	and c
	inc a
	jp nz,mvs_timed_delay_chunk
	call snd_delay_end
	pop hl
	pop de
	pop bc
	pop af
	ret
mvs_timed_delay_quiet:
	pop af
	jp mvs_DELAY ; @snd_native_delay: voice is inactive, hooks are RETs

; Relocated gameplay routines; the timing generator instruments these too.
mvs_FNDSPR:	; SAVE REGISTERS
	push de
	push bc
	ld hl,lvl_data_start
	ld d,000h
mvs_FNDS1:	; COMPARE WITH DESIRED SPRITE
	cp (hl)
	jr z,mvs_FNDS2
	inc hl
	ld e,(hl)
	add hl,de
	jr mvs_FNDS1
mvs_FNDS2:
	inc hl
	inc hl
	ld a,(hl)
	push af
	inc hl
	inc hl
	inc hl
mvs_FNDS3:	; FIND SUB-SPRITE STORED IN 'B'
	dec b
	jr z,mvs_FNDS4
	ld e,(hl)
	add hl,de
	jr mvs_FNDS3
mvs_FNDS4:	; SET 'HL' TO FIRST BYTE OF SPRITE
	inc hl
	pop af
	pop bc
	pop de
	ret

g1_ADDSCR:
	push hl
	push de
	push bc
	push af
	ld hl,g1_S20-1
	ld de,00007h
g1_ADDSC1:
	add hl,de
	djnz g1_ADDSC1
	ld de,g1_SCRE1+6
	dec a
	push af
	jr z,g1_ADDSC2
	ld de,g1_SCRE2+6
g1_ADDSC2:	; ADD 7 DIGITS
	ld b,007h
g1_ADDSC3:
	ld a,(de)
	sub 030h
	ld c,a
	ld a,(hl)
	sub 030h
	add a,c
	cp 00ah
	jr nc,g1_ADDSC5
	add a,030h
	ld (de),a
g1_ADDSC4:
	dec hl
	dec de
	djnz g1_ADDSC3
	pop af
	ld hl,g1_SCRE1
	ld de,g1_HISCR
	jr z,g1_ADDPL1
	ld hl,g1_SCRE2
g1_ADDPL1:
	call g1_CMPSCR
	jr nz,g1_ADDSTP
	ld bc,00007h
	ldir
	ld a,001h
	ld (g1_FLSHS),a
g1_ADDSTP:
	pop af
	pop bc
	pop de
	pop hl
	ret
g1_ADDSC5:	; ADD CARRY TO FOLLOWING DIGITS
	push de
g1_ADDSC6:
	add a,026h
	ld (de),a
	dec de
	ld a,(de)
	sub 02fh
	cp 00ah
	jr z,g1_ADDSC6
	add a,030h
	ld (de),a
	pop de
	jr g1_ADDSC4
;== COMPARE TWO SCORES ==
g1_CMPSCR:
	push hl
	push de
	push bc
g1_CMP_LENGTH:
	ld b,007h
g1_CMPSC1:
	ld a,(de)
	cp (hl)
	jr nz,g1_CMPSC4
	inc hl
	inc de
	djnz g1_CMPSC1
g1_CMPSC2:	; HL = DE
	xor a
g1_CMPSC3:
	or a
	pop bc
	pop de
	pop hl
	ret
g1_CMPSC4:	; HL > DE
	jr c,g1_CMPSC2
	ld a,001h
	jr g1_CMPSC3
; BC counts bytes (a multiple of four), alternate HL/DE/BC are sources/dest.
; Four pixels share one sound checkpoint. Both banks retain native end values.
mvs_merge_buffers:
	ld a,(snd_voice_active)
	or a
	jp z,mvs_merge_quiet ; @snd_quiet: no events are generated during merging
mvs_merge_active:
	exx
	ld a,(de)
	or (hl)
	ld (bc),a
	inc hl
	inc de
	inc bc
	ld a,(de)
	or (hl)
	ld (bc),a
	inc hl
	inc de
	inc bc
	ld a,(de)
	or (hl)
	ld (bc),a
	inc hl
	inc de
	inc bc
	ld a,(de)
	or (hl)
	ld (bc),a
	inc hl
	inc de
	inc bc
	exx
	dec bc
	dec bc
	dec bc
	dec bc
	ld a,b
	or c
	jp nz,mvs_merge_active
	ret

; Quiet fast paths bypass per-slice service calls. The analyzer follows only
; the active branch of these guarded transfers; runtime checks enforce silence.
mvs_copy_quiet:
	pop af
	ldir
	ret
g1_down_quiet:
	ld hl,ext_BUFFE+0400h
	ld de,ext_BUFFE+03c0h
	ld b,010h
g1_D1_quiet:
	push bc
	ld b,040h
g1_D2_quiet:
	ld a,(de)
	srl a
	srl a
	srl a
	srl a
	and 003h
	or 080h
	ld c,a
	ld a,(hl)
	sla a
	sla a
	and 03ch
	or c
	ld (hl),a
	inc de
	inc hl
	djnz g1_D2_quiet
	xor a
	ld bc,0080h
	sbc hl,bc
	ex de,hl
	sbc hl,bc
	ex de,hl
	pop bc
	djnz g1_D1_quiet
	ld hl,ext_BUFFE
	ld b,040h
g1_D3_quiet:
	ld a,(hl)
	sla a
	sla a
	and 03ch
	or 080h
	ld (hl),a
	inc hl
	djnz g1_D3_quiet
	ret
mvs_merge_quiet:
	exx
	ld a,(de)
	or (hl)
	ld (bc),a
	inc hl
	inc de
	inc bc
	ld a,(de)
	or (hl)
	ld (bc),a
	inc hl
	inc de
	inc bc
	ld a,(de)
	or (hl)
	ld (bc),a
	inc hl
	inc de
	inc bc
	ld a,(de)
	or (hl)
	ld (bc),a
	inc hl
	inc de
	inc bc
	exx
	dec bc
	dec bc
	dec bc
	dec bc
	ld a,b
	or c
	jp nz,mvs_merge_quiet
	ret
	include "instructions-driver.inc"
snd_persistent_image_end:
	defs 0ed20h - $,0
snd_intro_image_start:
snd_intro_jingle:
	push af
	push bc
	push de
	push hl
	call snd_stop
	ld hl,snd_intro_notes
snd_intro_note:
	ld c,(hl)
	inc hl
	ld a,c
	or a
	jp z,snd_intro_jingle_done
	ld b,(hl)
	inc hl
snd_intro_tone:
	ld a,001h
	out (0ffh),a
	ld e,c
snd_intro_tone_low:
	dec e
	jr nz,snd_intro_tone_low
	ld a,002h
	out (0ffh),a
snd_music_high_count:
	ld e,c
snd_intro_tone_high:
	dec e
	jr nz,snd_intro_tone_high
snd_music_key_hook:
	call snd_intro_key ; 74 T including CALL on the no-key path
	djnz snd_intro_tone
snd_music_gap_hook:
	call snd_stop
	ld c,(hl)
	inc hl
	ld b,(hl)
	inc hl
snd_intro_rest:
	dec bc
	ld a,b
	or c
	jr nz,snd_intro_rest
	jp snd_intro_note
snd_intro_jingle_done:
	pop hl
	pop de
	pop bc
	pop af
	ret
snd_instructions_key:
	ld a,(03840h)
	cp 002h
	jp z,snd_instructions_skip
	ld a,000h
	jp snd_instructions_key_return
snd_instructions_key_return:
	ret
snd_instructions_skip:
	call snd_instructions_reset
	jp snd_intro_skip_game

snd_intro_key:
	ld a,(03840h)
	cp 001h
	jp z,snd_intro_skip_instructions
	cp 002h
	jp z,snd_intro_skip_game
	ret
snd_intro_skip_instructions:
	call snd_stop
	jp int_SCR2
snd_intro_skip_game:
	call snd_stop
	jp g1_GME1
	include "intro-music.inc"
	include "instructions-music.inc"
snd_intro_image_end:
	defs (256 - ($ & 255)) & 255,0
cmd_load_1_end:
; Constant transition records sit above the death animation's off-screen
; canvas/overflow (through F8FFh). The instruction renderer occupies FE00h
; through FFFFh. CMD loading skips the stage buffers, caches and stack.
	org 0f900h
cmd_load_2_start:
	include "scroll-data.inc"
snd_scroll_data_end:
	defs (256 - ($ & 255)) & 255,0
cmd_load_2_end:
	org 0fe00h
cmd_load_3_start:
	include "instructions-border.inc"
snd_border_image_end:
	if snd_border_image_end < cmd_load_3_start
	.error Instruction border renderer exceeds RAM
	endif
	defs (256 - ($ & 255)) & 255,0
cmd_load_3_end:

	end	entry_point
