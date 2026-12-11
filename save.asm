; Warp Junction - WJ.SAVE: progress, stars, the local top 10, initials, options
;
; The file lives on the disk the game was loaded from (device 8 and up); with no
; disk the game plays on and the passwords still open the systems.

TOP_N       = 10
TOP_SIZE    = 5                         ; three initials, the score
TOKEN_LEN   = 16                        ; the leaderboard pairing token (network)

save_data
sv_magic    !scr "wj1"
sv_unlocked !byte 0                     ; the highest campaign level open
sv_stars    !fill CAMPAIGN_LEVELS, 0
sv_top      !fill TOP_N * TOP_SIZE, 0
sv_initials !scr "aaa"
sv_music    !byte 1
sv_token    !fill TOKEN_LEN, 0
save_end
SAVE_LEN = save_end - save_data

; load_game: reads WJ.SAVE into save_data when the disk has it
load_game
        lda LAST_DEVICE
        cmp #8
        bcc lg_none
        sta save_dev
        lda #sv_name_end - sv_name - 3  ; the name without "@0:"
        ldx #<(sv_name + 3)
        ldy #>(sv_name + 3)
        jsr SETNAM
        lda #1
        ldx save_dev
        ldy #0                          ; to the address given here
        jsr SETLFS
        lda #0
        ldx #<save_buf
        ldy #>save_buf
        jsr LOAD
        bcs lg_none
        lda save_buf                    ; a file of ours?
        cmp sv_magic
        bne lg_none
        lda save_buf+1
        cmp sv_magic+1
        bne lg_none
        lda save_buf+2
        cmp sv_magic+2
        bne lg_none
        ldx #SAVE_LEN-1
-       lda save_buf,x
        sta save_data,x
        dex
        bpl -
lg_none
        lda sv_music
        sta music_pref
        rts

; save_game: writes save_data over WJ.SAVE
save_game
        lda music_pref
        sta sv_music
        lda save_dev
        beq +
        lda #sv_name_end - sv_name
        ldx #<sv_name
        ldy #>sv_name
        jsr SETNAM
        lda #1
        ldx save_dev
        ldy #1
        jsr SETLFS
        lda #<save_data
        sta ptr1
        lda #>save_data
        sta ptr1+1
        lda #ptr1
        ldx #<save_end
        ldy #>save_end
        jsr SAVE
+       rts

save_dev !byte 0
sv_name  !text "@0:wj.save"
sv_name_end
save_buf !fill SAVE_LEN, 0

; top_place: the place (0-9) score/initials would take in the top 10, $ff for none
top_place
        ldx #0
        ldy #3
-       lda score+1                     ; score > entry? (ties keep the older one first)
        cmp sv_top+1,y
        bcc ++
        bne +
        lda score
        cmp sv_top,y
        beq ++
        bcc ++
+       txa
        rts
++      tya
        clc
        adc #TOP_SIZE
        tay
        inx
        cpx #TOP_N
        bne -
        lda #$ff
        rts

; top_insert: puts score with sv_initials in the top 10 at place A
top_insert
        sta tmp1
        lda #TOP_N-1                    ; move the lower entries down
        sta tmp2
-       lda tmp2
        cmp tmp1
        beq +
        jsr top_offset                  ; Y = entry tmp2
        ldx #TOP_SIZE
--      lda sv_top-TOP_SIZE,y
        sta sv_top,y
        iny
        dex
        bne --
        dec tmp2
        jmp -
+       jsr top_offset
        lda sv_initials
        sta sv_top,y
        lda sv_initials+1
        sta sv_top+1,y
        lda sv_initials+2
        sta sv_top+2,y
        lda score
        sta sv_top+3,y
        lda score+1
        sta sv_top+4,y
        rts

; top_offset: Y = entry tmp2 * TOP_SIZE
top_offset
        lda tmp2
        asl
        asl
        clc
        adc tmp2
        tay
        rts
