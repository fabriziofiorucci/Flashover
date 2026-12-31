ORG     = $1b00
        .include "core.asm"
        .include "music.asm"
        .include "bigchr.asm"
        .include "scenes1.asm"
        .include "scenes2.asm"
        .include "scenes3.asm"
NSC     = 11
        .weak
KLINE   = 52
SYNCW   = 102
OBW2    = 1
OBN2    = 2
OBW3    = 8
OBN4    = 4
OBN5    = 4
        .endweak
scenes  = (i_melt,i_erup,i_magm,i_spar,i_obsi,i_embe,i_twis,i_vent,i_fire,i_curt,i_aftr)
framel  = (f_melt,f_erup,f_magm,f_spar,f_obsi,f_embe,f_twis,f_vent,f_fire,f_curt,f_aftr)
inil    .byte <scenes
inih    .byte >scenes
frml    .byte <framel
frmh    .byte >framel
        .cerror *>$3ffe,"out of memory"
