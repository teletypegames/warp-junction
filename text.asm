; Warp Junction - the texts of the screens (screen codes, lowercase in the source)
;
; A page is a run of zero-terminated lines that ends with $ff; an empty line is a
; lone 0.

PAGE_END = $ff

txt_ttg      !scr "teletype games", 0
txt_presents !scr "presents", 0
txt_copy     !scr "(c) 2026 teletype games", 0

menu_items
        !scr "play campaign", 0
        !scr "endless shift", 0
        !scr "daily challenge", 0
        !scr "leaderboard", 0
        !scr "password", 0
        !scr "story", 0
        !scr "credits", 0
txt_music_on  !scr "music: on ", 0
txt_music_off !scr "music: off", 0
MENU_ITEMS = 8

page_story
        !scr "the story", 0
        !byte 0
        !scr "hyperspace lanes cross at the old", 0
        !scr "junction stations between the stars,", 0
        !scr "and each jump gate lets one lane", 0
        !scr "through at a time.", 0
        !byte 0
        !scr "you are the new dispatcher of the", 0
        !scr "kepler bridge. flip the gates, keep", 0
        !scr "the queues short: a gate that jams", 0
        !scr "shuts the whole junction down.", 0
        !byte 0
        !scr "couriers will not wait, barges are", 0
        !scr "long and slow, solar flares stiffen", 0
        !scr "the gates and meteor swarms stop", 0
        !scr "whole lanes. clear four star systems", 0
        !scr "and the orion belt is yours.", 0
        !byte 0
        !scr "joystick 2 or cursor keys: pick a gate", 0
        !scr "fire or space: flip it", 0
        !scr "run/stop: leave the junction", 0
        !byte PAGE_END

page_credits
        !scr "warp junction", 0
        !byte 0
        !scr "(c) 2026 teletype games", 0
        !byte 0
        !scr "mr.zero - tasnadi zsolt", 0
        !scr "mr.one - tari balazs", 0
        !scr "mr.two - timar zoltan", 0
        !scr "mr.three - mezo bela", 0
        !scr "mr.four - balint bence", 0
        !byte 0
        !scr "inspired by the original", 0
        !scr "traffic (1984)", 0
        !scr "published by quicksilva", 0
        !byte 0
        !scr "special thanks to", 0
        !scr "nagy csaba", 0
        !scr "and the whole novotrade team", 0
        !byte 0
        !scr "warning: this game was", 0
        !scr "written by an ai", 0
        !byte PAGE_END

txt_select    !scr "choose a junction", 0
txt_sel_help  !scr "fire: start   run/stop: menu", 0
txt_locked    !scr "-", 0
txt_quota     !scr "ships to clear:", 0
txt_cleared   !scr "junction cleared", 0
txt_jammed    !scr "junction jammed", 0
txt_left      !scr "you left the junction", 0
txt_score     !scr "score", 0
txt_best      !scr "best", 0
txt_stars     !scr "stars", 0
txt_password  !scr "password for the next system:", 0
txt_all_clear !scr "all four systems are clear!", 0
txt_fire      !scr "press fire", 0
txt_enter_pw  !scr "enter a password", 0
txt_pw_ok     !scr "the system is open", 0
txt_pw_bad    !scr "no such password", 0
txt_shift     !scr "endless shift", 0
txt_shift_end !scr "the shift is over", 0
txt_new_best  !scr "a place on the board! your initials:", 0
txt_board     !scr "leaderboard", 0
txt_board_loc !scr "this machine - endless shift", 0
txt_no_net    !scr "the daily challenge needs the network:", 0
txt_no_net2   !scr "a c64 ultimate with its network on", 0
txt_no_reach  !scr "the junction network does not answer", 0
txt_calling   !scr "calling the junction network...", 0
txt_rank      !scr "network rank:", 0
txt_unsent    !scr "the score stays on this machine", 0
txt_daily     !scr "daily", 0
txt_net_daily !scr "network - today's challenge", 0
txt_net_endless !scr "network - endless shift", 0
txt_empty     !scr "no games on this list yet", 0
txt_board_net !scr "fire: back   n: the network's lists", 0
page_pair
        !scr "to put your account's name", 0
        !scr "on the network's lists, call", 0
        !scr "warp junction bbs", 0
        !scr "(telnet teletypegames.org 2339),", 0
        !scr "choose 'link my game' and type:", 0
        !byte PAGE_END
txt_level     !scr "junction  -", 0
