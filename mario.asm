[org 0x0100]


        jmp     main

; team details shown on the title screen
; change the names and roll numbers below then build again
; use capital letters digits and the dash only and keep each line short
team_line1      db      "NAME ONE  25F-3041", 0
team_line2      db      "NAME TWO  25F-3022", 0
team_line3      db      "NAME THREE  25F-3034", 0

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

ExitProgram:
        call    RestoreHandlers
        mov     ax, 0003h
        int     10h
        mov     ax, 4C00h
        int     21h

no_memory:
        mov     dx, msg_nomem
        mov     ah, 09h
        int     21h
        mov     ax, 4C01h
        int     21h

KbdISR:
        push    ax
        push    bx
        push    ds
        mov     ax, cs
        mov     ds, ax
        in      al, 60h
        cmp     al, 0E0h
        je      KbdISR_done
        cmp     al, 0E1h
        je      KbdISR_done
        mov     bl, al
        and     bl, 7Fh
        xor     bh, bh
        test    al, 80h
        jnz     KbdISR_release
        cmp     byte [key_state + bx], 0
        jne     KbdISR_done
        mov     byte [key_state + bx], 1
        mov     byte [key_edge + bx], 1
        jmp     KbdISR_done
KbdISR_release:
        mov     byte [key_state + bx], 0
KbdISR_done:
        mov     al, 20h
        out     20h, al
        pop     ds
        pop     bx
        pop     ax
        iret

TimerISR:
        inc     word [cs:tick]
        push    ax
        mov     ax, [cs:bios_acc]
        add     ax, TIMER_DIV
        mov     [cs:bios_acc], ax
        jc      TimerISR_chain
        mov     al, 20h
        out     20h, al
        pop     ax
        iret
TimerISR_chain:
        pop     ax
        jmp     far [cs:old_int08]

; save old vectors hook int 08h
InstallHandlers:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    es
        mov     ax, 3508h
        int     21h
        mov     [old_int08], bx
        mov     [old_int08 + 2], es
        mov     ax, 3509h
        int     21h
        mov     [old_int09], bx
        mov     [old_int09 + 2], es
        mov     word [tick], 0
        mov     word [last_tick], 0
        mov     word [bios_acc], 0
        cli
        mov     dx, TimerISR
        mov     ax, 2508h
        int     21h
        mov     dx, KbdISR
        mov     ax, 2509h
        int     21h
        mov     al, 36h
        out     43h, al
        mov     ax, TIMER_DIV
        out     40h, al
        mov     al, ah
        out     40h, al
        mov     byte [handlers_on], 1
        sti
        pop     es
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; give the keyboard the timer vector
RestoreHandlers:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    ds
        cmp     byte [handlers_on], 0
        je      RestoreHandlers_out
        cli
        mov     al, 36h
        out     43h, al
        xor     al, al
        out     40h, al
        out     40h, al
        mov     dx, [old_int08]
        mov     ax, [old_int08+2]
        mov     ds, ax
        mov     ax, 2508h
        int     21h
        mov     ax, cs
        mov     ds, ax
        mov     dx, [old_int09]
        mov     ax, [old_int09+2]
        mov     ds, ax
        mov     ax, 2509h
        int     21h
        mov     ax, cs
        mov     ds, ax
        mov     byte [handlers_on], 0
        sti
RestoreHandlers_out:
        pop     ds
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; wait until the timer interrupt has counted
WaitTick:
        push    ax
        push    bx
WaitTick_wait:
        mov     ax, [tick]
        cmp     ax, [last_tick]
        je      WaitTick_wait
        mov     bx, ax
        sub     ax, [last_tick]
        cmp     ax, 4
        jbe     WaitTick_ok
        mov     ax, 4
WaitTick_ok:
        mov     [frame_ticks], ax
        mov     [last_tick], bx
        inc     word [frame_no]
        pop     bx
        pop     ax
        ret

; switch the state machine restart the state
SetState:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     al, [bp + 4]
        mov     [state], al
        mov     word [state_timer], 0
        mov     di, key_edge
        mov     cx, 64
        xor     ax, ax
        rep     stosw
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; was the key newly pressed since
ConsumeKey:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     bx, [bp + 4]
        xor     ax, ax
        xchg    al, [key_edge + bx]
        mov     [bp - 2], ax
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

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

; the sprite artwork is typed as ascii
BuildSprites:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     si, sprite_data
        mov     di, sprite_data
        mov     cx, SPRITE_BYTES
BuildSprites_next:
        lodsb
        push    cx
        push    di
        mov     di, spr_chars
        mov     cx, SPR_CHARS_LEN
        repne   scasb
        mov     bx, SPR_CHARS_LEN - 1
        sub     bx, cx
        pop     di
        pop     cx
        mov     al, [spr_cols + bx]
        stosb
        loop    BuildSprites_next
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; draw a 16x16 sprite into the frame
DrawSprite:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    es
        sub     sp, 4
        mov     es, [fb_seg]
        mov     si, [bp + 6]
        mov     dx, [bp + 8]
        mov     word [bp - 16], 16
DrawSprite_row:
        cmp     dx, SCREEN_H
        jb      skip4
        jmp     DrawSprite_skip_row
skip4:
        mov     di, dx
        push    cx
        mov     cl, 8
        shl     di, cl
        pop     cx
        mov     bx, dx
        push    cx
        mov     cl, 6
        shl     bx, cl
        pop     cx
        add     di, bx
        mov     [bp - 18], di
        mov     cx, 16
DrawSprite_col:
        lodsb
        test    al, al
        jz      DrawSprite_next_px
        mov     bx, [bp + 10]
        test    byte [bp + 4], SPR_MIRROR
        jnz     DrawSprite_mirror
        add     bx, 16
        sub     bx, cx
        jmp     DrawSprite_have_x
DrawSprite_mirror:
        add     bx, cx
        dec     bx
DrawSprite_have_x:
        cmp     bx, SCREEN_W
        jae     DrawSprite_next_px
        test    byte [bp + 4], SPR_BLINK
        jz      DrawSprite_plot
        mov     ah, bl
        add     ah, dl
        test    ah, 1
        jnz     DrawSprite_next_px
DrawSprite_plot:
        mov     di, [bp - 18]
        add     di, bx
        mov     [es:di], al
DrawSprite_next_px:
        loop    DrawSprite_col
        jmp     DrawSprite_row_done
DrawSprite_skip_row:
        add     si, 16
DrawSprite_row_done:
        inc     dx
        dec     word [bp - 16]
        jz      skip5
        jmp     DrawSprite_row
skip5:
        add     sp, 4
        pop     es
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     8

; draw one character every font pixel becomes
DrawGlyph:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        sub     sp, 4
        mov     ax, [bp + 8]
        cmp     al, '0'
        jb      DrawGlyph_not_digit
        cmp     al, '9'
        ja      DrawGlyph_not_digit
        sub     al, '0'
        jmp     DrawGlyph_have_index
DrawGlyph_not_digit:
        cmp     al, 'A'
        jb      DrawGlyph_symbols
        cmp     al, 'Z'
        ja      DrawGlyph_symbols
        sub     al, 'A' - 10
        jmp     DrawGlyph_have_index
DrawGlyph_symbols:
        mov     ah, 36
        cmp     al, '-'
        je      DrawGlyph_sym_ok
        mov     ah, 37
        cmp     al, ':'
        je      DrawGlyph_sym_ok
        mov     ah, 38
        cmp     al, '!'
        je      DrawGlyph_sym_ok
        mov     ah, 39
        cmp     al, '?'
        je      DrawGlyph_sym_ok
        jmp     DrawGlyph_out
DrawGlyph_sym_ok:
        mov     al, ah
DrawGlyph_have_index:
        xor     ah, ah
        mov     bl, 7
        mul     bl
        add     ax, font_data
        mov     [bp - 16], ax
        mov     word [bp - 14], 0
DrawGlyph_glyph_row:
        mov     si, [bp - 16]
        mov     bx, [bp - 14]
        mov     al, [si + bx]
        push    cx
        mov     cl, 3
        shl     al, cl
        pop     cx
        xor     si, si
DrawGlyph_glyph_col:
        shl     al, 1
        jnc     DrawGlyph_no_pixel
        push    ax
        mov     ax, si
        mul     word [bp + 4]
        add     ax, [bp + 12]
        push    ax
        mov     ax, [bp - 14]
        mul     word [bp + 4]
        add     ax, [bp + 10]
        push    ax
        push    word [bp + 4]
        push    word [bp + 4]
        push    word [bp + 6]
        call    FillRect
        pop     ax
DrawGlyph_no_pixel:
        inc     si
        cmp     si, 5
        jb      DrawGlyph_glyph_col
        inc     word [bp - 14]
        cmp     word [bp - 14], 7
        jb      DrawGlyph_glyph_row
DrawGlyph_out:
        add     sp, 4
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

; draw a zero terminated string characters
DrawText:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 8]
        mov     di, [bp + 12]
DrawText_next:
        lodsb
        test    al, al
        jz      DrawText_out
        xor     ah, ah
        push    di
        push    word [bp + 10]
        push    ax
        push    word [bp + 6]
        push    word [bp + 4]
        call    DrawGlyph
        mov     ax, [bp + 4]
        mov     bx, 6
        mul     bx
        add     di, ax
        jmp     DrawText_next
DrawText_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

; print the 32 bit number hi lo
DrawNumber:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     cx, [bp + 8]
        mov     bx, 10
DrawNumber_divide:
        mov     ax, [bp + 12]
        xor     dx, dx
        div     bx
        mov     [bp + 12], ax
        mov     ax, [bp + 10]
        div     bx
        mov     [bp + 10], ax
        push    dx
        loop    DrawNumber_divide
        mov     di, [bp + 16]
        mov     cx, [bp + 8]
DrawNumber_show:
        pop     ax
        add     ax, '0'
        push    di
        push    word [bp + 14]
        push    ax
        push    word [bp + 6]
        push    word [bp + 4]
        call    DrawGlyph
        mov     ax, [bp + 4]
        mov     dx, 6
        mul     dx
        add     di, ax
        loop    DrawNumber_show
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     14

; draw one 8x6 heart from a bit
DrawHeart:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     dx, C_RED
        cmp     word [bp + 4], 0
        jne     DrawHeart_colour_ok
        mov     dx, C_GRAY
DrawHeart_colour_ok:
        mov     si, heart_rows
        xor     bx, bx
DrawHeart_hrow:
        mov     al, [si + bx]
        xor     cx, cx
DrawHeart_hcol:
        shl     al, 1
        jnc     DrawHeart_hskip
        push    ax
        mov     ax, [bp + 8]
        add     ax, cx
        push    ax
        mov     ax, [bp + 6]
        add     ax, bx
        push    ax
        push    dx
        call    PutPixel
        pop     ax
DrawHeart_hskip:
        inc     cx
        cmp     cx, 8
        jb      DrawHeart_hcol
        inc     bx
        cmp     bx, 6
        jb      DrawHeart_hrow
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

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

; is any tile on the vertical line
ColumnSolid:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 6]
ColumnSolid_sample:
        cmp     si, [bp + 4]
        jge     ColumnSolid_last
        push    word [bp + 8]
        push    si
        call    IsSolid
        test    ax, ax
        jnz     ColumnSolid_hit
        add     si, TILE
        jmp     ColumnSolid_sample
ColumnSolid_last:
        push    word [bp + 8]
        mov     ax, [bp + 4]
        dec     ax
        push    ax
        call    IsSolid
        test    ax, ax
        jnz     ColumnSolid_hit
        mov     word [bp - 2], 0
        jmp     ColumnSolid_out
ColumnSolid_hit:
        mov     word [bp - 2], 1
ColumnSolid_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; is any tile on the horizontal line
RowSolid:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    word [bp + 6]
        push    word [bp + 8]
        call    IsSolid
        test    ax, ax
        jnz     RowSolid_hit
        push    word [bp + 4]
        push    word [bp + 8]
        call    IsSolid
        test    ax, ax
        jnz     RowSolid_hit
        mov     word [bp - 2], 0
        jmp     RowSolid_out
RowSolid_hit:
        mov     word [bp - 2], 1
RowSolid_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; add a signed 8 8 speed
MoveFixed:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 8]
        mov     bx, [bp + 6]
        mov     ax, [bp + 4]
        mov     dl, [bx]
        add     dl, al
        mov     [bx], dl
        mov     al, ah
        cbw
        adc     [si], ax
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; do two rectangles overlap entity collision section
RectOverlap:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     ax, [bp + 10]
        add     ax, [bp + 6]
        cmp     [bp + 18], ax
        jge     RectOverlap_no
        mov     ax, [bp + 18]
        add     ax, [bp + 14]
        cmp     [bp + 10], ax
        jge     RectOverlap_no
        mov     ax, [bp + 8]
        add     ax, [bp + 4]
        cmp     [bp + 16], ax
        jge     RectOverlap_no
        mov     ax, [bp + 16]
        add     ax, [bp + 12]
        cmp     [bp + 8], ax
        jge     RectOverlap_no
        mov     word [bp - 2], 1
        jmp     RectOverlap_out
RectOverlap_no:
        mov     word [bp - 2], 0
RectOverlap_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     16

; draw the visible part of the working
DrawMap:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [camera]
        mov     cl, 4
        shr     ax, cl
        mov     [dm_col0], ax
        mov     ax, [camera]
        and     ax, 15
        neg     ax
        mov     [dm_xoff], ax
        xor     si, si
DrawMap_column:
        mov     ax, [dm_col0]
        add     ax, si
        cmp     ax, MAP_W
        jae     DrawMap_out
        mov     di, ax
        xor     bx, bx
DrawMap_row:
        mov     ax, bx
        mov     dx, MAP_W
        mul     dx
        add     ax, di
        push    bx
        mov     bx, ax
        xor     ax, ax
        mov     al, [level_work + bx]
        pop     bx
        test    ax, ax
        jz      DrawMap_next_row
        mov     cx, ax
        mov     ax, si
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        add     ax, [dm_xoff]
        push    ax
        mov     ax, bx
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        push    ax
        push    cx
        call    DrawTile
DrawMap_next_row:
        inc     bx
        cmp     bx, MAP_H
        jb      DrawMap_row
        inc     si
        cmp     si, 21
        jae     DrawMap_out
        jmp     DrawMap_column
DrawMap_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; draw one 16x16 tile at screen position
DrawTile:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 8]
        mov     di, [bp + 6]
        mov     bx, [bp + 4]
        cmp     bx, T_GROUND
        jne     skip6
        jmp     DrawTile_ground
skip6:
        cmp     bx, T_BRICK
        jne     skip7
        jmp     DrawTile_brick
skip7:
        cmp     bx, T_QCOIN
        jne     skip8
        jmp     DrawTile_qblock
skip8:
        cmp     bx, T_QMUSH
        jne     skip9
        jmp     DrawTile_qblock
skip9:
        cmp     bx, T_EMPTY
        jne     skip10
        jmp     DrawTile_empty
skip10:
        cmp     bx, T_PIPE_TL
        jne     skip11
        jmp     DrawTile_pipe_tl
skip11:
        cmp     bx, T_PIPE_TR
        jne     skip12
        jmp     DrawTile_pipe_tr
skip12:
        cmp     bx, T_PIPE_BL
        jne     skip13
        jmp     DrawTile_pipe_bl
skip13:
        cmp     bx, T_PIPE_BR
        jne     skip14
        jmp     DrawTile_pipe_br
skip14:
        cmp     bx, T_STAIR
        jne     skip15
        jmp     DrawTile_stair
skip15:
        cmp     bx, T_COIN
        jne     skip16
        jmp     DrawTile_coin
skip16:
        cmp     bx, T_POLE
        jne     skip17
        jmp     DrawTile_pole
skip17:
        jmp     DrawTile_out

DrawTile_ground:
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_BROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_TAN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 7
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 15
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 7
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 7
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 3
        push    ax
        mov     ax, di
        add     ax, 8
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 7
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 11
        push    ax
        mov     ax, di
        add     ax, 8
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 7
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        jmp     DrawTile_out

DrawTile_brick:
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_TAN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 5
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 10
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 15
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 7
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 5
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 3
        push    ax
        mov     ax, di
        add     ax, 6
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 4
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 11
        push    ax
        mov     ax, di
        add     ax, 6
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 4
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 7
        push    ax
        mov     ax, di
        add     ax, 11
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 4
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 15
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        jmp     DrawTile_out

DrawTile_qblock:
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_GOLD
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_YELLOW
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_YELLOW
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 15
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 15
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 2
        push    ax
        mov     ax, di
        add     ax, 2
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 13
        push    ax
        mov     ax, di
        add     ax, 2
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 2
        push    ax
        mov     ax, di
        add     ax, 13
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 13
        push    ax
        mov     ax, di
        add     ax, 13
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 5
        push    ax
        mov     ax, di
        add     ax, 4
        push    ax
        mov     ax, '?'
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        mov     ax, 1
        push    ax
        call    DrawGlyph
        jmp     DrawTile_out

DrawTile_empty:
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_BROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 15
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 15
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 2
        push    ax
        mov     ax, di
        add     ax, 2
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 12
        push    ax
        mov     ax, di
        add     ax, 2
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 2
        push    ax
        mov     ax, di
        add     ax, 12
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 12
        push    ax
        mov     ax, di
        add     ax, 12
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        jmp     DrawTile_out

DrawTile_pipe_tl:
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_GREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKGREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 15
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKGREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_DKGREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 3
        push    ax
        mov     ax, di
        add     ax, 2
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, 12
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        jmp     DrawTile_out
DrawTile_pipe_tr:
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_GREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKGREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 15
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKGREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 15
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_DKGREEN
        push    ax
        call    FillRect
        jmp     DrawTile_out
DrawTile_pipe_bl:
        mov     ax, si
        add     ax, 2
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 14
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_GREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 2
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_DKGREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 5
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        jmp     DrawTile_out
DrawTile_pipe_br:
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 14
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_GREEN
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 13
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_DKGREEN
        push    ax
        call    FillRect
        jmp     DrawTile_out

DrawTile_stair:
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_GRAY
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 0
        push    ax
        mov     ax, di
        add     ax, 15
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_OUTLINE
        push    ax
        call    FillRect
        mov     ax, si
        add     ax, 15
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_OUTLINE
        push    ax
        call    FillRect
        jmp     DrawTile_out

DrawTile_coin:
        push    si
        push    di
        mov     ax, spr_coin
        push    ax
        mov     ax, 0
        push    ax
        call    DrawSprite
        jmp     DrawTile_out

DrawTile_pole:
        mov     ax, si
        add     ax, 7
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 3
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_GREEN
        push    ax
        call    FillRect
        cmp     di, 2*TILE
        jne     DrawTile_out
        mov     ax, si
        add     ax, 5
        push    ax
        mov     ax, di
        add     ax, 0
        push    ax
        mov     ax, 7
        push    ax
        mov     ax, 6
        push    ax
        mov     ax, C_YELLOW
        push    ax
        call    FillRect
DrawTile_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; clouds scrolling at half the camera speed
DrawBackground:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     si, cloud_table
        mov     cx, CLOUD_COUNT
DrawBackground_cloud:
        mov     ax, [si]
        mov     bx, [camera]
        shr     bx, 1
        sub     ax, bx
        cmp     ax, -40
        jl      DrawBackground_next_cloud
        cmp     ax, SCREEN_W
        jge     DrawBackground_next_cloud
        mov     dx, [si + 2]
        mov     bx, ax
        mov     ax, bx
        add     ax, 4
        push    ax
        mov     ax, dx
        add     ax, 6
        push    ax
        mov     ax, 24
        push    ax
        mov     ax, 8
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, bx
        add     ax, 10
        push    ax
        mov     ax, dx
        add     ax, 2
        push    ax
        mov     ax, 12
        push    ax
        mov     ax, 6
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, bx
        add     ax, 2
        push    ax
        mov     ax, dx
        add     ax, 10
        push    ax
        mov     ax, 28
        push    ax
        mov     ax, 4
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
DrawBackground_next_cloud:
        add     si, 4
        dec     cx
        jz      skip18
        jmp     DrawBackground_cloud
skip18:
        mov     ax, 928
        sub     ax, [camera]
        cmp     ax, SCREEN_W
        jge     DrawBackground_flag
        mov     si, ax
        push    si
        mov     ax, 112
        push    ax
        mov     ax, 32
        push    ax
        mov     ax, 48
        push    ax
        mov     ax, C_BROWN
        push    ax
        call    FillRect
        mov     bx, 0
DrawBackground_battle:
        mov     ax, bx
        add     ax, si
        push    ax
        mov     ax, 104
        push    ax
        mov     ax, 8
        push    ax
        mov     ax, 8
        push    ax
        mov     ax, C_BROWN
        push    ax
        call    FillRect
        add     bx, 12
        cmp     bx, 36
        jb      DrawBackground_battle
        mov     ax, si
        add     ax, 8
        push    ax
        mov     ax, 128
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 32
        push    ax
        mov     ax, C_BLACK
        push    ax
        call    FillRect
DrawBackground_flag:
        mov     ax, POLE_COL*TILE - 8
        sub     ax, [camera]
        cmp     ax, -16
        jl      DrawBackground_out
        cmp     ax, SCREEN_W
        jge     DrawBackground_out
        push    ax
        push    word [flag_y]
        mov     ax, spr_flag
        push    ax
        mov     ax, 0
        push    ax
        call    DrawSprite
DrawBackground_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; top 16 pixel strip score coins world
DrawHUD:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, 0
        push    ax
        mov     ax, 0
        push    ax
        mov     ax, SCREEN_W
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, C_BLACK
        push    ax
        call    FillRect
        mov     ax, 8
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, str_score
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 8
        push    ax
        mov     ax, 9
        push    ax
        push    word [score_hi]
        push    word [score_lo]
        mov     ax, 6
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 1
        push    ax
        call    DrawNumber
        mov     ax, 64
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, str_coins
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 64
        push    ax
        mov     ax, 9
        push    ax
        mov     ax, str_x
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 70
        push    ax
        mov     ax, 9
        push    ax
        push    word [zero_word]
        push    word [coins]
        mov     ax, 2
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 1
        push    ax
        call    DrawNumber
        mov     ax, 112
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, str_world
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 112
        push    ax
        mov     ax, 9
        push    ax
        mov     ax, str_world_no
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 160
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, str_time
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, C_YELLOW
        cmp     word [time_left], 100
        jae     DrawHUD_time_colour
        test    word [frame_no], 8
        jz      DrawHUD_time_colour
        mov     ax, C_RED
DrawHUD_time_colour:
        mov     word [arg_temp], 160
        push    word [arg_temp]
        mov     word [arg_temp], 9
        push    word [arg_temp]
        mov     word [arg_temp], 0
        push    word [arg_temp]
        push    word [time_left]
        mov     word [arg_temp], 3
        push    word [arg_temp]
        push    ax
        mov     ax, 1
        push    ax
        call    DrawNumber
        mov     ax, 208
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, str_lives
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 208
        push    ax
        mov     ax, 9
        push    ax
        mov     ax, str_x
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 214
        push    ax
        mov     ax, 9
        push    ax
        push    word [zero_word]
        push    word [lives]
        mov     ax, 2
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 1
        push    ax
        call    DrawNumber
        mov     ax, 256
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, str_health
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 1
        cmp     byte [hp], 0
        jne     DrawHUD_heart1
        xor     ax, ax
DrawHUD_heart1:
        mov     word [arg_temp], 256
        push    word [arg_temp]
        mov     word [arg_temp], 9
        push    word [arg_temp]
        push    ax
        call    DrawHeart
        xor     ax, ax
        cmp     byte [hp], 2
        jne     DrawHUD_heart2
        mov     ax, 1
DrawHUD_heart2:
        mov     word [arg_temp], 268
        push    word [arg_temp]
        mov     word [arg_temp], 9
        push    word [arg_temp]
        push    ax
        call    DrawHeart
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; accelerate mario s horizontal speed
AccelVx:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     cx, [vx]
        mov     ax, cx
        cmp     ax, 0
        jl      AccelVx_brake
        add     ax, WALK_ACC
        jmp     AccelVx_limit
AccelVx_brake:
        add     ax, BRAKE_ACC
AccelVx_limit:
        mov     bx, [bp + 4]
        cmp     ax, bx
        jle     AccelVx_store
        mov     ax, cx
        sub     ax, FRICTION
        cmp     ax, bx
        jge     AccelVx_store
        mov     ax, bx
AccelVx_store:
        mov     [vx], ax
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; switch small 0 super 1 mario hp
SetForm:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     al, [bp + 4]
        mov     [form], al
        inc     al
        mov     [hp], al
        mov     word [hero_h], 16
        cmp     byte [form], 0
        je      SetForm_out
        mov     word [hero_h], 32
SetForm_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; keys speed gravity jump move
UpdateMario:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [my]
        mov     [prev_feet], ax

        mov     bx, WALK_MAX
        cmp     byte [key_state + SC_SHIFT], 0
        je      UpdateMario_have_max
        mov     bx, RUN_MAX
UpdateMario_have_max:
        xor     dx, dx
        cmp     byte [key_state + SC_RIGHT], 0
        je      UpdateMario_test_left
        inc     dx
UpdateMario_test_left:
        cmp     byte [key_state + SC_LEFT], 0
        je      UpdateMario_dir_known
        dec     dx
UpdateMario_dir_known:
        cmp     dx, 0
        je      UpdateMario_friction
        jl      UpdateMario_go_left
        mov     byte [face], 0
        push    bx
        call    AccelVx
        jmp     UpdateMario_vertical_speed
UpdateMario_go_left:
        mov     byte [face], 1
        neg     word [vx]
        push    bx
        call    AccelVx
        neg     word [vx]
        jmp     UpdateMario_vertical_speed
UpdateMario_friction:
        mov     ax, [vx]
        cmp     ax, 0
        je      UpdateMario_vertical_speed
        jl      UpdateMario_fric_neg
        sub     ax, FRICTION
        jge     UpdateMario_fric_store
        xor     ax, ax
        jmp     UpdateMario_fric_store
UpdateMario_fric_neg:
        add     ax, FRICTION
        jle     UpdateMario_fric_store
        xor     ax, ax
UpdateMario_fric_store:
        mov     [vx], ax

UpdateMario_vertical_speed:
        mov     ax, [vy]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL
        jle     UpdateMario_grav_ok
        mov     ax, MAX_FALL
UpdateMario_grav_ok:
        mov     [vy], ax
        cmp     byte [key_state + SC_SPACE], 0
        jne     UpdateMario_space_down
        mov     byte [jump_ready], 1
        cmp     word [vy], JUMP_CUT
        jge     UpdateMario_jump_done
        mov     word [vy], JUMP_CUT
        jmp     UpdateMario_jump_done
UpdateMario_space_down:
        cmp     byte [on_ground], 0
        je      UpdateMario_jump_done
        cmp     byte [jump_ready], 0
        je      UpdateMario_jump_done
        mov     word [vy], JUMP_V
        mov     byte [on_ground], 0
        mov     byte [jump_ready], 0
UpdateMario_jump_done:

        mov     ax, mx
        push    ax
        mov     ax, mxf
        push    ax
        push    word [vx]
        call    MoveFixed
        call    ResolveMarioX
        mov     ax, my
        push    ax
        mov     ax, myf
        push    ax
        push    word [vy]
        call    MoveFixed
        call    ResolveMarioY

        cmp     byte [on_ground], 0
        je      UpdateMario_out
        cmp     word [vx], 0
        je      UpdateMario_out
        inc     byte [anim]
UpdateMario_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; after the horizontal move push mario out
ResolveMarioX:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [vx]
        cmp     ax, 0
        jne     skip19
        jmp     ResolveMarioX_limits
skip19:
        jl      ResolveMarioX_left
        mov     bx, [mx]
        add     bx, 13
        mov     dx, [my]
        sub     dx, [hero_h]
        push    bx
        push    dx
        push    word [my]
        call    ColumnSolid
        test    ax, ax
        jz      ResolveMarioX_limits
        mov     ax, bx
        push    cx
        mov     cl, 4
        sar     ax, cl
        pop     cx
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        sub     ax, 14
        mov     [mx], ax
        jmp     ResolveMarioX_stop
ResolveMarioX_left:
        mov     bx, [mx]
        add     bx, 2
        mov     dx, [my]
        sub     dx, [hero_h]
        push    bx
        push    dx
        push    word [my]
        call    ColumnSolid
        test    ax, ax
        jz      ResolveMarioX_limits
        mov     ax, bx
        push    cx
        mov     cl, 4
        sar     ax, cl
        pop     cx
        inc     ax
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        sub     ax, 2
        mov     [mx], ax
ResolveMarioX_stop:
        mov     byte [mxf], 0
        mov     word [vx], 0
ResolveMarioX_limits:
        cmp     word [mx], MARIO_MAX_X
        jle     ResolveMarioX_out
        mov     word [mx], MARIO_MAX_X
        mov     byte [mxf], 0
        mov     word [vx], 0
ResolveMarioX_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; after the vertical move land on floors
ResolveMarioY:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     bx, [mx]
        add     bx, 2
        mov     cx, bx
        add     cx, 11
        cmp     word [vy], 0
        jl      ResolveMarioY_rising
        push    word [my]
        push    bx
        push    cx
        call    RowSolid
        test    ax, ax
        jz      ResolveMarioY_in_air
        mov     ax, [my]
        and     ax, 0FFF0h
        mov     [my], ax
        mov     byte [myf], 0
        mov     word [vy], 0
        mov     byte [on_ground], 1
        mov     byte [stomp_chain], 0
        jmp     ResolveMarioY_out
ResolveMarioY_in_air:
        mov     byte [on_ground], 0
        jmp     ResolveMarioY_out
ResolveMarioY_rising:
        mov     byte [on_ground], 0
        mov     dx, [my]
        sub     dx, [hero_h]
        push    dx
        push    bx
        push    cx
        call    RowSolid
        test    ax, ax
        jz      ResolveMarioY_out
        mov     si, dx
        push    cx
        mov     cl, 4
        sar     si, cl
        pop     cx
        mov     ax, si
        inc     ax
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        add     ax, [hero_h]
        mov     [my], ax
        mov     byte [myf], 0
        mov     word [vy], 0
        mov     ax, [mx]
        add     ax, 8
        push    cx
        mov     cl, 4
        shr     ax, cl
        pop     cx
        push    ax
        push    si
        call    HitBlock
ResolveMarioY_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; follow mario once he passes screen
UpdateCamera:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [mx]
        sub     ax, [camera]
        cmp     ax, CAM_FOLLOW
        jle     UpdateCamera_left_wall
        mov     ax, [mx]
        sub     ax, CAM_FOLLOW
        cmp     ax, CAM_MAX
        jle     UpdateCamera_not_past_end
        mov     ax, CAM_MAX
UpdateCamera_not_past_end:
        cmp     ax, [camera]
        jle     UpdateCamera_left_wall
        mov     [camera], ax
UpdateCamera_left_wall:
        mov     ax, [mx]
        cmp     ax, [camera]
        jge     UpdateCamera_out
        mov     ax, [camera]
        mov     [mx], ax
        mov     byte [mxf], 0
        mov     word [vx], 0
UpdateCamera_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; 32 bit score points with add adc
AddScore:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     ax, [bp + 4]
        add     [score_lo], ax
        adc     word [score_hi], 0
        cmp     word [score_hi], MAX_SCORE_HI
        jb      AddScore_out
        ja      AddScore_clamp
        cmp     word [score_lo], MAX_SCORE_LO
        jbe     AddScore_out
AddScore_clamp:
        mov     word [score_hi], MAX_SCORE_HI
        mov     word [score_lo], MAX_SCORE_LO
AddScore_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; lives 1 never above 99 changes none
AddLife:
        cmp     word [lives], MAX_LIVES
        jae     AddLife_out
        inc     word [lives]
AddLife_out:
        ret

; coins 1 the 100th coin gives
AddCoin:
        inc     word [coins]
        cmp     word [coins], 100
        jb      AddCoin_out
        mov     word [coins], 0
        call    AddLife
AddCoin_out:
        ret

; one frame of physics for one entity
EntityStep:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 8]
        mov     ax, [bp + 6]
        test    byte [si + E_DIR], 80h
        jz      EntityStep_move
        neg     ax
EntityStep_move:
        mov     bx, si
        add     bx, E_X
        push    bx
        mov     bx, si
        add     bx, E_XF
        push    bx
        push    ax
        call    MoveFixed
        mov     dx, [si + E_X]
        test    byte [si + E_DIR], 80h
        jnz     EntityStep_have_lead
        add     dx, 15
EntityStep_have_lead:
        mov     bx, [si + E_Y]
        push    dx
        mov     ax, bx
        add     ax, 1
        push    ax
        mov     ax, bx
        add     ax, 15
        push    ax
        call    ColumnSolid
        test    ax, ax
        jz      EntityStep_no_wall
        mov     ax, dx
        push    cx
        mov     cl, 4
        sar     ax, cl
        pop     cx
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        test    byte [si + E_DIR], 80h
        jnz     EntityStep_snap_left
        sub     ax, 16
        jmp     EntityStep_snap_done
EntityStep_snap_left:
        add     ax, 16
EntityStep_snap_done:
        mov     [si + E_X], ax
        mov     byte [si + E_XF], 0
        neg     byte [si + E_DIR]
        jmp     EntityStep_vertical
EntityStep_no_wall:
        cmp     word [bp + 4], 0
        je      EntityStep_vertical
        cmp     word [si + E_VY], 0
        jne     EntityStep_vertical
        push    dx
        mov     ax, bx
        add     ax, 16
        push    ax
        call    IsSolid
        test    ax, ax
        jnz     EntityStep_vertical
        neg     byte [si + E_DIR]
EntityStep_vertical:
        mov     ax, [si + E_VY]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL
        jle     EntityStep_grav_ok
        mov     ax, MAX_FALL
EntityStep_grav_ok:
        mov     [si + E_VY], ax
        mov     bx, si
        add     bx, E_Y
        push    bx
        mov     bx, si
        add     bx, E_YF
        push    bx
        push    ax
        call    MoveFixed
        mov     bx, [si + E_Y]
        add     bx, 16
        mov     cx, [si + E_X]
        mov     dx, bx
        mov     ax, cx
        add     ax, 4
        add     cx, 11
        push    dx
        push    ax
        push    cx
        call    RowSolid
        test    ax, ax
        jz      EntityStep_out
        cmp     word [si + E_VY], 0
        jl      EntityStep_out
        and     bx, 0FFF0h
        sub     bx, 16
        mov     [si + E_Y], bx
        mov     byte [si + E_YF], 0
        mov     word [si + E_VY], 0
EntityStep_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; a walking goomba koopa turns around when
EntityBump:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 4]
        mov     di, enemy_tbl
        mov     cx, E_MAX
EntityBump_other:
        cmp     di, si
        jne     skip20
        jmp     EntityBump_next
skip20:
        mov     al, [di + E_TYPE]
        cmp     al, ET_GOOMBA
        jb      EntityBump_next
        cmp     al, ET_KOOPA
        ja      EntityBump_next
        cmp     byte [di + E_STATE], ES_WALK
        jne     EntityBump_next
        mov     ax, [di + E_Y]
        sub     ax, [si + E_Y]
        cmp     ax, 10
        jge     EntityBump_next
        cmp     ax, -10
        jle     EntityBump_next
        mov     ax, [di + E_X]
        sub     ax, [si + E_X]
        cmp     ax, 14
        jge     EntityBump_next
        cmp     ax, -14
        jle     EntityBump_next
        test    byte [si + E_DIR], 80h
        jnz     EntityBump_facing_left
        cmp     ax, 0
        jle     EntityBump_next
        jmp     EntityBump_turn
EntityBump_facing_left:
        cmp     ax, 0
        jge     EntityBump_next
EntityBump_turn:
        neg     byte [si + E_DIR]
        jmp     EntityBump_out
EntityBump_next:
        add     di, E_SIZE
        dec     cx
        jz      skip21
        jmp     EntityBump_other
skip21:
EntityBump_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; a sliding shell removes every goomba koopa
ShellKills:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 4]
        mov     di, enemy_tbl
        mov     cx, E_MAX
ShellKills_other:
        cmp     di, si
        je      ShellKills_next
        mov     al, [di + E_TYPE]
        cmp     al, ET_GOOMBA
        jb      ShellKills_next
        cmp     al, ET_KOOPA
        ja      ShellKills_next
        cmp     byte [di + E_STATE], ES_WAIT
        je      ShellKills_next
        mov     ax, [si + E_X]
        add     ax, 2
        push    ax
        push    word [si + E_Y]
        mov     ax, 12
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, [di + E_X]
        add     ax, 2
        push    ax
        push    word [di + E_Y]
        mov     ax, 12
        push    ax
        mov     ax, 16
        push    ax
        call    RectOverlap
        test    ax, ax
        jz      ShellKills_next
        mov     byte [di + E_TYPE], ET_NONE
        mov     word [arg_temp], 500
        push    word [arg_temp]
        call    AddScore
ShellKills_next:
        add     di, E_SIZE
        loop    ShellKills_other
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; walk through the entity table activation walking
UpdateEntities:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     si, enemy_tbl
        mov     cx, E_MAX
UpdateEntities_record:
        cmp     byte [si + E_TYPE], ET_NONE
        jne     skip22
        jmp     UpdateEntities_next
skip22:
        mov     ax, [si + E_X]
        mov     bx, [camera]
        sub     bx, 48
        cmp     ax, bx
        jge     skip23
        jmp     UpdateEntities_remove
skip23:
        cmp     word [si + E_Y], MAP_BOTTOM
        jl      skip24
        jmp     UpdateEntities_remove
skip24:
        mov     al, [si + E_STATE]
        cmp     al, ES_WAIT
        je      UpdateEntities_wait
        cmp     al, ES_WALK
        je      UpdateEntities_walk
        cmp     al, ES_FLAT
        je      UpdateEntities_flat
        cmp     al, ES_SHELL
        je      UpdateEntities_shell
        cmp     al, ES_SLIDE
        jne     skip25
        jmp     UpdateEntities_slide
skip25:
        jmp     UpdateEntities_next
UpdateEntities_wait:
        mov     ax, [camera]
        add     ax, SCREEN_W + TILE
        cmp     [si + E_X], ax
        jl      skip26
        jmp     UpdateEntities_next
skip26:
        mov     byte [si + E_STATE], ES_WALK
        jmp     UpdateEntities_next
UpdateEntities_walk:
        mov     ax, GOOMBA_SPEED
        mov     dx, GOOMBA_EDGE_TURN
        cmp     byte [si + E_TYPE], ET_KOOPA
        jne     UpdateEntities_not_koopa
        mov     ax, KOOPA_SPEED
        mov     dx, 1
UpdateEntities_not_koopa:
        cmp     byte [si + E_TYPE], ET_MUSH
        jne     UpdateEntities_step
        mov     ax, MUSH_SPEED
        xor     dx, dx
UpdateEntities_step:
        push    si
        push    ax
        push    dx
        call    EntityStep
        cmp     byte [si + E_TYPE], ET_MUSH
        je      UpdateEntities_next
        push    si
        call    EntityBump
        jmp     UpdateEntities_next
UpdateEntities_flat:
        dec     byte [si + E_TIMER]
        jnz     UpdateEntities_next
        jmp     UpdateEntities_remove
UpdateEntities_shell:
        cmp     byte [si + E_TIMER], 0
        je      UpdateEntities_shell_step
        dec     byte [si + E_TIMER]
UpdateEntities_shell_step:
        push    si
        mov     ax, 0
        push    ax
        mov     ax, 0
        push    ax
        call    EntityStep
        jmp     UpdateEntities_next
UpdateEntities_slide:
        cmp     byte [si + E_TIMER], 0
        je      UpdateEntities_slide_step
        dec     byte [si + E_TIMER]
UpdateEntities_slide_step:
        push    si
        mov     ax, SHELL_SPEED
        push    ax
        mov     ax, 0
        push    ax
        call    EntityStep
        push    si
        call    ShellKills
        jmp     UpdateEntities_next
UpdateEntities_remove:
        mov     byte [si + E_TYPE], ET_NONE
UpdateEntities_next:
        add     si, E_SIZE
        dec     cx
        jz      UpdateEntities_done
        jmp     UpdateEntities_record
UpdateEntities_done:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; put a mushroom on top
SpawnMushroom:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, enemy_tbl
        mov     cx, E_MAX
SpawnMushroom_find:
        cmp     byte [si + E_TYPE], ET_NONE
        je      SpawnMushroom_free
        add     si, E_SIZE
        loop    SpawnMushroom_find
        jmp     SpawnMushroom_out
SpawnMushroom_free:
        mov     byte [si + E_TYPE], ET_MUSH
        mov     byte [si + E_STATE], ES_WALK
        mov     ax, [bp + 6]
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        mov     [si + E_X], ax
        mov     ax, [bp + 4]
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        sub     ax, 16
        mov     [si + E_Y], ax
        mov     byte [si + E_XF], 0
        mov     byte [si + E_YF], 0
        mov     byte [si + E_DIR], 1
        mov     byte [si + E_TIMER], 0
        mov     word [si + E_VY], 0
SpawnMushroom_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     4

; start the little coin jumps out
SpawnCoinPop:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, fx_tbl
        mov     cx, FX_MAX
SpawnCoinPop_find:
        cmp     word [si], 0
        je      SpawnCoinPop_free
        add     si, FX_SIZE
        loop    SpawnCoinPop_find
        jmp     SpawnCoinPop_out
SpawnCoinPop_free:
        mov     word [si], 20
        mov     ax, [bp + 6]
        mov     [si + 2], ax
        mov     ax, [bp + 4]
        mov     [si + 4], ax
SpawnCoinPop_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     4

; move the coin pop effects up
UpdateEffects:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     si, fx_tbl
        mov     cx, FX_MAX
UpdateEffects_fx:
        cmp     word [si], 0
        je      UpdateEffects_next
        dec     word [si]
        sub     word [si + 4], 3
UpdateEffects_next:
        add     si, FX_SIZE
        loop    UpdateEffects_fx
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; mario s head hit this tile
HitBlock:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     ax, [bp + 4]
        cmp     ax, MAP_H
        jb      skip27
        jmp     HitBlock_out
skip27:
        mov     bx, MAP_W
        mul     bx
        add     ax, [bp + 6]
        mov     bx, ax
        mov     al, [level_work + bx]
        cmp     al, T_BRICK
        je      HitBlock_brick
        cmp     al, T_QCOIN
        je      HitBlock_coin_block
        cmp     al, T_QMUSH
        je      HitBlock_mush_block
        jmp     HitBlock_out
HitBlock_brick:
        cmp     byte [form], 1
        jne     HitBlock_out
        mov     byte [level_work + bx], T_SKY
        mov     ax, 50
        push    ax
        call    AddScore
        jmp     HitBlock_out
HitBlock_coin_block:
        mov     byte [level_work + bx], T_EMPTY
        mov     ax, [bp + 6]
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        push    ax
        mov     ax, [bp + 4]
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        sub     ax, 16
        push    ax
        call    SpawnCoinPop
        mov     ax, 200
        push    ax
        call    AddScore
        call    AddCoin
        jmp     HitBlock_out
HitBlock_mush_block:
        mov     byte [level_work + bx], T_EMPTY
        push    word [bp + 6]
        push    word [bp + 4]
        call    SpawnMushroom
HitBlock_out:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     4

; every coin tile that overlaps mario
CollectMapCoins:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [my]
        sub     ax, [hero_h]
        push    cx
        mov     cl, 4
        sar     ax, cl
        pop     cx
        cmp     ax, 0
        jge     CollectMapCoins_top_ok
        xor     ax, ax
CollectMapCoins_top_ok:
        mov     si, ax
        mov     ax, [my]
        dec     ax
        push    cx
        mov     cl, 4
        sar     ax, cl
        pop     cx
        cmp     ax, MAP_H - 1
        jle     CollectMapCoins_bottom_ok
        mov     ax, MAP_H - 1
CollectMapCoins_bottom_ok:
        mov     di, ax
        mov     ax, [mx]
        add     ax, 2
        push    cx
        mov     cl, 4
        sar     ax, cl
        pop     cx
        cmp     ax, 0
        jge     CollectMapCoins_left_ok
        xor     ax, ax
CollectMapCoins_left_ok:
        mov     dx, ax
        mov     ax, [mx]
        add     ax, 13
        push    cx
        mov     cl, 4
        sar     ax, cl
        pop     cx
        cmp     ax, MAP_W - 1
        jle     CollectMapCoins_right_ok
        mov     ax, MAP_W - 1
CollectMapCoins_right_ok:
        mov     bp, ax
CollectMapCoins_row:
        cmp     si, di
        jg      CollectMapCoins_done
        mov     bx, dx
CollectMapCoins_col:
        cmp     bx, bp
        jg      CollectMapCoins_next_row
        mov     ax, si
        push    dx
        mov     dx, MAP_W
        mul     dx
        pop     dx
        add     ax, bx
        push    bx
        mov     bx, ax
        cmp     byte [level_work + bx], T_COIN
        jne     CollectMapCoins_not_coin
        mov     byte [level_work + bx], T_SKY
        mov     ax, 200
        push    ax
        call    AddScore
        call    AddCoin
CollectMapCoins_not_coin:
        pop     bx
        inc     bx
        jmp     CollectMapCoins_col
CollectMapCoins_next_row:
        inc     si
        jmp     CollectMapCoins_row
CollectMapCoins_done:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; award the stomp chain points for this
StompScore:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        xor ax, ax
        mov     al, [stomp_chain]
        cmp     ax, 10
        jae     StompScore_one_up
        shl     ax, 1
        mov     bx, ax
        push    word [chain_points + bx]
        call    AddScore
        jmp     StompScore_advance
StompScore_one_up:
        call    AddLife
StompScore_advance:
        cmp     byte [stomp_chain], 100
        jae     StompScore_out
        inc     byte [stomp_chain]
StompScore_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; an enemy touched mario section 5 7
HurtMario:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        cmp     word [invuln], 0
        jne     HurtMario_out
        cmp     byte [form], 1
        jne     HurtMario_die
        mov     ax, 0
        push    ax
        call    SetForm
        mov     word [invuln], INVULN_FRAMES
        jmp     HurtMario_out
HurtMario_die:
        mov     ax, 1
        push    ax
        call    StartDying
HurtMario_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; begin the death sequence section 5 8
StartDying:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     byte [hp], 0
        mov     ax, ST_DYING
        push    ax
        call    SetState
        mov     word [vx], 0
        mov     word [vy], 0
        cmp     word [bp + 4], 0
        je      StartDying_no_hop
        mov     word [vy], DEATH_HOP
StartDying_no_hop:
        mov     byte [on_ground], 0
        mov     word [invuln], 0
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; mario landed on an enemy goomba
StompEnemy:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 4]
        cmp     byte [si + E_TYPE], ET_GOOMBA
        jne     StompEnemy_koopa
        mov     byte [si + E_STATE], ES_FLAT
        mov     byte [si + E_TIMER], FLAT_FRAMES
        jmp     StompEnemy_score
StompEnemy_koopa:
        mov     byte [si + E_STATE], ES_SHELL
        mov     byte [si + E_TIMER], KICK_GRACE
StompEnemy_score:
        call    StompScore
        call    BounceMario
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; upward speed after a stomp higher while
BounceMario:
        mov     word [vy], STOMP_BOUNCE
        cmp     byte [key_state + SC_SPACE], 0
        je      BounceMario_out
        mov     word [vy], STOMP_BOUNCE_HI
BounceMario_out:
        mov     byte [on_ground], 0
        ret

; kick a stationary shell 400 it slides
KickShell:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     si, [bp + 4]
        mov     byte [si + E_STATE], ES_SLIDE
        mov     byte [si + E_TIMER], KICK_GRACE
        mov     byte [si + E_DIR], 1
        mov     ax, [mx]
        cmp     ax, [si + E_X]
        jl      KickShell_dir_ok
        mov     byte [si + E_DIR], 0FFh
KickShell_dir_ok:
        mov     ax, 400
        push    ax
        call    AddScore
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

; mario against map coins and every entity
ResolveEntities:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        call    CollectMapCoins
        mov     ax, [mx]
        add     ax, 2
        mov     [mr_x], ax
        mov     ax, [my]
        sub     ax, [hero_h]
        mov     [mr_y], ax
        mov     si, enemy_tbl
        mov     cx, E_MAX
ResolveEntities_record:
        cmp     byte [si + E_TYPE], ET_NONE
        jne     skip28
        jmp     ResolveEntities_next
skip28:
        cmp     byte [si + E_STATE], ES_WAIT
        jne     skip29
        jmp     ResolveEntities_next
skip29:
        cmp     byte [si + E_STATE], ES_FLAT
        jne     skip30
        jmp     ResolveEntities_next
skip30:
        push    word [mr_x]
        push    word [mr_y]
        mov     ax, 12
        push    ax
        push    word [hero_h]
        mov     ax, [si + E_X]
        add     ax, 2
        push    ax
        push    word [si + E_Y]
        mov     ax, 12
        push    ax
        mov     ax, 16
        push    ax
        call    RectOverlap
        test    ax, ax
        jnz     skip31
        jmp     ResolveEntities_next
skip31:
        cmp     byte [si + E_TYPE], ET_MUSH
        jne     skip32
        jmp     ResolveEntities_mushroom
skip32:
        xor     bl, bl
        cmp     word [vy], 0
        jle     ResolveEntities_stomp_known
        mov     ax, [si + E_Y]
        add     ax, 8
        cmp     [prev_feet], ax
        jg      ResolveEntities_stomp_known
        mov     bl, 1
ResolveEntities_stomp_known:
        mov     al, [si + E_STATE]
        cmp     al, ES_WALK
        je      ResolveEntities_walking
        cmp     al, ES_SHELL
        je      ResolveEntities_still_shell
        cmp     al, ES_SLIDE
        je      ResolveEntities_sliding_shell
        jmp     ResolveEntities_next
ResolveEntities_walking:
        test    bl, bl
        jz      ResolveEntities_hurt
        push    si
        call    StompEnemy
        jmp     ResolveEntities_next
ResolveEntities_still_shell:
        cmp     byte [si + E_TIMER], 0
        jne     ResolveEntities_next
        push    si
        call    KickShell
        test    bl, bl
        jz      ResolveEntities_next
        mov     word [vy], STOMP_BOUNCE
        mov     byte [on_ground], 0
        jmp     ResolveEntities_next
ResolveEntities_sliding_shell:
        cmp     byte [si + E_TIMER], 0
        jne     ResolveEntities_next
        test    bl, bl
        jz      ResolveEntities_hurt
        push    si
        call    StompEnemy
        jmp     ResolveEntities_next
ResolveEntities_hurt:
        call    HurtMario
        jmp     ResolveEntities_next
ResolveEntities_mushroom:
        mov     byte [si + E_TYPE], ET_NONE
        mov     ax, 1000
        push    ax
        call    AddScore
        cmp     byte [form], 0
        jne     ResolveEntities_next
        mov     ax, 1
        push    ax
        call    SetForm
ResolveEntities_next:
        cmp     byte [state], ST_PLAYING
        jne     ResolveEntities_done
        add     si, E_SIZE
        dec     cx
        jz      ResolveEntities_done
        jmp     ResolveEntities_record
ResolveEntities_done:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; pit death top of mario below
CheckDeathAndFlag:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        cmp     byte [state], ST_PLAYING
        jne     CheckDeathAndFlag_out
        mov     ax, [my]
        sub     ax, [hero_h]
        cmp     ax, MAP_BOTTOM
        jl      CheckDeathAndFlag_not_pit
        mov     ax, 0
        push    ax
        call    StartDying
        jmp     CheckDeathAndFlag_out
CheckDeathAndFlag_not_pit:
        cmp     word [time_left], 0
        jne     CheckDeathAndFlag_not_time
        mov     ax, 1
        push    ax
        call    StartDying
        jmp     CheckDeathAndFlag_out
CheckDeathAndFlag_not_time:
        mov     bx, [mx]
        add     bx, 8
        mov     si, [my]
        sub     si, [hero_h]
CheckDeathAndFlag_scan:
        cmp     si, [my]
        jge     CheckDeathAndFlag_out
        push    bx
        push    si
        call    GetTile
        cmp     ax, T_POLE
        je      CheckDeathAndFlag_touched
        add     si, 8
        jmp     CheckDeathAndFlag_scan
CheckDeathAndFlag_touched:
        call    StartWin
CheckDeathAndFlag_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; flag pole touched section 5 11 freeze
StartWin:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [my]
        dec     ax
        push    cx
        mov     cl, 4
        sar     ax, cl
        pop     cx
        mov     bx, 5000
        cmp     ax, 3
        jle     StartWin_award
        mov     bx, 2000
        cmp     ax, 4
        je      StartWin_award
        mov     bx, 800
        cmp     ax, 5
        je      StartWin_award
        mov     bx, 400
        cmp     ax, 7
        jle     StartWin_award
        mov     bx, 100
StartWin_award:
        push    bx
        call    AddScore
        mov     ax, ST_WINSEQ
        push    ax
        call    SetState
        mov     byte [win_phase], 0
        mov     word [mx], POLE_COL*TILE - 4
        mov     byte [mxf], 0
        mov     word [vx], 0
        mov     word [vy], 0
        mov     byte [on_ground], 1
        mov     word [invuln], 0
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; everything that restarts with a new life
ResetLevel:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        call    ResetMap
        mov     si, enemy_init
        mov     di, enemy_tbl
        mov     cx, E_MAX*E_SIZE/2
        rep     movsw
        mov     di, fx_tbl
        mov     cx, FX_MAX*FX_SIZE/2
        xor     ax, ax
        rep     stosw
        mov     word [mx], START_X
        mov     byte [mxf], 0
        mov     word [my], START_FEET_Y
        mov     byte [myf], 0
        mov     word [vx], 0
        mov     word [vy], 0
        mov     byte [on_ground], 1
        mov     byte [face], 0
        mov     ax, 0
        push    ax
        call    SetForm
        mov     word [invuln], 0
        mov     byte [stomp_chain], 0
        mov     byte [anim], 0
        mov     byte [jump_ready], 1
        mov     word [camera], 0
        mov     word [time_left], LEVEL_TIME
        mov     word [clock_acc], 0
        mov     word [flag_y], 40
        mov     byte [mario_hidden], 0
        mov     byte [win_phase], 0
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; reset score coins and lives
NewGame:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     word [score_lo], 0
        mov     word [score_hi], 0
        mov     word [coins], 0
        mov     word [lives], START_LIVES
        call    ResetLevel
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; the 300 second clock one unit per
UpdateTimers:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [frame_ticks]
        add     [clock_acc], ax
UpdateTimers_second:
        cmp     word [clock_acc], TICKS_PER_SEC
        jb      UpdateTimers_invuln
        sub     word [clock_acc], TICKS_PER_SEC
        cmp     word [time_left], 0
        je      UpdateTimers_second
        dec     word [time_left]
        jmp     UpdateTimers_second
UpdateTimers_invuln:
        cmp     word [invuln], 0
        je      UpdateTimers_effects
        dec     word [invuln]
UpdateTimers_effects:
        call    UpdateEffects
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; debugkeys listed in the readme
DebugKeys:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, SC_F1
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      DebugKeys_f2
        mov     word [time_left], 5
        mov     word [clock_acc], 0
DebugKeys_f2:
        mov     ax, SC_F2
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      DebugKeys_f3
        mov     word [coins], 99
DebugKeys_f3:
        mov     ax, SC_F3
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      DebugKeys_f4
        mov     ax, 1
        push    ax
        call    SetForm
DebugKeys_f4:
        mov     ax, SC_F4
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      DebugKeys_out
        mov     word [mx], 760
        mov     byte [mxf], 0
        mov     word [my], START_FEET_Y
        mov     byte [myf], 0
        mov     word [vx], 0
        mov     word [vy], 0
        mov     word [camera], 600
DebugKeys_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; the frame order of section 5 13
StatePlaying:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, SC_ESC
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StatePlaying_no_esc
        mov     ax, ST_TITLE
        push    ax
        call    SetState
        jmp     StatePlaying_out
StatePlaying_no_esc:
        mov     ax, SC_P
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StatePlaying_running
        mov     ax, ST_PAUSED
        push    ax
        call    SetState
        jmp     StatePlaying_render
StatePlaying_running:
        call    DebugKeys
        call    UpdateMario
        call    UpdateEntities
        call    ResolveEntities
        cmp     byte [state], ST_PLAYING
        jne     StatePlaying_render
        call    UpdateTimers
        call    CheckDeathAndFlag
        cmp     byte [state], ST_PLAYING
        jne     StatePlaying_render
        call    UpdateCamera
StatePlaying_render:
        call    RenderGame
        call    PresentFrame
StatePlaying_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; picture stays nothing updates clock frozen
StatePaused:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, SC_P
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StatePaused_no_p
        mov     ax, ST_PLAYING
        push    ax
        call    SetState
        jmp     StatePaused_draw
StatePaused_no_p:
        mov     ax, SC_ESC
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StatePaused_draw
        mov     ax, ST_TITLE
        push    ax
        call    SetState
        jmp     StatePaused_out
StatePaused_draw:
        call    RenderGame
        cmp     byte [state], ST_PAUSED
        jne     StatePaused_show
        mov     ax, 92
        push    ax
        mov     ax, 78
        push    ax
        mov     ax, 136
        push    ax
        mov     ax, 44
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, 94
        push    ax
        mov     ax, 80
        push    ax
        mov     ax, 132
        push    ax
        mov     ax, 40
        push    ax
        mov     ax, C_BLACK
        push    ax
        call    FillRect
        mov     ax, 106
        push    ax
        mov     ax, 92
        push    ax
        mov     ax, str_paused
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 3
        push    ax
        call    DrawText
StatePaused_show:
        call    PresentFrame
StatePaused_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; death animation section 5 8 no collisions
StateDying:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        inc     word [state_timer]
        mov     ax, [vy]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL
        jle     StateDying_grav_ok
        mov     ax, MAX_FALL
StateDying_grav_ok:
        mov     [vy], ax
        mov     word [arg_temp], my
        push    word [arg_temp]
        mov     word [arg_temp], myf
        push    word [arg_temp]
        push    ax
        call    MoveFixed
        cmp     word [state_timer], 150
        jae     StateDying_finish
        cmp     word [state_timer], DYING_MIN
        jb      StateDying_draw
        mov     ax, [my]
        sub     ax, [hero_h]
        cmp     ax, SCREEN_H
        jl      StateDying_draw
StateDying_finish:
        dec     word [lives]
        cmp     word [lives], 0
        je      StateDying_game_over
        mov     ax, ST_LIFELOST
        push    ax
        call    SetState
        jmp     StateDying_draw
StateDying_game_over:
        mov     ax, ST_GAMEOVER
        push    ax
        call    SetState
StateDying_draw:
        call    RenderGame
        call    PresentFrame
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; world 1 1 x lives for about
StateLifeLost:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        inc     word [state_timer]
        cmp     word [state_timer], LIFELOST_FRAMES
        jb      StateLifeLost_draw
        call    ResetLevel
        mov     ax, ST_PLAYING
        push    ax
        call    SetState
        call    RenderGame
        jmp     StateLifeLost_show
StateLifeLost_draw:
        mov     ax, C_BLACK
        push    ax
        call    ClearFrame
        mov     ax, 106
        push    ax
        mov     ax, 64
        push    ax
        mov     ax, str_world_big
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 126
        push    ax
        mov     ax, 96
        push    ax
        mov     ax, spr_mario_stand
        push    ax
        mov     ax, 0
        push    ax
        call    DrawSprite
        mov     ax, 152
        push    ax
        mov     ax, 100
        push    ax
        mov     ax, str_x
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 170
        push    ax
        mov     ax, 100
        push    ax
        mov     ax, 0
        push    ax
        push    word [lives]
        mov     ax, 2
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 2
        push    ax
        call    DrawNumber
StateLifeLost_show:
        call    PresentFrame
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; slide down the pole walk
StateWinSeq:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        inc     word [state_timer]
        cmp     byte [win_phase], 0
        jne     StateWinSeq_phase1
        add     word [my], 2
        cmp     word [flag_y], 128
        jge     StateWinSeq_flag_done
        add     word [flag_y], 2
StateWinSeq_flag_done:
        cmp     word [my], 144
        jge     skip33
        jmp     StateWinSeq_draw
skip33:
        mov     word [my], 144
        mov     byte [win_phase], 1
        mov     word [state_timer], 0
        jmp     StateWinSeq_draw
StateWinSeq_phase1:
        cmp     word [my], START_FEET_Y
        jge     StateWinSeq_walk
        add     word [my], 4
        cmp     word [my], START_FEET_Y
        jle     StateWinSeq_walk
        mov     word [my], START_FEET_Y
StateWinSeq_walk:
        cmp     word [mx], 936
        jge     StateWinSeq_hide
        inc     word [mx]
        jmp     StateWinSeq_check_end
StateWinSeq_hide:
        mov     byte [mario_hidden], 1
StateWinSeq_check_end:
        cmp     word [state_timer], 30
        jb      StateWinSeq_draw
        mov     ax, [time_left]
        mov     bx, 50
        mul     bx
        mov     [level_bonus], ax
        push    ax
        call    AddScore
        mov     ax, ST_LEVELDONE
        push    ax
        call    SetState
StateWinSeq_draw:
        call    RenderGame
        call    PresentFrame
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; level complete screen enter title
StateLevelDone:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, SC_ENTER
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StateLevelDone_draw
        mov     ax, ST_TITLE
        push    ax
        call    SetState
        jmp     StateLevelDone_out
StateLevelDone_draw:
        mov     ax, C_BLACK
        push    ax
        call    ClearFrame
        mov     ax, 24
        push    ax
        mov     ax, 20
        push    ax
        mov     ax, 272
        push    ax
        mov     ax, 160
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, 26
        push    ax
        mov     ax, 22
        push    ax
        mov     ax, 268
        push    ax
        mov     ax, 156
        push    ax
        mov     ax, C_BLUE
        push    ax
        call    FillRect
        mov     ax, 43
        push    ax
        mov     ax, 34
        push    ax
        mov     ax, str_clear
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 3
        push    ax
        call    DrawText
        mov     ax, 60
        push    ax
        mov     ax, 78
        push    ax
        mov     ax, str_score
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 156
        push    ax
        mov     ax, 78
        push    ax
        push    word [score_hi]
        push    word [score_lo]
        mov     ax, 6
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 2
        push    ax
        call    DrawNumber
        mov     ax, 60
        push    ax
        mov     ax, 98
        push    ax
        mov     ax, str_coins
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 156
        push    ax
        mov     ax, 98
        push    ax
        push    word [zero_word]
        push    word [coins]
        mov     ax, 2
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 2
        push    ax
        call    DrawNumber
        mov     ax, 60
        push    ax
        mov     ax, 118
        push    ax
        mov     ax, str_timeleft
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 192
        push    ax
        mov     ax, 118
        push    ax
        push    word [zero_word]
        push    word [time_left]
        mov     ax, 3
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 2
        push    ax
        call    DrawNumber
        mov     ax, 60
        push    ax
        mov     ax, 138
        push    ax
        mov     ax, str_bonus
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 156
        push    ax
        mov     ax, 138
        push    ax
        push    word [zero_word]
        push    word [level_bonus]
        mov     ax, 5
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 2
        push    ax
        call    DrawNumber
        mov     ax, 90
        push    ax
        mov     ax, 158
        push    ax
        mov     ax, str_enter
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        call    PresentFrame
StateLevelDone_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; final score enter title
StateGameOver:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, SC_ENTER
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StateGameOver_draw
        mov     ax, ST_TITLE
        push    ax
        call    SetState
        jmp     StateGameOver_out
StateGameOver_draw:
        mov     ax, C_BLACK
        push    ax
        call    ClearFrame
        mov     ax, 16
        push    ax
        mov     ax, 24
        push    ax
        mov     ax, 288
        push    ax
        mov     ax, 152
        push    ax
        mov     ax, C_RED
        push    ax
        call    FillRect
        mov     ax, 18
        push    ax
        mov     ax, 26
        push    ax
        mov     ax, 284
        push    ax
        mov     ax, 148
        push    ax
        mov     ax, C_BLACK
        push    ax
        call    FillRect
        mov     ax, 52
        push    ax
        mov     ax, 46
        push    ax
        mov     ax, str_gameover
        push    ax
        mov     ax, C_RED
        push    ax
        mov     ax, 4
        push    ax
        call    DrawText
        mov     ax, 94
        push    ax
        mov     ax, 100
        push    ax
        mov     ax, str_finalscore
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 106
        push    ax
        mov     ax, 122
        push    ax
        push    word [score_hi]
        push    word [score_lo]
        mov     ax, 6
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 3
        push    ax
        call    DrawNumber
        mov     ax, 94
        push    ax
        mov     ax, 156
        push    ax
        mov     ax, str_enter
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        call    PresentFrame
StateGameOver_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; start game exit menu up down enter
StateTitle:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, SC_UP
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StateTitle_no_up
        mov     byte [menu_sel], 0
StateTitle_no_up:
        mov     ax, SC_DOWN
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StateTitle_no_down
        mov     byte [menu_sel], 1
StateTitle_no_down:
        mov     ax, SC_ENTER
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StateTitle_no_enter
        cmp     byte [menu_sel], 0
        jne     StateTitle_exit
        call    NewGame
        mov     ax, ST_PLAYING
        push    ax
        call    SetState
        jmp     StateTitle_out
StateTitle_exit:
        mov     ax, ST_EXIT
        push    ax
        call    SetState
        jmp     StateTitle_out
StateTitle_no_enter:
        mov     ax, SC_ESC
        push    ax
        call    ConsumeKey
        test    ax, ax
        jz      StateTitle_draw
        mov     ax, ST_EXIT
        push    ax
        call    SetState
        jmp     StateTitle_out
StateTitle_draw:
        call    DrawTitleScreen
        call    PresentFrame
StateTitle_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; drawtitlescreen
DrawTitleScreen:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, C_SKY
        push    ax
        call    ClearFrame
        mov     ax, 0
        push    ax
        mov     ax, 176
        push    ax
        mov     ax, SCREEN_W
        push    ax
        mov     ax, 24
        push    ax
        mov     ax, C_BROWN
        push    ax
        call    FillRect
        mov     ax, 0
        push    ax
        mov     ax, 172
        push    ax
        mov     ax, SCREEN_W
        push    ax
        mov     ax, 6
        push    ax
        mov     ax, C_GREEN
        push    ax
        call    FillRect
        mov     ax, 0
        push    ax
        mov     ax, 178
        push    ax
        mov     ax, SCREEN_W
        push    ax
        mov     ax, 1
        push    ax
        mov     ax, C_DKBROWN
        push    ax
        call    FillRect
        mov     ax, 30
        push    ax
        mov     ax, 40
        push    ax
        mov     ax, 32
        push    ax
        mov     ax, 10
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, 36
        push    ax
        mov     ax, 34
        push    ax
        mov     ax, 18
        push    ax
        mov     ax, 8
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, 250
        push    ax
        mov     ax, 56
        push    ax
        mov     ax, 32
        push    ax
        mov     ax, 10
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, 256
        push    ax
        mov     ax, 50
        push    ax
        mov     ax, 18
        push    ax
        mov     ax, 8
        push    ax
        mov     ax, C_WHITE
        push    ax
        call    FillRect
        mov     ax, 45
        push    ax
        mov     ax, 20
        push    ax
        mov     ax, str_super_mario
        push    ax
        mov     ax, C_BLACK
        push    ax
        mov     ax, 3
        push    ax
        call    DrawText
        mov     ax, 43
        push    ax
        mov     ax, 18
        push    ax
        mov     ax, str_super_mario
        push    ax
        mov     ax, C_RED
        push    ax
        mov     ax, 3
        push    ax
        call    DrawText
        mov     ax, 90
        push    ax
        mov     ax, 50
        push    ax
        mov     ax, str_engine
        push    ax
        mov     ax, C_BLACK
        push    ax
        mov     ax, 4
        push    ax
        call    DrawText
        mov     ax, 88
        push    ax
        mov     ax, 48
        push    ax
        mov     ax, str_engine
        push    ax
        mov     ax, C_YELLOW
        push    ax
        mov     ax, 4
        push    ax
        call    DrawText
        mov     ax, 102
        push    ax
        mov     ax, 98
        push    ax
        mov     ax, str_start
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 138
        push    ax
        mov     ax, 120
        push    ax
        mov     ax, str_exit
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 2
        push    ax
        call    DrawText
        mov     ax, 100
        mov     bx, 98
        cmp     byte [menu_sel], 0
        je      DrawTitleScreen_marker
        mov     ax, 136
        mov     bx, 120
DrawTitleScreen_marker:
        sub     ax, 16
        push    ax
        push    bx
        mov     ax, 8
        push    ax
        mov     ax, 10
        push    ax
        mov     ax, C_RED
        push    ax
        call    FillRect
        mov     ax, 40
        push    ax
        mov     ax, 156
        push    ax
        mov     ax, spr_mario_stand
        push    ax
        mov     ax, 0
        push    ax
        call    DrawSprite
        mov     ax, 262
        push    ax
        mov     ax, 156
        push    ax
        mov     ax, spr_goomba
        push    ax
        mov     ax, 0
        push    ax
        call    DrawSprite
        mov     ax, 76
        push    ax
        mov     ax, 144
        push    ax
        mov     ax, team_line1
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 76
        push    ax
        mov     ax, 153
        push    ax
        mov     ax, team_line2
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 76
        push    ax
        mov     ax, 162
        push    ax
        mov     ax, team_line3
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        mov     ax, 31
        push    ax
        mov     ax, 186
        push    ax
        mov     ax, str_help
        push    ax
        mov     ax, C_WHITE
        push    ax
        mov     ax, 1
        push    ax
        call    DrawText
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; clear the frame buffer and draw background
RenderGame:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, C_SKY
        push    ax
        call    ClearFrame
        mov     ax, 0
        push    ax
        mov     ax, MAP_BOTTOM
        push    ax
        mov     ax, SCREEN_W
        push    ax
        mov     ax, 8
        push    ax
        mov     ax, C_BLACK
        push    ax
        call    FillRect
        call    DrawBackground
        call    DrawMap
        call    DrawEntities
        call    DrawMario
        call    DrawHUD
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; enemies shells mushrooms and coin pops minus
DrawEntities:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     si, enemy_tbl
        mov     cx, E_MAX
DrawEntities_entity:
        cmp     byte [si + E_TYPE], ET_NONE
        jne     skip34
        jmp     DrawEntities_next
skip34:
        cmp     byte [si + E_STATE], ES_WAIT
        jne     skip35
        jmp     DrawEntities_next
skip35:
        mov     di, [si + E_X]
        sub     di, [camera]
        cmp     di, -16
        jg      skip36
        jmp     DrawEntities_next
skip36:
        cmp     di, SCREEN_W
        jge     DrawEntities_next
        xor     dx, dx
        mov     bx, spr_goomba
        mov     al, [si + E_TYPE]
        cmp     al, ET_GOOMBA
        je      DrawEntities_goomba
        cmp     al, ET_KOOPA
        je      DrawEntities_koopa
        mov     bx, spr_mushroom
        jmp     DrawEntities_draw
DrawEntities_goomba:
        cmp     byte [si + E_STATE], ES_FLAT
        jne     DrawEntities_goomba_walk
        mov     bx, spr_goomba_flat
        jmp     DrawEntities_draw
DrawEntities_goomba_walk:
        test    word [frame_no], 8
        jz      DrawEntities_draw
        mov     dx, SPR_MIRROR
        jmp     DrawEntities_draw
DrawEntities_koopa:
        mov     bx, spr_shell
        cmp     byte [si + E_STATE], ES_WALK
        jne     DrawEntities_draw
        mov     bx, spr_koopa
        test    byte [si + E_DIR], 80h
        jnz     DrawEntities_draw
        mov     dx, SPR_MIRROR
DrawEntities_draw:
        push    di
        push    word [si + E_Y]
        push    bx
        push    dx
        call    DrawSprite
DrawEntities_next:
        add     si, E_SIZE
        dec     cx
        jz      DrawEntities_fx
        jmp     DrawEntities_entity
DrawEntities_fx:
        mov     si, fx_tbl
        mov     cx, FX_MAX
DrawEntities_fx_loop:
        cmp     word [si], 0
        je      DrawEntities_fx_next
        mov     ax, [si + 2]
        sub     ax, [camera]
        push    ax
        push    word [si + 4]
        mov     ax, spr_coin
        push    ax
        mov     ax, 0
        push    ax
        call    DrawSprite
DrawEntities_fx_next:
        add     si, FX_SIZE
        loop    DrawEntities_fx_loop
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; draw small 16x16 or super 16x32 mario
DrawMario:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        cmp     byte [mario_hidden], 0
        je      skip37
        jmp     DrawMario_out
skip37:
        cmp     word [invuln], 0
        je      DrawMario_visible
        test    word [frame_no], 1
        jz      skip38
        jmp     DrawMario_out
skip38:
DrawMario_visible:
        mov     ax, [mx]
        sub     ax, [camera]
        mov     di, ax
        xor     bx, bx
        cmp     byte [on_ground], 0
        jne     DrawMario_on_ground
        mov     bx, 2
        jmp     DrawMario_pose_done
DrawMario_on_ground:
        cmp     word [vx], 0
        je      DrawMario_pose_done
        test    byte [anim], 4
        jz      DrawMario_pose_done
        mov     bx, 1
DrawMario_pose_done:
        shl     bx, 1
        xor     dx, dx
        cmp     byte [face], 0
        je      DrawMario_flags_ok
        mov     dx, SPR_MIRROR
DrawMario_flags_ok:
        cmp     byte [form], 0
        jne     DrawMario_super
        push    di
        mov     ax, [my]
        sub     ax, 16
        push    ax
        push    word [small_pose + bx]
        push    dx
        call    DrawSprite
        jmp     DrawMario_out
DrawMario_super:
        push    di
        mov     ax, [my]
        sub     ax, 32
        push    ax
        mov     ax, spr_super_top
        push    ax
        push    dx
        call    DrawSprite
        push    di
        mov     ax, [my]
        sub     ax, 16
        push    ax
        push    word [super_pose + bx]
        push    dx
        call    DrawSprite
DrawMario_out:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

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

enemy_init:
        db      ET_GOOMBA, ES_WAIT
        dw      208, 144
        db      0, 0, 0FFh, 0
        dw      0
        db      ET_GOOMBA, ES_WAIT
        dw      464, 144
        db      0, 0, 0FFh, 0
        dw      0
        db      ET_KOOPA, ES_WAIT
        dw      560, 144
        db      0, 0, 0FFh, 0
        dw      0
        db      ET_GOOMBA, ES_WAIT
        dw      656, 144
        db      0, 0, 0FFh, 0
        dw      0
        db      ET_GOOMBA, ES_WAIT
        dw      688, 144
        db      0, 0, 0FFh, 0
        dw      0
        db      ET_KOOPA, ES_WAIT
        dw      768, 144
        db      0, 0, 0FFh, 0
        dw      0
        times   4*E_SIZE db 0

chain_points    dw      100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000
cloud_table     dw      30,26, 130,44, 230,28, 330,46, 430,26, 530,42, 630,30, 90,60, 480,62
small_pose      dw      spr_mario_stand, spr_mario_run, spr_mario_jump
super_pose      dw      spr_super_stand, spr_super_run, spr_super_jump
heart_rows      db      066h, 0FFh, 0FFh, 07Eh, 03Ch, 018h

palette_data    db      0,0,0,     23,37,63,  53,8,2,    63,46,28
                db      28,14,2,   50,28,8,   63,50,6,   4,46,8
                db      2,24,4,    63,63,63,  38,38,38,  6,14,56
                db      46,26,10,  58,40,18,  63,60,10,  0,0,0
                db      36,12,48,  52,30,60,  63,38,4,   63,34,44
                db      6,44,48,   0,0,0,     0,0,0,     0,0,0

map_chars       db      ".#BQME[]()SoF"
MAP_CHARS_LEN   equ     13
spr_chars       db      ".RSNBYGgWKODXTPpELC"
SPR_CHARS_LEN   equ     19
spr_cols        db      0, C_RED, C_SKIN, C_DKBROWN, C_BLUE, C_YELLOW, C_GREEN, C_DKGREEN
                db      C_WHITE, C_OUTLINE, C_BROWN, C_GOOMBA, C_GRAY, C_TAN, 16, 17, 18, 19, 20

msg_nomem       db      "Not enough memory.", 13, 10, "$"
str_score       db      "SCORE", 0
str_coins       db      "COINS", 0
str_world       db      "WORLD", 0
str_world_no    db      "1-1", 0
str_time        db      "TIME", 0
str_lives       db      "LIVES", 0
str_health      db      "HEALTH", 0
str_x           db      "X", 0
str_paused      db      "PAUSED", 0
str_world_big   db      "WORLD 1-1", 0
str_clear       db      "COURSE CLEAR!", 0
str_timeleft    db      "TIME LEFT", 0
str_bonus       db      "BONUS", 0
str_enter       db      "PRESS ENTER", 0
str_gameover    db      "GAME OVER", 0
str_finalscore  db      "FINAL SCORE", 0
str_super_mario db      "SUPER PLUMBER", 0
str_engine      db      "ENGINE", 0
str_start       db      "START GAME", 0
str_exit        db      "EXIT", 0
str_help        db      "ARROWS MOVE  SPACE JUMP  SHIFT RUN  P PAUSE", 0

font_data:
        db 0Eh,11h,13h,15h,19h,11h,0Eh
        db 04h,0Ch,04h,04h,04h,04h,0Eh
        db 0Eh,11h,01h,02h,04h,08h,1Fh
        db 1Fh,02h,04h,02h,01h,11h,0Eh
        db 02h,06h,0Ah,12h,1Fh,02h,02h
        db 1Fh,10h,1Eh,01h,01h,11h,0Eh
        db 06h,08h,10h,1Eh,11h,11h,0Eh
        db 1Fh,01h,02h,04h,08h,08h,08h
        db 0Eh,11h,11h,0Eh,11h,11h,0Eh
        db 0Eh,11h,11h,0Fh,01h,02h,0Ch
        db 0Eh,11h,11h,1Fh,11h,11h,11h
        db 1Eh,11h,11h,1Eh,11h,11h,1Eh
        db 0Eh,11h,10h,10h,10h,11h,0Eh
        db 1Eh,11h,11h,11h,11h,11h,1Eh
        db 1Fh,10h,10h,1Eh,10h,10h,1Fh
        db 1Fh,10h,10h,1Eh,10h,10h,10h
        db 0Eh,11h,10h,17h,11h,11h,0Fh
        db 11h,11h,11h,1Fh,11h,11h,11h
        db 0Eh,04h,04h,04h,04h,04h,0Eh
        db 07h,02h,02h,02h,02h,12h,0Ch
        db 11h,12h,14h,18h,14h,12h,11h
        db 10h,10h,10h,10h,10h,10h,1Fh
        db 11h,1Bh,15h,15h,11h,11h,11h
        db 11h,11h,19h,15h,13h,11h,11h
        db 0Eh,11h,11h,11h,11h,11h,0Eh
        db 1Eh,11h,11h,1Eh,10h,10h,10h
        db 0Eh,11h,11h,11h,15h,12h,0Dh
        db 1Eh,11h,11h,1Eh,14h,12h,11h
        db 0Fh,10h,10h,0Eh,01h,01h,1Eh
        db 1Fh,04h,04h,04h,04h,04h,04h
        db 11h,11h,11h,11h,11h,11h,0Eh
        db 11h,11h,11h,11h,11h,0Ah,04h
        db 11h,11h,11h,15h,15h,15h,0Ah
        db 11h,11h,0Ah,04h,0Ah,11h,11h
        db 11h,11h,11h,0Ah,04h,04h,04h
        db 1Fh,01h,02h,04h,08h,10h,1Fh
        db 00h,00h,00h,1Fh,00h,00h,00h
        db 00h,04h,04h,00h,04h,04h,00h
        db 04h,04h,04h,04h,04h,00h,04h
        db 0Eh,11h,01h,02h,04h,00h,04h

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

; ---- sprite artwork: 16x16, one character = one pixel (converted by BuildSprites)
sprite_data:
spr_mario_stand:
        db      "....YYYYYY......"
        db      "...YYYYYYYYY...."
        db      "..YYYYYYYYYYYY.."
        db      "..NNNNNNNNNNNNN."
        db      "..NSSSSSSSKSS..."
        db      "..NSSSSSSSSSSS.."
        db      "...SSSSSSSSOSS.."
        db      "....SSSSSSSS...."
        db      "..WWGGWWWGGWW..."
        db      ".WWWGYGGGGYGWW.."
        db      ".SSWGGGGGGGGWSS."
        db      ".SSSGGGGGGGGSSS."
        db      "..SGGGGGGGGGGS.."
        db      "...GGGG..GGGG..."
        db      "..NNNN....NNNN.."
        db      ".NNNNN....NNNNN."
spr_mario_run:
        db      "....YYYYYY......"
        db      "...YYYYYYYYY...."
        db      "..YYYYYYYYYYYY.."
        db      "..NNNNNNNNNNNNN."
        db      "..NSSSSSSSKSS..."
        db      "..NSSSSSSSSSSS.."
        db      "...SSSSSSSSOSS.."
        db      "....SSSSSSSS...."
        db      "..WWGGWWWGGWW..."
        db      ".WWWGYGGGGYGWWSS"
        db      ".SSWGGGGGGGGWSS."
        db      "..SSGGGGGGGGSS.."
        db      "...GGGGGGGGGG..."
        db      "..GGGG....GGGG.."
        db      ".NNN........NNN."
        db      ".NNNN......NNNNN"
spr_mario_jump:
        db      "....YYYYYY......"
        db      "...YYYYYYYYY...."
        db      "..YYYYYYYYYYYY.."
        db      "..NNNNNNNNNNNNN."
        db      "..NSSSSSSSKSS..."
        db      "..NSSSSSSSSSSS.."
        db      "...SSSSSSSSOSS.."
        db      "....SSSSSSSS...."
        db      "..WWGGWWWGGWW.SS"
        db      ".WWWGYGGGGYGWWSS"
        db      ".SSWGGGGGGGGW..."
        db      ".SSSGGGGGGGG...."
        db      "..SGGGGGGGGGG..."
        db      "..GGGG....GGGGG."
        db      ".NNNN......NNNN."
        db      ".NNN........NNN."
spr_super_top:
        db      "....YYYYYY......"
        db      "...YYYYYYYYY...."
        db      "..YYYYYYYYYYYY.."
        db      "..NNNNNNNNNNNNN."
        db      "..NSSSSSSSKSS..."
        db      "..NSSSSSSSSSSS.."
        db      "...SSSSSSSSOSS.."
        db      "....SSSSSSSS...."
        db      "..WWGGWWWGGWW..."
        db      ".WWWGYGGGGYGWW.."
        db      ".WWWGGGGGGGGWW.."
        db      "SSWWGGGGGGGGWWSS"
        db      "SSSWGGYGGYGGWSSS"
        db      "SSS.GGGGGGGG.SSS"
        db      ".SS.GGGGGGGG.SS."
        db      "....GGGGGGGG...."
spr_super_stand:
        db      "....GGGGGGGG...."
        db      "...GGGGGGGGGG..."
        db      "...GGGGGGGGGG..."
        db      "...GGGG..GGGG..."
        db      "...GGGG..GGGG..."
        db      "...GGG....GGG..."
        db      "...GGG....GGG..."
        db      "...GGG....GGG..."
        db      "...GGG....GGG..."
        db      "...GGG....GGG..."
        db      "...GGG....GGG..."
        db      "...GGG....GGG..."
        db      "..NNNN....NNNN.."
        db      ".NNNNN....NNNNN."
        db      ".NNNNN....NNNNN."
        db      ".NNNN......NNNN."
spr_super_run:
        db      "....GGGGGGGG...."
        db      "...GGGGGGGGGG..."
        db      "...GGGGGGGGGG..."
        db      "..GGGGG..GGGG..."
        db      "..GGGG....GGGG.."
        db      ".GGGG......GGGG."
        db      ".GGG........GGG."
        db      ".GGG........GGG."
        db      ".GGG........GGG."
        db      ".GGG........GGG."
        db      ".GGG........GGG."
        db      ".GGG........GGG."
        db      "NNNN........NNNN"
        db      "NNNNN......NNNNN"
        db      "NNNNN......NNNNN"
        db      "NNNN........NNNN"
spr_super_jump:
        db      "....GGGGGGGG...."
        db      "...GGGGGGGGGG..."
        db      "..GGGGGGGGGGGG.."
        db      "..GGGGG..GGGGG.."
        db      ".GGGG......GGGG."
        db      ".GGGG......GGGG."
        db      "GGGG........GGGG"
        db      "GGGG........GGGG"
        db      "GGGG........GGGG"
        db      "GGGG........GGGG"
        db      "GGGG........GGGG"
        db      "GGGG........GGGG"
        db      "GGGG........GGGG"
        db      "NNNN........NNNN"
        db      "NNNNN......NNNNN"
        db      "NNNNN......NNNNN"
spr_goomba:
        db      "...P........P..."
        db      "...PP......PP..."
        db      "...PPPPPPPPPP..."
        db      "..PPPPPPPPPPPP.."
        db      ".PPPWWPPPPWWPPP."
        db      ".PPPWKPPPPWKPPP."
        db      ".PPPPPPPPPPPPPP."
        db      ".PPPPPPLLPPPPPP."
        db      ".PPPPPLLLLPPPPP."
        db      ".PPPPPPPPPPPPPP."
        db      "..PPPPPPPPPPPP.."
        db      "...PPPPPPPPPP..."
        db      "....pppppppp...."
        db      "..EEEE....EEEE.."
        db      ".EEEEE....EEEEE."
        db      "..EEE......EEE.."
spr_goomba_flat:
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "....PPPPPPPP...."
        db      "..PPPPPPPPPPPP.."
        db      ".PPPWKPPPPWKPPP."
        db      ".PPPPPPPPPPPPPP."
        db      "..pppppppppppp.."
        db      "..EEEEE..EEEEE.."
spr_koopa:
        db      "..C.C..........."
        db      "..C.C..........."
        db      "..CCC..EEEEEE..."
        db      "..CKC.EEEEEEEE.."
        db      "..CCCEEEENNEEEE."
        db      "..CCCEEENEEENEE."
        db      "..CCCEEENENNEEE."
        db      "..CCCEEENEEEEEE."
        db      "..CCCEEEENNEEEE."
        db      "..CCCCEEEEEEEE.."
        db      "..CCCCCEEEEEE..."
        db      ".CCCCCCCCCCCCC.."
        db      ".CCCCCCCCCCCCCC."
        db      "..CCCCCCCCCCCC.."
        db      "................"
        db      "................"
spr_shell:
        db      "................"
        db      "................"
        db      "................"
        db      "......EEEEEE...."
        db      "....EEEEEEEEEE.."
        db      "...EEEEENNEEEEE."
        db      "..EEEEENEEENEEE."
        db      "..EEEENEENNEEEE."
        db      "..EEEENEEEEEEEE."
        db      "..EEEEENNEEEEEE."
        db      ".CCCCCCCCCCCCCC."
        db      ".CCCCCCCCCCCCCC."
        db      "..CCCCCCCCCCCC.."
        db      "................"
        db      "................"
        db      "................"
spr_mushroom:
        db      "................"
        db      "......CCCC......"
        db      "....CCCCCCCC...."
        db      "...CCLLCCCCLLC.."
        db      "..CCCLLCCCCLLCC."
        db      "..CCCCCCCCCCCCC."
        db      ".CCLLCCCCCCCLLCC"
        db      ".CCLLCCCLLCCCCCC"
        db      ".CCCCCCCLLCCCCCC"
        db      "..WWWWWWWWWWWW.."
        db      "...WWKWWWWKWW..."
        db      "...WWKWWWWKWW..."
        db      "...WWWWWWWWWW..."
        db      "....WWWWWWWW...."
        db      "................"
        db      "................"
spr_coin:
        db      "................"
        db      "......YYYY......"
        db      ".....YYYYYY....."
        db      "....YYYWWYYY...."
        db      "....YYWWYYYY...."
        db      "....YYWYYYYY...."
        db      "....YYWYYYYY...."
        db      "....YYWYYYYY...."
        db      "....YYWYYYYY...."
        db      "....YYWYYYYY...."
        db      "....YYYYYYYY...."
        db      ".....YYYYYY....."
        db      "......YYYY......"
        db      "................"
        db      "................"
        db      "................"
spr_flag:
        db      "................"
        db      "...........CCCCC"
        db      "........CCCCCCCC"
        db      ".....CCCCCCCCCCC"
        db      "..CCCCCCCCCCCCCC"
        db      ".....CCCCCCCCCCC"
        db      "........CCCCCCCC"
        db      "...........CCCCC"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
SPRITE_BYTES   equ     3584
