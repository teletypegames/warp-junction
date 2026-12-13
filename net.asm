; Warp Junction - the leaderboard on the network, through the C64 Ultimate
;
; The Ultimate's Command Interface ($DF1C-$DF1F, turned on in its menu) has a
; network target that does TCP and DNS: the game calls Warp Junction BBS, names
; its protocol (WJ1) with telnet NEW-ENVIRON and talks in lines of ASCII:
;
;   HELLO <token|->          OK <token> <account|->
;   DAILY                    DAILY <day> <the map: 28 bytes in hex>
;   SUBMIT <mode> <map> <AAA> <end frame> <flips in hex|->
;                            SCORE <score> <rank>
;   TOP <mode> [<day>]       TOP <n>, then n lines: <rank> <score> <name>
;   PAIR                     PAIR <code>
;   BYE
;
; A refusal is ERR <reason>. Without the Command Interface or the network the
; game plays on offline: the campaign, the endless shift and the local top 10.

NET_PORT    = 2339

!source "lib/acmelib/core/c64/uci.asm"

; net_session: calls the board and says hello with the token on the disk (a new one is
; kept and saved); C set when the network is out of reach
net_session
        jsr net_calling
        jsr net_open
        bcs ns_out
        lda #<w_hello
        ldx #>w_hello
        jsr net_puts
        lda sv_token
        bne +
        lda #"-"
        jsr net_putc
        jmp ++
+       ldx #0
-       lda sv_token,x
        jsr net_putc
        inx
        cpx #TOKEN_LEN
        bne -
++      jsr net_eol
        bcs ns_fail
        jsr net_line
        bcs ns_fail
        lda #<w_ok
        ldx #>w_ok
        jsr line_is
        bcs ns_fail
        ldy nl_pos                      ; the token: keep it when it is new
        ldx #0
        stx ns_new
-       lda NETLINE,y
        cmp sv_token,x
        beq +
        inc ns_new
+       sta ns_tok,x
        iny
        inx
        cpx #TOKEN_LEN
        bne -
        lda NETLINE,y
        cmp #" "
        bne ns_fail
        lda ns_new
        beq +
        ldx #TOKEN_LEN-1
-       lda ns_tok,x
        sta sv_token,x
        dex
        bpl -
        jsr save_game
+       clc
        rts
ns_fail jsr net_close
ns_out  sec
        rts

; net_bye: says goodbye and hangs up
net_bye
        lda #<w_bye
        ldx #>w_bye
        jsr net_puts
        jsr net_eol
        jmp net_close

; net_calling: "calling the junction network" on row 23
net_calling
        lda #CYAN
        sta text_col
        lda #<txt_calling
        sta ptr3
        lda #>txt_calling
        sta ptr3+1
        ldy #23
        jmp print_centre

; net_submit: sends the game just played (mode: A = 0 endless, 1 daily; the map's number
; in nm_lo/nm_hi) and tells its rank on row 14; C set when it could not
net_submit
        sta nm_mode
        ldx #13
        ldy #16
        jsr clear_rows
        jsr net_session
        bcc +
        jmp nu_off
+       lda #<w_submit
        ldx #>w_submit
        jsr net_puts
        lda nm_mode
        beq +
        lda #<w_daily
        ldx #>w_daily
        bne ++
+       lda #<w_endless
        ldx #>w_endless
++      jsr net_puts
        jsr net_space
        lda nm_lo
        ldx nm_hi
        jsr net_putdec
        jsr net_space
        ldx #0                          ; the initials: screen codes 1-26 to A-Z
-       lda sv_initials,x
        clc
        adc #$40
        jsr net_putc
        inx
        cpx #3
        bne -
        jsr net_space
        lda frame
        ldx frame+1
        jsr net_putdec
        jsr net_space
        lda rflips
        ora rflips+1
        bne +
        lda #"-"
        jsr net_putc
        jmp nu_sent
+       lda #<REPLAY                    ; the flips: 3 bytes each, in hex
        sta ptr4
        lda #>REPLAY
        sta ptr4+1
-       ldy #0
        lda (ptr4),y
        jsr net_puthex
        inc ptr4
        bne +
        inc ptr4+1
+       lda ptr4
        cmp rp
        lda ptr4+1
        sbc rp+1
        bcc -
nu_sent jsr net_eol
        bcs nu_fail
        jsr net_line
        bcs nu_fail
        lda #<w_score
        ldx #>w_score
        jsr line_is
        bcs nu_fail
        jsr line_dec                    ; the score, then the rank
        jsr line_dec
        bcs nu_fail
        sta nm_rank
        stx nm_rank+1
        ldx #23
        ldy #24
        jsr clear_rows
        lda #LGREEN
        sta text_col
        lda #<txt_rank
        sta ptr3
        lda #>txt_rank
        sta ptr3+1
        ldx #12
        ldy #14
        jsr print
        lda #26
        sta tmp1
        lda #14
        sta tmp2
        ldx #1                          ; as many digits as the rank has
        lda nm_rank+1
        bne +
        lda nm_rank
        cmp #10
        bcc ++
        inx
        cmp #100
        bcc ++
        inx
        bne ++
+       ldx #4
++      stx tmp5
        lda nm_rank
        ldx nm_rank+1
        jsr print_num
        clc
        rts
nu_fail jsr net_close
nu_off  ldx #23
        ldy #24
        jsr clear_rows
        lda #GREY
        sta text_col
        lda #<txt_unsent
        sta ptr3
        lda #>txt_unsent
        sta ptr3+1
        ldy #14
        jsr print_centre
        sec
        rts

; net_top: asks for a list (A = 0 endless, 1 the daily of day nd_lo/nd_hi) into table X
; (0 or 1): up to TOP_N rows of screen codes; C set when it could not
net_top
        stx nt_tab
        sta nm_mode
        lda #<w_top_cmd
        ldx #>w_top_cmd
        jsr net_puts
        lda nm_mode
        beq +
        lda #<w_daily
        ldx #>w_daily
        jsr net_puts
        jsr net_space
        lda day_lo
        ldx day_hi
        jsr net_putdec
        jmp ++
+       lda #<w_endless
        ldx #>w_endless
        jsr net_puts
++      jsr net_eol
        bcs nt_fail
        jsr net_line
        bcs nt_fail
        lda #<w_top
        ldx #>w_top
        jsr line_is
        bcs nt_fail
        jsr line_dec
        bcs nt_fail
        cmp #TOP_N+1
        bcc +
        lda #TOP_N
+       ldx nt_tab
        sta top_count,x
        sta nt_left
        lda #0
        sta nt_row
-       lda nt_left
        beq +
        jsr net_line
        bcs nt_fail
        jsr row_ptr
        jsr fmt_row
        inc nt_row
        dec nt_left
        jmp -
+       clc
        rts
nt_fail sec
        rts

; row_ptr: ptr3 = row nt_row of table nt_tab (ROW_LEN bytes a row)
row_ptr
        lda nt_tab
        beq +
        lda #TOP_N
+       clc
        adc nt_row
        tax
        lda #<top_rows
        sta ptr3
        lda #>top_rows
        sta ptr3+1
        cpx #0
        beq ++
-       lda ptr3
        clc
        adc #ROW_LEN
        sta ptr3
        bcc +
        inc ptr3+1
+       dex
        bne -
++      rts

; fmt_row: "<rank> <score> <name>" from NETLINE as "rr. name             score" at ptr3
fmt_row
        ldy #ROW_LEN-2
        lda #CH_SPACE
-       sta (ptr3),y
        dey
        bpl -
        ldy #ROW_LEN-1
        lda #0
        sta (ptr3),y
        jsr line_dec                    ; the rank
        jsr num_to_dec
        lda numbuf+3
        cmp #"0"
        bne +
        lda #CH_SPACE
+       ldy #0
        sta (ptr3),y
        lda numbuf+4
        iny
        sta (ptr3),y
        lda #"."
        iny
        sta (ptr3),y
        jsr line_dec                    ; the score, right-aligned at the end
        jsr num_to_dec
        ldx #0
-       lda numbuf,x
        cmp #"0"
        bne +
        cpx #4
        beq +
        lda #CH_SPACE
        sta numbuf,x
        inx
        bne -
+       ldx #4
        ldy #ROW_LEN-2
-       lda numbuf,x
        sta (ptr3),y
        dey
        dex
        bpl -
        ldx nl_pos                      ; the name
        ldy #4
-       lda NETLINE,x
        beq +
        jsr ascii_scr
        sta (ptr3),y
        inx
        iny
        cpy #4+NAME_LEN
        bne -
+       rts

; ascii_scr: the ASCII character A as a screen code of the game's font
ascii_scr
        cmp #"_"
        beq as_sp
        cmp #"a"
        bcc +
        cmp #$7b
        bcs as_q
        sbc #$5f
        rts
+       cmp #"A"
        bcc +
        cmp #$5b
        bcs as_q
        sbc #$3f
        rts
+       cmp #"0"
        bcc +
        cmp #$3a
        bcc as_ok
        bcs as_q
+       cmp #"-"
        beq as_ok
        cmp #"."
        beq as_ok
as_sp   lda #CH_SPACE
as_ok   rts
as_q    lda #"?"
        rts

; daily: the day's map from the board, played, sent, and the day's list
daily
        jsr clear_screen
        jsr net_session
        bcs dl_off
        lda #<w_daily_cmd
        ldx #>w_daily_cmd
        jsr net_puts
        jsr net_eol
        bcs dl_fail
        jsr net_line
        bcs dl_fail
        lda #<w_daily_cmd
        ldx #>w_daily_cmd
        jsr line_is
        bcs dl_fail
        jsr line_dec
        bcs dl_fail
        sta day_lo
        stx day_hi
        ldx #0
-       stx dl_i
        jsr line_hexbyte
        bcs dl_fail
        ldx dl_i
        sta daily_lv,x
        inx
        cpx #LV_SIZE
        bne -
        jsr net_bye
        jmp dl_play
dl_fail jsr net_close
dl_off  jsr net_here
        bcs +
        jmp nl_off                      ; an Ultimate, but the board does not answer
+       jsr clear_screen
        lda #LGREY
        sta text_col
        lda #<txt_no_net
        sta ptr3
        lda #>txt_no_net
        sta ptr3+1
        ldy #11
        jsr print_centre
        lda #<txt_no_net2
        sta ptr3
        lda #>txt_no_net2
        sta ptr3+1
        ldy #12
        jsr print_centre
        jmp wait_fire
dl_play
        lda #<daily_lv
        sta ptr1
        lda #>daily_lv
        sta ptr1+1
        lda #<txt_daily
        sta level_label
        lda #>txt_daily
        sta level_label+1
        lda #<hud_blank
        sta status_label
        lda #>hud_blank
        sta status_label+1
        jsr music_stop
        jsr play_level
        jsr result_box
        lda quit
        beq +
        jmp wait_fire
+       lda day_lo
        sta nm_lo
        lda day_hi
        sta nm_hi
        lda #1
        jsr net_submit
        bcs +
        lda #1                          ; the day's list, after a look at the rank
        ldx #1
        jsr net_top
        php
        jsr net_bye
        plp
        bcs +
        jsr wait_fire
        lda #<txt_net_daily
        ldx #>txt_net_daily
        ldy #1
        jmp show_top
+       jmp wait_fire

; endless_net: sends the endless shift just played (map en_map)
endless_net
        jsr net_here
        bcs +
        lda en_map
        sta nm_lo
        lda #0
        sta nm_hi
        lda #0
        jsr net_submit
        bcs +
        jsr net_bye
+       rts

; net_lists: the network's lists and the code that links this machine to an account
net_lists
        jsr clear_screen
        jsr net_session
        bcc +
        jmp nl_off
+       jsr nl_fetch
        bcs nl_bad
        jsr net_bye
        lda #<txt_net_endless
        ldx #>txt_net_endless
        ldy #0
        jsr show_top
        lda key
        cmp #KEY_STOP
        beq +
        lda #<txt_net_daily
        ldx #>txt_net_daily
        ldy #1
        jsr show_top
        lda key
        cmp #KEY_STOP
        beq +
        jmp show_pair
+       rts
nl_bad  jsr net_close
nl_off  jsr clear_screen
        lda #LGREY
        sta text_col
        lda #<txt_no_reach
        sta ptr3
        lda #>txt_no_reach
        sta ptr3+1
        ldy #12
        jsr print_centre
        jmp wait_fire

; nl_fetch: today's number, both lists and the pairing code; C set when one did not come
nl_fetch
        lda #<w_daily_cmd               ; today's number for the daily list
        ldx #>w_daily_cmd
        jsr net_puts
        jsr net_eol
        bcs nf_fail
        jsr net_line
        bcs nf_fail
        lda #<w_daily_cmd
        ldx #>w_daily_cmd
        jsr line_is
        bcs nf_fail
        jsr line_dec
        sta day_lo
        stx day_hi
        lda #0
        ldx #0
        jsr net_top
        bcs nf_fail
        lda #1
        ldx #1
        jsr net_top
        bcs nf_fail
        lda #<w_pair
        ldx #>w_pair
        jsr net_puts
        jsr net_eol
        bcs nf_fail
        jsr net_line
        bcs nf_fail
        lda #<w_pair
        ldx #>w_pair
        jsr line_is
        bcs nf_fail
        ldy nl_pos
        ldx #0
-       lda NETLINE,y
        beq +
        jsr ascii_scr
        sta pair_code,x
        iny
        inx
        cpx #6
        bne -
+       lda #0
        sta pair_code,x
        clc
        rts
nf_fail sec
        rts

; show_top: the list of table Y under the title at A (low) / X (high)
show_top
        sty nt_tab
        sta ptr3
        stx ptr3+1
        jsr clear_screen
        lda #WHITE
        sta text_col
        ldy #2
        jsr print_centre
        lda #0
        sta nt_row
        ldx nt_tab
        lda top_count,x
        bne +
        lda #GREY
        sta text_col
        lda #<txt_empty
        sta ptr3
        lda #>txt_empty
        sta ptr3+1
        ldy #12
        jsr print_centre
        jmp wait_fire
+       sta nt_left
-       jsr row_ptr
        lda nt_row
        clc
        adc #6
        tay
        lda #WHITE
        sta text_col
        ldx #7
        jsr print
        inc nt_row
        dec nt_left
        bne -
        jmp wait_fire

; show_pair: the code to type on the board
show_pair
        jsr clear_screen
        lda #<page_pair
        sta ptr3
        lda #>page_pair
        sta ptr3+1
        lda #LGREY
        sta text_col
        ldy #5
--      sty sp_row
        jsr print_centre
        ldy #0                          ; the next line
-       lda (ptr3),y
        iny
        cmp #0
        bne -
        tya
        clc
        adc ptr3
        sta ptr3
        bcc +
        inc ptr3+1
+       ldy #0
        lda (ptr3),y
        cmp #PAGE_END
        beq +
        ldy sp_row
        iny
        jmp --
+       lda #YELLOW
        sta text_col
        lda #<pair_code
        sta ptr3
        lda #>pair_code
        sta ptr3+1
        ldy #11
        jsr print_centre
        jmp wait_fire
sp_row !byte 0

; the network's state
!source "lib/acmelib/core/c64/uci_vars.asm"
ns_new   !byte 0
nm_mode  !byte 0
nm_lo    !byte 0
nm_hi    !byte 0
nm_rank  !word 0
nt_tab   !byte 0
nt_row   !byte 0
nt_left  !byte 0
dl_i     !byte 0
day_lo   !byte 0
day_hi   !byte 0
en_map   !byte 0
