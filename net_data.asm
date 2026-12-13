; Warp Junction - the data of the network: the board's address, the protocol's words, the lists

NAME_LEN    = 16                        ; the letters of a name on a list
ROW_LEN     = 27                        ; "rr. name             score" and its 0

!ifdef NETHOST {
net_host    !source "nethost.asm"       ; !text "...", 0 in a folder given with -I (a test board)
} else {
net_host    !text "teletypegames.org", 0
}
net_env     !byte IAC, TN_SB, 39, 2, 3  ; NEW-ENVIRON INFO USERVAR
            !text "RUBBS_MACHINE"
            !byte 1                     ; VALUE
            !text "WJ1"
            !byte IAC, TN_SE
net_env_end
!source "lib/acmelib/core/c64/uci_hex.asm"

w_ready     !text "WJ1 READY", 0
w_hello     !text "HELLO ", 0
w_ok        !text "OK", 0
w_daily_cmd !text "DAILY", 0
w_submit    !text "SUBMIT ", 0
w_endless   !text "ENDLESS", 0
w_daily     !text "DAILY", 0
w_score     !text "SCORE", 0
w_top       !text "TOP", 0
w_top_cmd   !text "TOP ", 0
w_pair      !text "PAIR", 0
w_bye       !text "BYE", 0

ns_tok      !fill TOKEN_LEN, 0
daily_lv    !fill LV_SIZE, 0
top_count   !byte 0, 0
top_rows    !fill TOP_N * 2 * ROW_LEN, 0
pair_code   !fill 7, 0
