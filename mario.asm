[org 0x0100]


        jmp     main

; named constants
SCREEN_W        equ 320
SCREEN_H        equ 200
TILE            equ 16
MAP_W           equ 60
MAP_H           equ 12
MAP_SIZE        equ MAP_W*MAP_H
WORLD_W         equ MAP_W*TILE
CAM_MAX         equ WORLD_W-SCREEN_W
CAM_FOLLOW      equ 160
MARIO_MAX_X     equ WORLD_W-TILE
FB_PARAS        equ 0FA0h
MAP_BOTTOM      equ MAP_H*TILE
START_X         equ 32
START_FEET_Y    equ 160
POLE_COL        equ 57
CLOUD_COUNT     equ 9

C_BLACK         equ 0
C_SKY           equ 1
C_RED           equ 2
C_SKIN          equ 3
C_DKBROWN       equ 4
C_BROWN         equ 5
C_GOLD          equ 6
C_GREEN         equ 7
C_DKGREEN       equ 8
C_WHITE         equ 9
C_GRAY          equ 10
C_BLUE          equ 11
C_GOOMBA        equ 12
C_TAN           equ 13
C_YELLOW        equ 14
C_OUTLINE       equ 15

SC_ESC          equ 01h
SC_P            equ 19h
SC_ENTER        equ 1Ch
SC_SHIFT        equ 2Ah
SC_SPACE        equ 39h
SC_UP           equ 48h
SC_LEFT         equ 4Bh
SC_RIGHT        equ 4Dh
SC_DOWN         equ 50h
SC_F1           equ 3Bh
SC_F2           equ 3Ch
SC_F3           equ 3Dh
SC_F4           equ 3Eh

ST_TITLE        equ 0
ST_PLAYING      equ 1
ST_PAUSED       equ 2
ST_DYING        equ 3
ST_LIFELOST     equ 4
ST_WINSEQ       equ 5
ST_LEVELDONE    equ 6
ST_GAMEOVER     equ 7
ST_EXIT         equ 8

T_SKY           equ 0
T_GROUND        equ 1
T_BRICK         equ 2
T_QCOIN         equ 3
T_QMUSH         equ 4
T_EMPTY         equ 5
T_PIPE_TL       equ 6
T_PIPE_TR       equ 7
T_PIPE_BL       equ 8
T_PIPE_BR       equ 9
T_STAIR         equ 10
T_COIN          equ 11
T_POLE          equ 12

WALK_ACC        equ 0020h
BRAKE_ACC       equ 0040h
FRICTION        equ 0010h
WALK_MAX        equ 0180h
RUN_MAX         equ 0280h
GRAVITY         equ 0040h
JUMP_V          equ 0FA80h
JUMP_CUT        equ 0FE00h
MAX_FALL        equ 0400h
STOMP_BOUNCE    equ 0FD00h
STOMP_BOUNCE_HI equ 0FB00h
DEATH_HOP       equ 0FB20h
GOOMBA_EDGE_TURN equ 1
GOOMBA_SPEED    equ 0080h
KOOPA_SPEED     equ 00C0h
SHELL_SPEED     equ 0300h
MUSH_SPEED      equ 0100h

START_LIVES     equ 3
MAX_LIVES       equ 99
LEVEL_TIME      equ 300
TICKS_PER_SEC   equ 30
INVULN_FRAMES   equ 60
FLAT_FRAMES     equ 30
KICK_GRACE      equ 8
DYING_MIN       equ 30
LIFELOST_FRAMES equ 60
MAX_SCORE_HI    equ 000Fh
MAX_SCORE_LO    equ 423Fh
TIMER_DIV       equ 39773

SPR_MIRROR      equ 1
SPR_BLINK       equ 2

E_TYPE          equ 0
E_STATE         equ 1
E_X             equ 2
E_Y             equ 4
E_XF            equ 6
E_YF            equ 7
E_DIR           equ 8
E_TIMER         equ 9
E_VY            equ 10
E_SIZE          equ 12
E_MAX           equ 10

ET_NONE         equ 0
ET_GOOMBA       equ 1
ET_KOOPA        equ 2
ET_MUSH         equ 3

ES_WAIT         equ 0
ES_WALK         equ 1
ES_FLAT         equ 2
ES_SHELL        equ 3
ES_SLIDE        equ 4

FX_MAX          equ 4
FX_SIZE         equ 6

main:
        cld
        mov     bx, 1000h
        mov     ah, 4Ah
        int     21h
        jnc     skip1
        jmp     no_memory
skip1:
        mov     bx, FB_PARAS
        mov     ah, 48h
        int     21h
        jnc     skip2
        jmp     no_memory
skip2:
        mov     [fb_seg], ax

        call    BuildMap
        call    BuildSprites
        mov     ax, 0013h
        int     10h
        call    SetPalette
        call    InstallHandlers

        mov     byte [menu_sel], 0
        mov     ax, ST_TITLE
        push    ax
        call    SetState

main_frame_loop:
        call    WaitTick
        cmp     byte [state], ST_TITLE
        je      run_0
        cmp     byte [state], ST_PLAYING
        je      run_1
        cmp     byte [state], ST_PAUSED
        je      run_2
        cmp     byte [state], ST_DYING
        je      run_3
        cmp     byte [state], ST_LIFELOST
        je      run_4
        cmp     byte [state], ST_WINSEQ
        je      run_5
        cmp     byte [state], ST_LEVELDONE
        je      run_6
        cmp     byte [state], ST_GAMEOVER
        je      run_7
        jmp     run_done
run_0:
        call    StateTitle
        jmp     run_done
run_1:
        call    StatePlaying
        jmp     run_done
run_2:
        call    StatePaused
        jmp     run_done
run_3:
        call    StateDying
        jmp     run_done
run_4:
        call    StateLifeLost
        jmp     run_done
run_5:
        call    StateWinSeq
        jmp     run_done
run_6:
        call    StateLevelDone
        jmp     run_done
run_7:
        call    StateGameOver
        jmp     run_done
run_done:
        cmp     byte [state], ST_EXIT
        je      skip3
        jmp     main_frame_loop
skip3:

no_memory:
        mov     dx, msg_nomem
        mov     ah, 09h
        int     21h
        mov     ax, 4C01h
        int     21h

; load our 16 game colours
SetPalette:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     dx, 3C8h
        xor     al, al
        out     dx, al
        inc     dx
        mov     si, palette_data
        mov     cx, 24*3
SetPalette_outp:
        lodsb
        out     dx, al
        loop    SetPalette_outp
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; write one pixel into the frame buffer
PutPixel:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    es
        mov     ax, [bp + 8]
        cmp     ax, SCREEN_W
        jae     PutPixel_out
        mov     bx, [bp + 6]
        cmp     bx, SCREEN_H
        jae     PutPixel_out
        mov     di, bx
        push    cx
        mov     cl, 8
        shl     di, cl
        pop     cx
        push    cx
        mov     cl, 6
        shl     bx, cl
        pop     cx
        add     di, bx
        add     di, ax
        mov     es, [fb_seg]
        mov     al, [bp + 4]
        mov     [es:di], al
PutPixel_out:
        pop     es
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; fill a rectangle in the frame buffer
FillRect:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    es
        mov     ax, [bp + 12]
        mov     bx, [bp + 10]
        mov     cx, [bp + 8]
        mov     dx, [bp + 6]
        cmp     ax, 0
        jge     FillRect_xl_ok
        add     cx, ax
        xor     ax, ax
FillRect_xl_ok:
        mov     si, ax
        add     si, cx
        cmp     si, SCREEN_W
        jle     FillRect_xr_ok
        mov     cx, SCREEN_W
        sub     cx, ax
FillRect_xr_ok:
        cmp     cx, 0
        jle     FillRect_out
        cmp     bx, 0
        jge     FillRect_yt_ok
        add     dx, bx
        xor     bx, bx
FillRect_yt_ok:
        mov     si, bx
        add     si, dx
        cmp     si, SCREEN_H
        jle     FillRect_yb_ok
        mov     dx, SCREEN_H
        sub     dx, bx
FillRect_yb_ok:
        cmp     dx, 0
        jle     FillRect_out
        mov     di, bx
        push    cx
        mov     cl, 8
        shl     di, cl
        pop     cx
        push    cx
        mov     cl, 6
        shl     bx, cl
        pop     cx
        add     di, bx
        add     di, ax
        mov     es, [fb_seg]
        mov     al, [bp + 4]
FillRect_row:
        push    cx
        push    di
        rep     stosb
        pop     di
        pop     cx
        add     di, SCREEN_W
        dec     dx
        jnz     FillRect_row
FillRect_out:
        pop     es
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

; fill the whole frame buffer
ClearFrame:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    es
        mov     es, [fb_seg]
        xor     di, di
        mov     al, [bp + 4]
        mov     ah, al
        mov     cx, SCREEN_W*SCREEN_H/2
        rep     stosw
        pop     es
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; copy the finished frame buffer to video
PresentFrame:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    ds
        push    es
        mov     dx, 3DAh
        mov     cx, 0FFFFh
PresentFrame_wait_end:
        in      al, dx
        test    al, 8
        jz      retrace_exit_1
        loop    PresentFrame_wait_end
retrace_exit_1:
        mov     cx, 0FFFFh
PresentFrame_wait_start:
        in      al, dx
        test    al, 8
        jnz     retrace_exit_2
        loop    PresentFrame_wait_start
retrace_exit_2:
        mov     ax, [fb_seg]
        mov     ds, ax
        xor     si, si
        mov     ax, 0A000h
        mov     es, ax
        xor     di, di
        mov     cx, SCREEN_W*SCREEN_H/2
        rep     movsw
        pop     es
        pop     ds
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; convert the ascii level text to tile
BuildMap:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     si, level_src
        mov     di, level_orig
        mov     cx, MAP_SIZE
BuildMap_next:
        lodsb
        push    cx
        push    di
        mov     di, map_chars
        mov     cx, MAP_CHARS_LEN
        repne   scasb
        mov     ax, MAP_CHARS_LEN - 1
        sub     ax, cx
        pop     di
        pop     cx
        stosb
        loop    BuildMap_next
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; restore the working map from the untouched
ResetMap:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     si, level_orig
        mov     di, level_work
        mov     cx, MAP_SIZE/2
        rep     movsw
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; tile code at a world pixel position
GetTile:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     ax, [bp + 6]
        mov     bx, [bp + 4]
        cmp     ax, 0
        jl      GetTile_solid_edge
        cmp     ax, WORLD_W
        jge     GetTile_solid_edge
        cmp     bx, 0
        jl      GetTile_sky
        cmp     bx, MAP_BOTTOM
        jge     GetTile_sky
        mov     cl, 4
        shr     ax, cl
        shr     bx, cl
        mov     dx, MAP_W
        push    ax
        mov     ax, bx
        mul     dx
        pop     bx
        add     bx, ax
        xor     ax, ax
        mov     al, [level_work + bx]
        jmp     GetTile_done
GetTile_solid_edge:
        mov     ax, T_GROUND
        jmp     GetTile_done
GetTile_sky:
        xor     ax, ax
GetTile_done:
        mov     [bp - 2], ax
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     4

; 1 if the tile at that world
IsSolid:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    word [bp + 6]
        push    word [bp + 4]
        call    GetTile
        xor     bx, bx
        cmp     ax, T_GROUND
        jb      IsSolid_store
        cmp     ax, T_STAIR
        ja      IsSolid_store
        mov     bx, 1
IsSolid_store:
        mov     [bp - 2], bx
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     4

tick            dw      0
last_tick       dw      0
bios_acc        dw      0
frame_ticks     dw      1
frame_no        dw      0
old_int08       dd      0
old_int09       dd      0
handlers_on     db      0
fb_seg          dw      0

key_state       times 128 db 0
key_edge        times 128 db 0

state           db      ST_TITLE
state_timer     dw      0
menu_sel        db      0
win_phase       db      0
mario_hidden    db      0
arg_temp        dw      0
zero_word       dw      0
score_lo        dw      0
score_hi        dw      0
coins           dw      0
lives           dw      START_LIVES
time_left       dw      LEVEL_TIME
clock_acc       dw      0
camera          dw      0
flag_y          dw      40
level_bonus     dw      0

mx              dw      0
mxf             db      0
my              dw      0
myf             db      0
vx              dw      0
vy              dw      0
on_ground       db      0
face            db      0
form            db      0
hp              db      1
hero_h          dw      16
invuln          dw      0
stomp_chain     db      0
anim            db      0
jump_ready      db      1
prev_feet       dw      0
mr_x            dw      0
mr_y            dw      0
dm_col0         dw      0
dm_xoff         dw      0

enemy_tbl       times E_MAX*E_SIZE db 0
fx_tbl          times FX_MAX*FX_SIZE db 0
level_orig      times MAP_SIZE db 0
level_work      times MAP_SIZE db 0

palette_data    db      0,0,0,     23,37,63,  53,8,2,    63,46,28
                db      28,14,2,   50,28,8,   63,50,6,   4,46,8
                db      2,24,4,    63,63,63,  38,38,38,  6,14,56
                db      46,26,10,  58,40,18,  63,60,10,  0,0,0
                db      36,12,48,  52,30,60,  63,38,4,   63,34,44
                db      6,44,48,   0,0,0,     0,0,0,     0,0,0

map_chars       db      ".#BQME[]()SoF"
MAP_CHARS_LEN   equ     13
msg_nomem       db      "Not enough memory.", 13, 10, "$"
level_src:
        db      "............................................................"
        db      "............................................................"
        db      ".........................................................F.."
        db      ".........................................................F.."
        db      ".........................................................F.."
        db      ".........................................................F.."
        db      "......Q.M.Q.BBB.......oo........MQ..........BBB......S...F.."
        db      ".................ooo......[]..........oo....ooo.....SS...F.."
        db      "....oo................[]..().......................SSS...F.."
        db      "......................()..()......................SSSS...S.."
        db      "#################...##################..####################"
        db      "#################...##################..####################"
