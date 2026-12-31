; ---------------------------------------------------------------------------
;  F L A S H O V E R          a demo in eleven scenes for the Commodore 16
;  7501/8501 + TED, stock 16 KB, PAL.  64tass syntax.
;
;  $0002-$00ff variables      $0300 sine, $0400-$05ff multiplication
;  $0200, $0600-$07ff scene   $0800-$1dff pictures, character sets, scene data
;  $1e08-      all code: every scene stays in memory and runs where it lies
; ---------------------------------------------------------------------------
        .cpu "6502"
        .enc "rom"
        .cdef "  ",$20
        .cdef "az",1
        .cdef "09",$30
        .cdef "..",$2e
        .cdef "!!",$21
        .cdef "--",$2d
        .cdef "++",$2b
        .cdef ",,",$2c
        .cdef "''",$27
        .cdef "::",$3a
        .weak
FIRSTSC = 0
        .endweak

sine    = $0300                 ; 63*sin, signed
sqt     = $0400                 ; x*x/128, x signed, two copies
P2      = $0200
P6      = $0600
P7      = $0700
colram  = $0800
screen  = $0c00
CSA     = $1000
CSB     = $1800
BLANK   = 192

BOTLINE = 207

        .virtual $02
p       .word ?
q       .word ?
r       .word ?
s       .word ?
t       .byte ?
t2      .byte ?
t3      .byte ?
t4      .byte ?
t5      .byte ?
; interrupt side
frames  .byte ?
kvec    .word ?                 ; kernel of this scene, 0 = none
klin    .byte ?                 ; its raster line, low byte
klih    .byte ?                 ; $02, or $03 for lines above 255
s13     .byte ?                 ; character base, set in the border
rom12   .byte ?                 ; 4 = characters come from ROM
kick    .byte ?                 ; 15 on a kick, then counts down
snare   .byte ?
done    .byte ?
scn     .byte ?                 ; scene the main loop is in
msc     .byte ?                 ; scene the music is in
barleft .byte ?
bar     .byte ?                 ; bar in this scene
step    .byte ?
mt      .byte ?
mp      .word ?                 ; voice 1 pattern
dp      .word ?                 ; voice 2 pattern
croot   .byte ?
cmin    .byte ?
v1n     .byte ?
v1f     .byte ?                 ; flags of the note
v1t     .byte ?                 ; frames since it began
v2k     .byte ?                 ; 0 off 1 kick 2 snare 3 hat 4 tone
v2t     .byte ?
v2n     .byte ?
ig      .byte ?
ix      .byte ?
kx      .byte ?
ka      .byte ?
; 3D
pc1     .word ?
pn1     .word ?                 ; -cos
ps1     .word ?
pm1     .word ?                 ; -sin
pc2     .word ?
pn2     .word ?
ps2     .word ?
pm2     .word ?
pk      .word ?
pkm     .word ?
rx      .byte ?
ry      .byte ?
rz      .byte ?
rxo     .byte ?
buf     .byte ?                 ; $10 or $18: the hidden picture
ang1    .byte ?
ang2    .byte ?
cnt     .byte ?
cnt2    .byte ?
pat     .byte ?,?
ymin    .byte ?
ymax    .byte ?
ex      .byte ?
ey      .byte ?
fx      .byte ?
fy      .byte ?
edx     .byte ?
edy     .byte ?
err     .byte ?
fi      .byte ?
seed    .byte ?
seed2   .byte ?
time    .byte ?                 ; scene's own counters
time2   .byte ?
u0      .byte ?
u1      .byte ?
u2      .byte ?
u3      .byte ?
u4      .byte ?
u5      .byte ?
u6      .byte ?
u7      .byte ?
u8      .byte ?
loops   .byte ?
tb      .fill 16
clhi    .byte ?                 ; rows that flip clears: from, down to but not
cllo    .byte ?
krow    .byte ?                 ; rows of the reflection to come
fsx     .byte ?                 ; X, kept by flik
ZTAB
        .endv

wline   .macro
-       lda $ff1d
        cmp #\1
        bcc -
        .endm

* = ORG
; the texts and two small tables live at the bottom of the stack
txtsrc  .logical $0100
text1   .text " flashover  eleven scenes  16 kilobytes  no sprites  "
        .byte 0
text2   .text "you have seen a commodore 16 with nothing added... "
        .text "code, graphics and music in eight kilobytes... "
        .text "again...   "
        .byte 0
; Obsidian's reflection fades: two colours for every row, from the bottom up
F16     .byte $16,0,0,0,$06,$06,$06,$06, $12,0,0,0,$02,$02,$02,$02
F17     .byte $46,0,$06,$06,$26,$26,$26,$26, $48,0,$02,$02,$28,$28,$28,$28
        .here
txtend
        .cerror txtend-txtsrc>$c4,"texts too long"
        .cerror *>ORG+$100
* = ORG+$100
; ---- once only; overwritten by the first picture ---------------------------
start   sei
        ldx #$ff
        txs
        sta $ff3f
        ldx #2
        lda #0
-       sta 0,x
        inx
        bne -
        ldx #ztend-ztsrc
-       lda ztsrc-1,x
        sta ZTAB-1,x
        dex
        bne -
        ldx #txtend-txtsrc
-       lda txtsrc-1,x
        sta @w $0100-1,x
        dex
        bne -
        ldx #0                  ; sine from a quarter of it
        ldy #64
-       lda quart,x
        sta sine,x
        sta sine+64,y
        eor #$ff
        clc
        adc #1
        sta sine+128,x
        sta sine+192,y
        inx
        dey
        bne -
        lda #63                 ; the two tips
        sta sine+64
        lda #-63
        sta sine+192
        lda #0
        sta sine
        sta sine+128
        sta p                   ; squares
        sta q
        sta q+1
        ldx #0
        ldy #0
-       lda q                   ; q = x*x; q*2+128 -> high byte
        asl a
        sta t
        lda q+1
        rol a
        sta t2
        lda t
        bpl +
        inc t2
+       lda t2
        sta sqt,x
        sta sqt+256,x
        cpx #0
        beq +
        sta sqt,y
        sta sqt+256,y
+       txa
        sec
        rol a                   ; 2x+1
        clc
        adc q
        sta q
        bcc +
        inc q+1
+       dey
        inx
        bpl -
        lda #<botirq
        sta $fffe
        lda #>botirq
        sta $ffff
        lda #$a5
        sta seed
        lda #FIRSTSC
        sta scn
        sta msc
        lda #0
        sta $ff0e
        sta $ff0f
        sta $ff11
        lda #$ff
        sta $ff0c
        sta $ff0d
        lda #$d0
        sta s13
        lda #4
        sta rom12
        lda #1
        sta mt
        jsr section
        lda #BOTLINE
        sta $ff0b
        lda #$02
        sta $ff0a
        lda #$ff
        sta $ff09
        jmp main
quart   .char 0,2,3,5,6,8,9,11,12,14,15,17,18,20,21,23,24,25,27,28,30,31,32,34
        .char 35,36,38,39,40,41,42,43,45,46,47,48,49,50,51,52,52,53,54,55,56
        .char 56,57,58,58,59,59,60,60,61,61,61,62,62,62,63,63,63,63,63
; small tables of some scenes; they live in the zero page
ztsrc   .logical ZTAB
barsp   .byte 1,2,3,4,5,3
barph   .byte 0,13,29,47,66,91
barcl   .byte $02,$08,$07,$0a,$02,$09
barsh   .byte $00,$00,$10,$10,$20,$10,$20,$30,$40,$30,$40,$50,$60,$50,$60,$70
        .byte $70,$60,$50,$60,$50,$40,$30,$40,$30,$20,$10,$20,$10,$10,$00,$00,$ff
membr   .byte 0,$42,$42,$42,$42,$42,$42,$52,$52,$52,$58,$58,$58,$58,$68,$68,$67
        .byte $67,$77,$77,$77,$71,$71,$71,$71
vchr    .byte $77,$ff,$dd,$ff,$77,$ff,$dd,$ff, $aa,$55,$aa,$55,$aa,$55,$aa,$55
        .byte $88,$00,$22,$00,$88,$00,$22,$00
        .byte 0,0,0,0,0,0,0,0     ; the deepest: nothing
        .cerror *>$100,"zero page full"
        .here
ztend
        .cerror *>$1e00,"once-only code too long"

* = $1e00
        .fill 8,0               ; character 192 of the second set: blank
; ---------------------------------------------------------------------------
main    cli
        ldx scn
        cpx #NSC
        bcc +
        ldx #0
        stx scn
        inc loops
+       lda #0
        sta done
        sta time
        sta time2
        sta u0
        sta u1
        tay
-       lda sqt,y               ; Ember wave borrows the second copy
        sta sqt+$100,y
        iny
        bne -
        lda inil,x
        sta p
        lda inih,x
        sta p+1
        jsr callp
        ldx scn
        lda frml,x
        sta _j+1
        lda frmh,x
        sta _j+2
_f
_j      jsr $ffff
        lda done
        beq _f
        jsr blackout
        inc scn
        jmp main
callp   jmp (p)

; ---- wait for the next frame ----------------------------------------------
vs      lda frames
-       cmp frames
        beq -
        rts

; ---- picture off, all black, normal registers -----------------------------
blackout
        jsr vs
        lda #0
        sta kvec+1
        sta rom12
        jsr vs
        lda #$0b
        sta $ff06
        lda #$98
        sta $ff07
        lda #$08
        sta $ff14
        lda #0
        ldx #4
-       sta $ff15,x
        dex
        bpl -
        rts
show    jsr vs
        lda #$1b
        sta $ff06
        rts

; ---- set kernel A/X (low/high) at line Y; below 64 it means 256+Y ----------------
setkern sei
        sta kvec
        stx kvec+1
        lda #$02
        cpy #64
        bcs +
        lda #$03
+       sta klih
        sty klin
        cli
        rts

; ---- fill colours with A; screen with X -----------------------------------
fillcol ldy #0
-       sta colram,y
        sta colram+$100,y
        sta colram+$200,y
        sta colram+$300,y
        iny
        bne -
        rts
fillscr ldy #0
-       sta screen,y
        sta screen+$100,y
        sta screen+$200,y
        sta screen+$300,y       ; (the last 24 are seen after a mirror)
        iny
        bne -
        rts
; ---- clear pages $10-$1d ---------------------------------------------------
clrwork lda #$10
        ldx #14
clrpg   sta p+1
        lda #0
        sta p
        tay
-       sta (p),y
        iny
        bne -
        inc p+1
        dex
        bne -
        rts

; ---- a page of (sine+64)/16, with the bits in A set -----------------------
SWAY    = $1700
mksway  sta t
        ldx #0
-       lda sine,x
        clc
        adc #64
        lsr a
        lsr a
        lsr a
        lsr a
        ora t
        sta SWAY,x
        inx
        bne -
        rts

rnd     lda seed
        asl a
        bcc +
        eor #$1d
+       sta seed
        lda seed2               ; and a second, unrelated one on top
        asl a
        asl a
        adc seed2
        adc #$3b
        sta seed2
        eor seed
        rts

; ---------------------------------------------------------------------------
;  interrupts
; ---------------------------------------------------------------------------
botirq  pha
        txa
        pha
        tya
        pha
        lda $ff09
        sta $ff09
        lda s13
        sta $ff13
        inc frames
        lda kick
        beq +
        dec kick
+       lda snare
        beq +
        dec snare
+       jsr music
        lda kvec+1
        beq kout
        sta $ffff
        lda kvec
        sta $fffe
        lda klih
        sta $ff0a
        lda klin
        sta $ff0b
kout    pla
        tay
        pla
        tax
        pla
        rti
; every kernel ends here
kend    lda #<botirq
        sta $fffe
        lda #>botirq
        sta $ffff
        lda #$02
        sta $ff0a
        lda #BOTLINE
        sta $ff0b
        lda $ff09
        sta $ff09
        jmp kout

; Called from a kernel that starts in the lower border: takes out the jitter
; of the interrupt with the TED's own horizontal counter, lets the TED fetch
; one row of characters in lines 0 and 1, and comes back at a fixed cycle
; just before line 3 ends.  From there no line is ever a bad one.
ksync   lda #$18                ; row fetch in lines 0 and 1
        sta $ff06
        lda $ff1e
        lsr a
        and #$1f
        sta _b+1
        clv
_b      bvc *
        .fill 30,$c9
        .byte $c5,$ea
        ldx #SYNCW
-       dex
        bne -
        lda #$1d
        sta $ff06
        rts
dly12   rts

; ---------------------------------------------------------------------------
;  colours fetched every four lines: 40 x 50 blocks out of two colour maps
; ---------------------------------------------------------------------------
flik    pha
        lda #$10
        sta $ff14
        lda #$1f
        sta $ff06
        lda $ff09
        sta $ff09
        stx fsx
        ldx $ff0b
        lda #$08
-       cpx $ff1d
        bcs -
        sta $ff14               ; colours are in: back to the real screen
        txa                     ; The TED fetches characters on the next line,
        ldx fsx                 ; the same ones again.  To prevent that $ff06
        adc #7+1                ; would have to change within two cycles, and
        cmp #200                ; a real TED does not always play along.
        bcs +                   ; (carry is clear above)
        sta $ff0b
        lda #$1b
_w      sta $ff06
        pla
        rti
+       lda #$1b
        sta $ff06
        lda #<botirq
        sta $fffe
        lda #>botirq
        sta $ffff
        lda #BOTLINE
        sta $ff0b
        lda $ff09
        sta $ff09
        pla
        rti
fliset  jsr blackout
        lda #$88
        sta $ff07
        ldx #0                  ; character 0 is solid, and so are the others,
        lda #$ff                ; in case the TED picks a wrong one
-       sta CSB,x
        sta CSB+$100,x
        sta CSB+$200,x
        sta CSB+$300,x
        inx
        bne -
        lda #$18
        sta s13
        lda #0
        jsr fillscr
        lda #0
        jsr fillcol
        tay
-       sta $1000,y
        sta $1100,y
        sta $1200,y
        sta $1300,y
        iny
        bne -
        jsr show
        lda #<flik
        ldx #>flik
        ldy #6
        jsr setkern
        lda #2
        sta klih
        rts
