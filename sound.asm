; Warp Junction - SID: the title tune on voices 1 and 2, effects on voice 3
;
; sound_tick runs in the bottom interrupt: it slides the effect's pitch and
; ends it, and steps the tune every TUNE_STEP frames while music_on is set
; (the title screens only: in play there are effects alone).

SFX_SELECT  = 0
SFX_FLIP    = 1
SFX_DELIVER = 2
SFX_DENIED  = 3
SFX_WIN     = 4
SFX_LOSE    = 5
SFX_FLARE   = 6
SFX_METEOR  = 7
TUNE_STEP   = 8
TUNE_LENGTH = 64
GATE_OFF_AT = 5

!source "lib/acmelib/core/c64/sfx.asm"

;               select flip  deliv denied win   lose  flare meteor
sfx_wave  !byte $11,   $41,  $11,  $21,  $11,  $21,  $81,  $81
sfx_ad    !byte $05,   $04,  $06,  $0a,  $0a,  $0c,  $0a,  $0c
sfx_sr    !byte $00,   $00,  $00,  $00,  $00,  $00,  $00,  $00
sfx_freq  !byte $28,   $30,  $20,  $08,  $20,  $30,  $40,  $10
sfx_step  !byte $00,   $fc,  $04,  $00,  $03,  $ff,  $fe,  $ff
sfx_len   !byte 3,     5,    6,    10,   24,   40,   30,   30

music_on   !byte 0
music_pref !byte 1                      ; the option: the title tune
tune_pos   !byte 0
tune_tick  !byte 0
sfx_left   !byte 0
sfx_hi     !byte 0
sfx_slide  !byte 0
sfx_gate   !byte 0

!source "lib/acmelib/core/c64/sfx_freq.asm"
tune_lead !byte 22, 0, 29, 0, 27, 25, 24, 0, 25, 0, 27, 0, 29, 0, 0, 0, 22, 0, 29, 0, 32, 29, 27, 0, 25, 27, 29, 0, 22, 0, 0, 0, 30, 0, 29, 0, 27, 0, 25, 0, 27, 0, 25, 0, 24, 0, 20, 0, 22, 0, 25, 0, 29, 0, 34, 0, 32, 29, 27, 25, 22, 0, 0, 0
tune_bass !byte 10, 0, 10, 0, 10, 0, 10, 0, 18, 0, 18, 0, 18, 0, 18, 0, 13, 0, 13, 0, 13, 0, 13, 0, 20, 0, 20, 0, 17, 0, 17, 0, 15, 0, 15, 0, 15, 0, 15, 0, 18, 0, 18, 0, 20, 0, 20, 0, 10, 0, 10, 0, 10, 0, 10, 0, 17, 0, 17, 0, 10, 0, 0, 0
