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

UCI_CTRL    = $df1c                     ; control (write) and status (read)
UCI_CMD     = $df1d                     ; command bytes; reads $c9 when turned on
UCI_RESP    = $df1e
UCI_STAT    = $df1f
UCI_ID      = $c9
U_PUSH      = $01
U_ACC       = $02
U_ABORT     = $04
U_CLRERR    = $08
U_STATE     = $30
U_BUSY      = $10
U_MORE      = $30
U_ERROR     = $08
U_ABORTP    = $04
U_ACCEPTED  = $02
T_NET       = $03                       ; the network target
N_OPEN      = $07
N_CLOSE     = $09
N_READ      = $10
N_WRITE     = $11

NET_PORT    = 2339
NET_WAIT    = 250                       ; frames of patience for an answer
NET_CHUNK   = 120                       ; bytes a write
NET_READMAX = 200                       ; bytes a read
NETOUT      = NETBUF                    ; what goes out next
NETRAW      = NETBUF + $100             ; the packet of the last command
NETIN       = NETBUF + $200             ; bytes read, not taken yet
NETLINE     = NETBUF + $300             ; the line in hand, 0 at its end

IAC         = $ff
TN_SB       = $fa
TN_SE       = $f0
TN_WILL     = $fb

; net_here: C set when there is no Command Interface
net_here
        lda UCI_CMD
        cmp #UCI_ID
        bne +
        clc
        rts
+       sec
        rts

; uci_wait: waits while the Ultimate is busy; A = its state, C set when it never answered
uci_wait
        lda frame_count
        sta nw_t
-       lda UCI_CTRL
        and #U_STATE
        cmp #U_BUSY
        bne +
        lda frame_count
        sec
        sbc nw_t
        cmp #NET_WAIT
        bcc -
        sec
        rts
+       clc
        rts

; uci_reset: back to idle whatever was left half done
uci_reset
        lda #U_CLRERR
        sta UCI_CTRL
        ldx #0
-       lda UCI_CTRL
        and #U_STATE
        beq ++
        cmp #U_BUSY
        beq +
        lda #U_ABORT
        sta UCI_CTRL
        ldy #0
--      lda UCI_CTRL
        and #U_ABORTP
        beq +++
        dey
        bne --
+++     lda #U_ACC
        sta UCI_CTRL
+       dex
        bne -
++      rts

; uci_begin: the Ultimate idle and ready for a command; then the bytes go to UCI_CMD
uci_begin
        jsr uci_wait
        bcs +
        cmp #0
        beq ++
+       jsr uci_reset
++      lda UCI_CTRL
        and #U_ERROR
        beq +
        lda #U_CLRERR
        sta UCI_CTRL
+       rts

; uci_go: pushes the command, reads the first packet (data to NETRAW, nr_len bytes; the
; status's first two characters to nstat) and releases it. C set when nothing answered.
uci_go
        lda #"9"
        sta nstat
        sta nstat+1
        lda #0
        sta nr_len
        lda #U_PUSH
        sta UCI_CTRL
        lda UCI_CTRL
        and #U_ERROR
        beq +
        lda #U_CLRERR
        sta UCI_CTRL
        sec
        rts
+       jsr uci_wait
        bcs ug_fail
        cmp #0
        beq ug_fail
        sta ug_state
        ldx #0
-       lda UCI_CTRL                    ; the data
        bpl +
        lda UCI_RESP
        cpx #$ff
        bcs -
        sta NETRAW,x
        inx
        bne -
+       stx nr_len
        ldy #0
-       bit UCI_CTRL                    ; the status text
        bvc +
        lda UCI_STAT
        cpy #2
        bcs -
        sta nstat,y
        iny
        bne -
+       lda ug_state
        cmp #U_MORE
        bne +
        jsr uci_reset                   ; more than we asked for: stop it
        clc
        rts
+       lda #U_ACC
        sta UCI_CTRL
        ldx #0
-       lda UCI_CTRL
        and #U_ACCEPTED
        beq +
        dex
        bne -
+       clc
        rts
ug_fail
        jsr uci_reset
        sec
        rts

; uci_ok: C clear when the status says success ("00" or "01")
uci_ok
        lda nstat
        cmp #"0"
        bne +
        lda nstat+1
        cmp #"2"
        rts
+       sec
        rts

; net_open: calls the board and waits for its WJ1 READY; C set when it could not
net_open
        jsr net_here
        bcs no_open
        lda #0
        sta net_up
        sta nout_len
        sta nin_len
        sta nin_pos
        jsr uci_begin
        lda #T_NET
        sta UCI_CMD
        lda #N_OPEN
        sta UCI_CMD
        lda #<NET_PORT
        sta UCI_CMD
        lda #>NET_PORT
        sta UCI_CMD
        ldx #0
-       lda net_host,x
        sta UCI_CMD
        beq +
        inx
        bne -
+       jsr uci_go
        bcs no_open
        jsr uci_ok
        bcs no_open
        lda nr_len
        beq no_open
        lda NETRAW
        sta net_sock
        lda #1
        sta net_up
        ldx #0                          ; the protocol's name, before anything else
-       lda net_env,x
        jsr net_putc
        inx
        cpx #net_env_end - net_env
        bne -
        jsr net_flush
        lda #4                          ; the board's first lines: READY among them
        sta no_tries
-       jsr net_line
        bcs no_fail
        lda #<w_ready
        ldx #>w_ready
        jsr line_is
        bcc +
        dec no_tries
        bne -
no_fail jsr net_close
no_open sec
+       rts

; net_close: hangs up
net_close
        lda net_up
        beq +
        lda #0
        sta net_up
        jsr uci_begin
        lda #T_NET
        sta UCI_CMD
        lda #N_CLOSE
        sta UCI_CMD
        lda net_sock
        sta UCI_CMD
        jsr uci_go
+       rts

; net_putc: A to the line going out (sent in chunks); keeps X and Y
net_putc
        stx np_x
        ldx nout_len
        sta NETOUT,x
        inx
        stx nout_len
        cpx #NET_CHUNK
        bcc +
        sty np_y
        jsr net_flush
        ldy np_y
+       ldx np_x
        rts

; net_flush: sends what is waiting; C set (and the line down) when the write failed
net_flush
        lda nout_len
        beq +
        lda net_up
        beq ++
        jsr uci_begin
        lda #T_NET
        sta UCI_CMD
        lda #N_WRITE
        sta UCI_CMD
        lda net_sock
        sta UCI_CMD
        ldx #0
-       lda NETOUT,x
        sta UCI_CMD
        inx
        cpx nout_len
        bne -
        lda #0
        sta nout_len
        jsr uci_go
        bcs ++
        jsr uci_ok
        bcs ++
+       clc
        rts
++      lda #0
        sta net_up
        sta nout_len
        sec
        rts

; net_eol: ends the command line and sends it
net_eol
        lda #13
        jsr net_putc
        lda #10
        jsr net_putc
        jmp net_flush

; net_puts: the ASCII text at A (low) / X (high), 0 at its end
net_puts
        sta ptr4
        stx ptr4+1
        ldy #0
-       lda (ptr4),y
        beq +
        jsr net_putc
        iny
        bne -
+       rts

; net_putdec: the number in A (low) / X (high) in decimal
net_putdec
        jsr num_to_dec                  ; the digits' screen codes are their ASCII codes
        ldy #0
-       lda numbuf,y
        cmp #"0"
        bne +
        iny
        cpy #4
        bne -
+
-       lda numbuf,y
        jsr net_putc
        iny
        cpy #5
        bne -
        rts

; net_puthex: A as two hex digits
net_puthex
        pha
        lsr
        lsr
        lsr
        lsr
        jsr +
        pla
        and #$0f
+       tax
        lda net_hex,x
        jmp net_putc

; net_space: a space between the words of a command
net_space
        lda #" "
        jmp net_putc

; net_getc: the next byte from the board in A; C set when none came in time
net_getc
        ldx nin_pos
        cpx nin_len
        bcs +
        lda NETIN,x
        inc nin_pos
        clc
        rts
+       lda net_up
        bne +
        sec
        rts
+       lda frame_count
        sta ng_t
ng_again
        jsr uci_begin
        lda #T_NET
        sta UCI_CMD
        lda #N_READ
        sta UCI_CMD
        lda net_sock
        sta UCI_CMD
        lda #NET_READMAX
        sta UCI_CMD
        lda #0
        sta UCI_CMD
        jsr uci_go
        bcs ng_lost
        jsr uci_ok
        bcs ng_wait                     ; "no data" yet
        lda nr_len
        cmp #3
        bcc ng_wait
        lda NETRAW+1
        cmp #$ff
        beq ng_wait
        ora NETRAW
        beq ng_lost                     ; 0: the board hung up
        lda NETRAW                      ; the bytes after the count
        clc
        adc #2
        cmp nr_len
        bcc +
        lda nr_len
+       sta ng_end
        ldx #2
        ldy #0
-       lda NETRAW,x
        sta NETIN,y
        iny
        inx
        cpx ng_end
        bne -
        sty nin_len
        lda #0
        sta nin_pos
        jmp net_getc
ng_wait
        jsr wait_frame
        lda frame_count
        sec
        sbc ng_t
        cmp #NET_WAIT
        bcc ng_again
ng_lost
        lda #0
        sta net_up
        sec
        rts

; net_line: the next line that is not empty into NETLINE (telnet negotiation and
; carriage returns left out); C set when none came
net_line
        lda #0
        sta nl_n
nl_next jsr net_getc
        bcs nl_fail
        cmp #IAC
        beq nl_iac
        cmp #13
        beq nl_next
        cmp #10
        beq nl_end
        ldx nl_n
        cpx #$ff
        bcs nl_next
        sta NETLINE,x
        inc nl_n
        jmp nl_next
nl_end  lda nl_n
        beq nl_next
        tax
        lda #0
        sta NETLINE,x
        sta nl_pos
        clc
        rts
nl_iac  jsr net_getc                    ; IAC: a command, an option, or a subnegotiation
        bcs nl_fail
        cmp #TN_SB
        beq nl_sb
        cmp #TN_WILL
        bcc nl_next
        jsr net_getc
        bcs nl_fail
        jmp nl_next
nl_sb   jsr net_getc
        bcs nl_fail
        cmp #IAC
        bne nl_sb
        jsr net_getc
        bcs nl_fail
        cmp #TN_SE
        bne nl_sb
        jmp nl_next
nl_fail rts

; line_is: C clear when the line starts with the word at A (low) / X (high); nl_pos is then past it
line_is
        sta ptr4
        stx ptr4+1
        ldy #0
-       lda (ptr4),y
        beq +
        cmp NETLINE,y
        bne ++
        iny
        bne -
+       lda NETLINE,y
        beq +
        cmp #" "
        bne ++
        iny
+       sty nl_pos
        clc
        rts
++      sec
        rts

; line_dec: the decimal number at nl_pos in A (low) / X (high), nl_pos past it and its space;
; C set when there is no digit
line_dec
        lda #0
        sta ld_lo
        sta ld_hi
        sta ld_n
        ldy nl_pos
-       lda NETLINE,y
        sec
        sbc #"0"
        cmp #10
        bcs +
        sta ld_d
        lda ld_lo                       ; * 10 + the digit
        ldx ld_hi
        asl ld_lo
        rol ld_hi
        asl ld_lo
        rol ld_hi
        clc
        adc ld_lo
        sta ld_lo
        txa
        adc ld_hi
        sta ld_hi
        asl ld_lo
        rol ld_hi
        lda ld_lo
        clc
        adc ld_d
        sta ld_lo
        bcc ++
        inc ld_hi
++      inc ld_n
        iny
        bne -
+       jsr skip_space
        lda ld_n
        beq ++
        lda ld_lo
        ldx ld_hi
        clc
        rts
++      sec
        rts

; skip_space: nl_pos (from Y) past a space
skip_space
        lda NETLINE,y
        cmp #" "
        bne +
        iny
+       sty nl_pos
        rts

; line_hexbyte: the two hex digits at nl_pos in A, nl_pos past them; C set when they are not
line_hexbyte
        ldy nl_pos
        jsr hex_nibble
        bcs +
        asl
        asl
        asl
        asl
        sta lh_hi
        iny
        jsr hex_nibble
        bcs +
        ora lh_hi
        iny
        sty nl_pos
        clc
+       rts
hex_nibble
        lda NETLINE,y
        sec
        sbc #"0"
        cmp #10
        bcc +
        sbc #$31                        ; "a" - "0"
        cmp #6
        bcs ++
        adc #10
+       clc
++      rts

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
net_up   !byte 0
net_sock !byte 0
nr_len   !byte 0
nstat    !byte 0, 0
ug_state !byte 0
nw_t     !byte 0
ng_t     !byte 0
ng_end   !byte 0
nout_len !byte 0
nin_len  !byte 0
nin_pos  !byte 0
np_x     !byte 0
np_y     !byte 0
no_tries !byte 0
nl_n     !byte 0
nl_pos   !byte 0
ld_lo    !byte 0
ld_hi    !byte 0
ld_d     !byte 0
ld_n     !byte 0
lh_hi    !byte 0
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
