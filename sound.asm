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

sound_init
        ldx #24
        lda #0
-       sta SID,x
        dex
        bpl -
        sta music_on
        sta tune_pos
        sta tune_tick
        sta sfx_left
        lda #$0f
        sta SID_VOL
        lda #$08
        sta SID_V1+3
        sta SID_V2+3
        lda #$09
        sta SID_V1+5
        lda #$00
        sta SID_V1+6
        lda #$0a
        sta SID_V2+5
        lda #$40
        sta SID_V2+6
        rts

; sfx: starts effect A on voice 3
sfx
        tax
        lda #0
        sta SID_V3+4
        lda sfx_ad,x
        sta SID_V3+5
        lda sfx_sr,x
        sta SID_V3+6
        lda sfx_freq,x
        sta sfx_hi
        sta SID_V3+1
        lda #0
        sta SID_V3
        lda #$08
        sta SID_V3+3
        lda sfx_step,x
        sta sfx_slide
        lda sfx_len,x
        sta sfx_left
        lda sfx_wave,x
        sta sfx_gate
        sta SID_V3+4
        rts

sound_tick
        lda sfx_left
        beq sound_tune
        dec sfx_left
        bne +
        lda sfx_gate
        and #$fe
        sta SID_V3+4
        jmp sound_tune
+       lda sfx_hi
        clc
        adc sfx_slide
        sta sfx_hi
        sta SID_V3+1
sound_tune
        lda music_on
        bne +
        rts
+       inc tune_tick
        lda tune_tick
        cmp #GATE_OFF_AT
        bne +
        lda #$40
        sta SID_V1+4
        lda #$10
        sta SID_V2+4
+       lda tune_tick
        cmp #TUNE_STEP
        bcs +
        rts
+       lda #0
        sta tune_tick
        ldy tune_pos
        ldx tune_bass,y
        beq +
        lda freq_lo-1,x
        sta SID_V1
        lda freq_hi-1,x
        sta SID_V1+1
        lda #$41
        sta SID_V1+4
+       ldx tune_lead,y
        beq +
        lda freq_lo-1,x
        sta SID_V2
        lda freq_hi-1,x
        sta SID_V2+1
        lda #$11
        sta SID_V2+4
+       iny
        cpy #TUNE_LENGTH
        bcc +
        ldy #0
+       sty tune_pos
        rts

; music_start, music_stop: the title tune on or off
music_start
        lda music_pref
        beq +
        lda music_on
        bne +
        lda #0
        sta tune_pos
        sta tune_tick
        lda #1
        sta music_on
+       rts
music_stop
        lda #0
        sta music_on
        sta SID_V1+4
        sta SID_V2+4
        rts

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

freq_lo !byte $5a, $9c, $e2, $2d, $7b, $cf, $27, $85, $e8, $51, $c1, $37, $b4, $38, $c4, $59, $f7, $9d, $4e, $0a, $d0, $a2, $81, $6d
        !byte $67, $70, $89, $b2, $ed, $3b, $9c, $13, $a0, $45, $02, $da, $ce, $e0, $11, $64, $da, $76, $39, $26, $40, $89, $04, $b4
freq_hi !byte $04, $04, $04, $05, $05, $05, $06, $06, $06, $07, $07, $08, $08, $09, $09, $0a, $0a, $0b, $0c, $0d, $0d, $0e, $0f, $10
        !byte $11, $12, $13, $14, $15, $17, $18, $1a, $1b, $1d, $1f, $20, $22, $24, $27, $29, $2b, $2e, $31, $34, $37, $3a, $3e, $41
tune_lead !byte 22, 0, 29, 0, 27, 25, 24, 0, 25, 0, 27, 0, 29, 0, 0, 0, 22, 0, 29, 0, 32, 29, 27, 0, 25, 27, 29, 0, 22, 0, 0, 0, 30, 0, 29, 0, 27, 0, 25, 0, 27, 0, 25, 0, 24, 0, 20, 0, 22, 0, 25, 0, 29, 0, 34, 0, 32, 29, 27, 25, 22, 0, 0, 0
tune_bass !byte 10, 0, 10, 0, 10, 0, 10, 0, 18, 0, 18, 0, 18, 0, 18, 0, 13, 0, 13, 0, 13, 0, 13, 0, 20, 0, 20, 0, 17, 0, 17, 0, 15, 0, 15, 0, 15, 0, 15, 0, 18, 0, 18, 0, 20, 0, 20, 0, 10, 0, 10, 0, 10, 0, 10, 0, 17, 0, 17, 0, 10, 0, 0, 0
