; Warp Junction - constants, memory map and zero page

; memory map (VIC bank 0, BASIC banked out)
SCREEN      = $0400
COLRAM      = $d800
CHARSET     = $3800
DATA        = $4000
COLOFF      = $d4                       ; (>COLRAM) - (>SCREEN)
!if COLOFF != (((>COLRAM) - (>SCREEN)) & $ff) { !error "COLOFF does not match the screen and colour RAM" }
MEM_GAME    = $1e                       ; screen $0400, characters $3800
!if MEM_GAME != (((SCREEN / $0400) << 4) | ((CHARSET / $0800) << 1)) { !error "MEM_GAME does not match" }
REPLAY      = $a000                     ; the flips of the game being played, 3 bytes each
REPLAY_END  = $b000
NETBUF      = $b000                     ; network lines in and out
BUF         = $c000                     ; the game state (outside the program file)

; the rules (tools/wj/sim)
H_LEN       = 160
V_LEN       = 92
GAP         = 4
SWITCH_TIME = 25
FLARE_SWITCH = 75
METER_MAX   = 48
MAX_SHIPS   = 48
MAX_PENDING = 9
FLARE_TICKS = 125
METEOR_TICKS = 63
FLARE_FIRST = 150
METEOR_FIRST = 200
FLARE_EVERY = 120
METEOR_EVERY = 120
NO_GATE     = $ff
MAX_LANES   = 9
MAX_GATES   = 20
T_NORMAL    = 0
T_COURIER   = 1
T_BARGE     = 2
PTS_NORMAL  = 10
PTS_COURIER = 25
PTS_BARGE   = 40
PTS_GREEN   = 15
RUNNING     = 0
WON         = 1
LOST        = 2
FLAG_FLARE  = 1
FLAG_METEOR = 2

; the level's bytes (tools/wj/sim/level.go)
LV_NH       = 0
LV_NV       = 1
LV_H        = 2
LV_V        = 6
LV_QUOTA    = 11
LV_IVSTART  = 13
LV_IVMIN    = 14
LV_RAMP     = 15
LV_JITTER   = 16
LV_TURN     = 17
LV_COURIER  = 18
LV_BARGE    = 19
LV_FLAGS    = 20
LV_LIMIT    = 21
LV_SEED     = 22
LV_STAR2    = 24
LV_STAR3    = 26
LV_SIZE     = 28

; the game state
s_used      = BUF
s_lane      = s_used + MAX_SHIPS
s_d         = s_lane + MAX_SHIPS
s_len       = s_d + MAX_SHIPS
s_type      = s_len + MAX_SHIPS
s_ng        = s_type + MAX_SHIPS
s_turn      = s_ng + MAX_SHIPS
s_wait      = s_turn + MAX_SHIPS
s_stop      = s_wait + MAX_SHIPS
s_pass      = s_stop + MAX_SHIPS
s_stamp     = s_pass + MAX_SHIPS
s_dlo       = s_stamp + MAX_SHIPS        ; where the ship is drawn: first cell, cells, first character, step
s_dhi       = s_dlo + MAX_SHIPS
s_dn        = s_dhi + MAX_SHIPS
s_dch       = s_dn + MAX_SHIPS
s_dstep     = s_dch + MAX_SHIPS
s_dcol      = s_dstep + MAX_SHIPS
l_axis      = s_dcol + MAX_SHIPS
l_len       = l_axis + MAX_LANES
l_n         = l_len + MAX_LANES          ; ships on the lane
l_ng        = l_n + MAX_LANES            ; gates on the lane
l_spawn     = l_ng + MAX_LANES
l_pend      = l_spawn + MAX_LANES
l_frozen    = l_pend + MAX_LANES
l_rc        = l_frozen + MAX_LANES       ; row of a horizontal lane, column of a vertical one
l_fwd       = l_rc + MAX_LANES           ; 1: east or south
l_dpend     = l_fwd + MAX_LANES          ; what the display shows
l_dfroz     = l_dpend + MAX_LANES
l_gates     = l_dfroz + MAX_LANES        ; 8 a lane
l_gpos      = l_gates + MAX_LANES * 8
l_ships     = l_gpos + MAX_LANES * 8     ; 32 a lane, the front ship first
g_open      = l_ships + MAX_LANES * 32
g_timer     = g_open + MAX_GATES
g_occ       = g_timer + MAX_GATES
g_meter     = g_occ + MAX_GATES
g_flare     = g_meter + MAX_GATES
g_q0        = g_flare + MAX_GATES
g_q1        = g_q0 + MAX_GATES
g_cour      = g_q1 + MAX_GATES
g_h         = g_cour + MAX_GATES
g_v         = g_h + MAX_GATES
g_row       = g_v + MAX_GATES
g_col       = g_row + MAX_GATES
g_dstate    = g_col + MAX_GATES
lvraw       = g_dstate + MAX_GATES       ; the level being played
STATE_END   = lvraw + LV_SIZE
!if STATE_END > $d000 { !error "the game state runs into the I/O area" }

; VIC-II
VIC_CR1     = $d011
VIC_RASTER  = $d012
VIC_SPREN   = $d015
VIC_CR2     = $d016
VIC_MEM     = $d018
VIC_IRQ     = $d019
VIC_IRQEN   = $d01a
VIC_BORDER  = $d020
VIC_BG      = $d021
CR1_ON      = $1b
CR1_OFF     = $0b
CR2_HIRES   = $08

; CIA
CIA1_PRA    = $dc00
CIA1_PRB    = $dc01
CIA1_ICR    = $dc0d
CIA2_ICR    = $dd0d

; SID
SID         = $d400
SID_V1      = SID
SID_V2      = SID + 7
SID_V3      = SID + 14
SID_VOL     = SID + 24

; KERNAL
IRQVEC      = $0314
SCNKEY      = $ff9f
GETIN       = $ffe4
SETLFS      = $ffba
SETNAM      = $ffbd
OPEN        = $ffc0
CLOSE       = $ffc3
CHKIN       = $ffc6
CHKOUT      = $ffc9
CLRCHN      = $ffcc
CHRIN       = $ffcf
CHROUT      = $ffd2
LOAD        = $ffd5
SAVE        = $ffd8
READST      = $ffb7
IRQ_EXIT    = $ea81
CPU_PORT    = $01
MAP_NOBASIC = $36
MAP_NORMAL  = $37
LAST_DEVICE = $ba

RASTER_BOT  = 250

; colours
BLACK = 0
WHITE = 1
RED = 2
CYAN = 3
PURPLE = 4
GREEN = 5
BLUE = 6
YELLOW = 7
ORANGE = 8
BROWN = 9
LRED = 10
DGREY = 11
GREY = 12
LGREEN = 13
LBLUE = 14
LGREY = 15

; screen codes of the character set (assets_src/charset.aseprite)
CH_SPACE    = 32
CH_ZERO     = 48
CH_EDGE_UP  = 64                        ; above a horizontal lane
CH_EDGE_DN  = 65
CH_EDGE_LT  = 66
CH_EDGE_RT  = 67
CH_PYLON    = 68                        ; 4 corners (TL TR BL BR) for open horizontal, open vertical, flipping
CH_STAR     = 80
CH_PLANET   = 84
CH_ARROW    = 88                        ; right, left, down, up
CH_METEOR   = 92
CH_FLARE    = 93
CH_BAR      = 94                        ; 5 steps, empty to full
CH_SHIP     = 100                       ; normal E W S N, courier E W S N
CH_BARGE    = 108                       ; E (2) W (2) S (2) N (2)
CH_QUARTER  = 116                       ; 16 quarter blocks
CH_CHECK    = 132
CH_GEN      = 140                       ; the shifted ship characters made at start
CH_GEN_END  = CH_GEN + 84

; zero page (BASIC is banked out)
ptr1        = $02
ptr2        = $04
ptr3        = $06
ptr4        = $08
lp          = $0a                       ; the ships of the lane being stepped
tp          = $0c                       ; the ships of a lane a ship turns onto
tmp1        = $0e
tmp2        = $0f
tmp3        = $10
tmp4        = $11
tmp5        = $12
tmp6        = $13
li          = $14                       ; the lane being stepped
kk          = $15                       ; the index of the ship on it
si          = $16                       ; the ship
lg          = $17                       ; li * 8
limit       = $18
stamp       = $19
frame       = $1a                       ; 2 bytes
score       = $1c                       ; 2 bytes
delivered   = $1e                       ; 2 bytes
rng         = $20                       ; 2 bytes
iv          = $22
rampcnt     = $23
flarecd     = $24
meteorcd    = $25
outcome     = $26
ngates      = $27
nlanes      = $28
ti          = $29
tg          = $2a
tpos        = $2b
jj          = $2c
mula        = $2d
mulb        = $2e
gi          = $2f
frame_flag  = $30
frame_count = $31                       ; 2 bytes
joy         = $33
joy_new     = $34
key         = $35
text_col    = $36
sp_col      = $37
rp          = $38                       ; 2 bytes: the next free byte of the replay
rflips      = $3a                       ; 2 bytes: flips recorded
cur_h       = $3c
cur_v       = $3d
blink       = $3e
mode        = $3f                       ; MODE_*
cur_gate    = $40
