[org 0x0100]


        jmp     main

; Module 1 : named constants
SCREEN_W        equ 320
SCREEN_H        equ 200
TILE            equ 16
MAP_W           equ 60  ; level width in tiles
MAP_H           equ 12  ; level height in tiles
MAP_SIZE        equ MAP_W*MAP_H  ; 720 bytes per map copy
WORLD_W         equ MAP_W*TILE  ; 960 pixels
CAM_MAX         equ WORLD_W-SCREEN_W  ; 640 = last camera position
CAM_FOLLOW      equ 160  ; screen x where the camera starts to follow
MARIO_MAX_X     equ WORLD_W-TILE  ; 944 = right end of the level
FB_PARAS        equ 0FA0h  ; 64000 bytes / 16 = frame buffer paragraphs
MAP_BOTTOM      equ MAP_H*TILE  ; 192 = pixel row where the map ends (pit)
START_X         equ 32
START_FEET_Y    equ 160
POLE_COL        equ 57  ; map column of the flag pole
CLOUD_COUNT     equ 9

; palette indices (own palette see SetPalette)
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
C_OUTLINE       equ 15  ; solid black used inside sprites

; scan codes (Appendix A.3) and debug keys
SC_ESC          equ 01h
SC_P            equ 19h
SC_ENTER        equ 1Ch
SC_SHIFT        equ 2Ah
SC_SPACE        equ 39h
SC_UP           equ 48h
SC_LEFT         equ 4Bh
SC_RIGHT        equ 4Dh
SC_DOWN         equ 50h
SC_F1           equ 3Bh  ; debug: time = 5 seconds
SC_F2           equ 3Ch  ; debug: coins = 99
SC_F3           equ 3Dh  ; debug: become Super Mario
SC_F4           equ 3Eh  ; debug: warp next to the stairs

; game states (Section 5.12)
ST_TITLE        equ 0
ST_PLAYING      equ 1
ST_PAUSED       equ 2
ST_DYING        equ 3
ST_LIFELOST     equ 4
ST_WINSEQ       equ 5
ST_LEVELDONE    equ 6
ST_GAMEOVER     equ 7
ST_EXIT         equ 8

; tile codes (Appendix A.2)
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

; physics constants 8.8 fixed point (Appendix A.5)
WALK_ACC        equ 0020h
BRAKE_ACC       equ 0040h  ; braking against the movement is faster
FRICTION        equ 0010h
WALK_MAX        equ 0180h
RUN_MAX         equ 0280h
GRAVITY         equ 0040h
JUMP_V          equ 0FA80h  ; 5.5
JUMP_CUT        equ 0FE00h  ; 2.0
MAX_FALL        equ 0400h
STOMP_BOUNCE    equ 0FD00h  ; 3.0
STOMP_BOUNCE_HI equ 0FB00h  ; 5.0 when Space is held
DEATH_HOP       equ 0FB20h  ; about minus 4.9 and rises about 48 pixels
GOOMBA_EDGE_TURN equ 1
GOOMBA_SPEED    equ 0080h
KOOPA_SPEED     equ 00C0h
SHELL_SPEED     equ 0300h
MUSH_SPEED      equ 0100h

; game limits (Appendix A.4)
START_LIVES     equ 3
MAX_LIVES       equ 99
LEVEL_TIME      equ 300
TICKS_PER_SEC   equ 30
INVULN_FRAMES   equ 60  ; 2 seconds
FLAT_FRAMES     equ 30  ; flat Goomba stays 1 second
KICK_GRACE      equ 8  ; shell ignores Mario for 8 frames
DYING_MIN       equ 30
LIFELOST_FRAMES equ 60
MAX_SCORE_HI    equ 000Fh  ; 999999 = 000F423Fh
MAX_SCORE_LO    equ 423Fh
TIMER_DIV       equ 39773  ; 1193182 / 39773 = 30 Hz

; sprite flags
SPR_MIRROR      equ 1
SPR_BLINK       equ 2

; entity records (enemies shells mushrooms): 12 bytes each
E_TYPE          equ 0  ; 0 free 1 Goomba 2 Koopa 3 mushroom
E_STATE         equ 1  ; see ES_* below
E_X             equ 2  ; word whole pixels (world)
E_Y             equ 4  ; word top edge in pixels
E_XF            equ 6  ; byte fraction of x
E_YF            equ 7  ; byte fraction of y
E_DIR           equ 8  ; byte 1 = right 0FFh = left
E_TIMER         equ 9  ; byte flat / kick grace frames
E_VY            equ 10  ; word 8.8 vertical speed
E_SIZE          equ 12
E_MAX           equ 10  ; 6 enemies + room for mushrooms

ET_NONE         equ 0
ET_GOOMBA       equ 1
ET_KOOPA        equ 2
ET_MUSH         equ 3

ES_WAIT         equ 0  ; stands still until close to the screen
ES_WALK         equ 1
ES_FLAT         equ 2  ; flattened Goomba
ES_SHELL        equ 3  ; stationary shell
ES_SLIDE        equ 4  ; sliding shell

FX_MAX          equ 4  ; coin pop effects: 6 bytes each
FX_SIZE         equ 6

; Note: a conditional jump can only reach 127 bytes so a far target is
; reached with the opposite jump over a normal jmp (jne skip / jmp far / skip:)

; PROGRAM ENTRY
main:
        cld
; Module 5: release spare memory then allocate the frame buffer
        mov     bx, 1000h  ; keep exactly 64 KB for the program
        mov     ah, 4Ah  ; DOS: resize memory block (ES = PSP)
        int     21h
        jnc     skip1
        jmp     no_memory
skip1:
        mov     bx, FB_PARAS  ; 64000 bytes in paragraphs
        mov     ah, 48h  ; DOS: allocate memory block
        int     21h
        jnc     skip2
        jmp     no_memory
skip2:
        mov     [fb_seg], ax  ; segment of the off screen frame buffer

        call    BuildMap  ; ASCII level to tile codes (original copy)
        call    BuildSprites  ; ASCII sprites to palette indices
        mov     ax, 0013h  ; Module 2: VGA mode 13h (320x200x256)
        int     10h
        call    SetPalette
        call    InstallHandlers  ; keyboard + timer interrupts

        mov     byte [menu_sel], 0
        mov     ax, ST_TITLE
        push    ax
        call    SetState

main_frame_loop:  ; one iteration = one timer tick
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
; Module 2 : VGA mode 13h palette PutPixel FillRect
; Module 5 : off screen frame buffer (clear with STOSW copy with MOVSW)

; SetPalette
; Purpose : load our 16 game colours into the VGA DAC (ports 3C8h/3C9h)
; Inputs/Outputs : none Changes : none
SetPalette:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     dx, 3C8h
        xor     al, al  ; start at colour 0
        out     dx, al
        inc     dx  ; port 3C9h: R G B (6 bits each)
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

; PutPixel(x y colour)
; Purpose : write one pixel into the frame buffer (clipped to the screen)
; Inputs : [bp+8]=x [bp+6]=y [bp+4]=colour Changes : none
; Offset : y*320 + x = (y<<8) + (y<<6) + x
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
        cmp     ax, SCREEN_W  ; unsigned test also rejects negatives
        jae     PutPixel_out
        mov     bx, [bp + 6]
        cmp     bx, SCREEN_H
        jae     PutPixel_out
        mov     di, bx
        push    cx
        mov     cl, 8
        shl     di, cl
        pop     cx  ; y * 256
        push    cx
        mov     cl, 6
        shl     bx, cl
        pop     cx  ; y * 64
        add     di, bx  ; y * 320
        add     di, ax  ; + x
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

; FillRect(x y w h colour)
; Purpose : fill a rectangle in the frame buffer clipped on all 4 sides
; Inputs : [bp+12]=x [bp+10]=y [bp+8]=w [bp+6]=h [bp+4]=colour
; Changes : none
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
        cmp     ax, 0  ; clip left edge
        jge     FillRect_xl_ok
        add     cx, ax  ; width shrinks by the hidden part
        xor     ax, ax
FillRect_xl_ok:
        mov     si, ax  ; clip right edge
        add     si, cx
        cmp     si, SCREEN_W
        jle     FillRect_xr_ok
        mov     cx, SCREEN_W
        sub     cx, ax
FillRect_xr_ok:
        cmp     cx, 0
        jle     FillRect_out
        cmp     bx, 0  ; clip top edge
        jge     FillRect_yt_ok
        add     dx, bx
        xor     bx, bx
FillRect_yt_ok:
        mov     si, bx  ; clip bottom edge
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
        add     di, ax  ; DI = start offset
        mov     es, [fb_seg]
        mov     al, [bp + 4]
FillRect_row:
        push    cx
        push    di
        rep     stosb  ; one row of the rectangle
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

; ClearFrame(colour)
; Purpose : fill the whole frame buffer with one colour (REP STOSW)
; Inputs : [bp+4]=colour Changes : none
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
        mov     ah, al  ; two pixels per word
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

; PresentFrame
; Purpose : copy the finished frame buffer to video memory A000h with
; one REP MOVSW (after the vertical retrace starts: no tearing)
; Inputs/Outputs : none Changes : none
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
        mov     dx, 3DAh  ; VGA status port bit 3 = vertical retrace
        mov     cx, 0FFFFh
PresentFrame_wait_end:  ; wait until a running retrace is over
        in      al, dx
        test    al, 8
        jz      retrace_exit_1
        loop    PresentFrame_wait_end
retrace_exit_1:
        mov     cx, 0FFFFh
PresentFrame_wait_start:  ; wait for the next retrace (limited)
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
        rep     movsw  ; whole screen in one instruction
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

; Module 4 : sprites

; BuildSprites
; Purpose : the sprite artwork is typed as ASCII pictures. Convert every
; character to its palette index once at start up (in place).
; Inputs/Outputs : none Changes : none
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
        lodsb  ; AL = picture character
        push    cx
        push    di
        mov     di, spr_chars  ; search it in the character list
        mov     cx, SPR_CHARS_LEN
        repne   scasb
        mov     bx, SPR_CHARS_LEN - 1
        sub     bx, cx  ; BX = index of the character
        pop     di
        pop     cx
        mov     al, [spr_cols + bx]  ; palette colour of that character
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

; DrawSprite(x y address flags)
; Purpose : draw a 16x16 sprite into the frame buffer. Colour 0 is
; transparent. Clips at all four screen edges.
; Inputs : [bp+10]=x (signed) [bp+8]=y (signed) [bp+6]=sprite address
; [bp+4]=flags: bit0 mirror left/right bit1 blink (every
; second pixel is skipped = half transparent)
; Changes : none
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
        sub     sp, 4  ; locals: [bp minus 20] rows left [bp minus 22] row base
        mov     es, [fb_seg]
        mov     si, [bp + 6]
        mov     dx, [bp + 8]
        mov     word [bp - 16], 16
DrawSprite_row:
        cmp     dx, SCREEN_H  ; unsigned: also catches negative y
        jb      skip4
        jmp     DrawSprite_skip_row
skip4:
        mov     di, dx  ; row base = y*320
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
        mov     cx, 16  ; CX counts 16..1 along the row
DrawSprite_col:
        lodsb
        test    al, al
        jz      DrawSprite_next_px
        mov     bx, [bp + 10]
        test    byte [bp + 4], SPR_MIRROR
        jnz     DrawSprite_mirror
        add     bx, 16  ; normal: px = x + (16 minus CX)
        sub     bx, cx
        jmp     DrawSprite_have_x
DrawSprite_mirror:
        add     bx, cx  ; mirrored: px = x + CX minus 1
        dec     bx
DrawSprite_have_x:
        cmp     bx, SCREEN_W
        jae     DrawSprite_next_px
        test    byte [bp + 4], SPR_BLINK
        jz      DrawSprite_plot
        mov     ah, bl  ; checkerboard: skip when (px+py) is odd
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
        add     si, 16  ; skip the 16 source bytes of this row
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
; Module 3 : level map and tile drawing
; The level is typed as ASCII text (level_src 12 rows x 60 columns) and
; converted once into tile codes (level_orig). level_work is the copy
; that changes during play (hit blocks taken coins).

; BuildMap
; Purpose : convert the ASCII level text to tile codes in level_orig
; Inputs/Outputs : none Changes : none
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
        repne   scasb  ; position of the character = tile code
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

; ResetMap
; Purpose : restore the working map from the untouched original copy
; with one block move instruction
; Inputs/Outputs : none Changes : none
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

; GetTile(px py) to AX
; Purpose : tile code at a world pixel position (all collision uses this)
; Inputs : [bp+6]=px (signed) [bp+4]=py (signed)
; Outputs : AX = tile code. Left/right of the level counts as solid
; ground; above the map or below it (pit) counts as sky.
; Changes : AX only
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
        shr     ax, cl  ; column = px / 16
        shr     bx, cl  ; row = py / 16
        mov     dx, MAP_W
        push    ax
        mov     ax, bx
        mul     dx  ; row * 60
        pop     bx
        add     bx, ax  ; + column
        xor     ax, ax
        mov     al, [level_work + bx]
        jmp     GetTile_done
GetTile_solid_edge:
        mov     ax, T_GROUND
        jmp     GetTile_done
GetTile_sky:
        xor     ax, ax
GetTile_done:
        mov     [bp - 2], ax  ; return value in the saved AX
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     4

; IsSolid(px py) to AX
; Purpose : 1 if the tile at that world pixel stops Mario (codes 1..10)
; Inputs : [bp+6]=px [bp+4]=py Outputs : AX = 0 or 1
; Changes : AX only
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

; DrawEntities
; Purpose : enemies shells mushrooms and coin pops minus the camera
; (only when on screen: minus 16 < screen_x < 320)
; Changes : none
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
        sub     di, [camera]  ; DI = screen x
        cmp     di, -16
        jg      skip36
        jmp     DrawEntities_next
skip36:
        cmp     di, SCREEN_W
        jge     DrawEntities_next
        xor     dx, dx  ; DX = sprite flags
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
        test    word [frame_no], 8  ; walking animation: swap feet every 8 frames
        jz      DrawEntities_draw
        mov     dx, SPR_MIRROR
        jmp     DrawEntities_draw
DrawEntities_koopa:
        mov     bx, spr_shell
        cmp     byte [si + E_STATE], ES_WALK
        jne     DrawEntities_draw
        mov     bx, spr_koopa
        test    byte [si + E_DIR], 80h  ; the Koopa picture looks left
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

; DrawMario
; Purpose : draw Small (16x16) or Super (16x32) Mario with the right
; pose facing and blinking while invulnerable
; Changes : none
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
        cmp     word [invuln], 0  ; blink: draw only on alternate frames
        je      DrawMario_visible
        test    word [frame_no], 1
        jz      skip38
        jmp     DrawMario_out
skip38:
DrawMario_visible:
        mov     ax, [mx]
        sub     ax, [camera]  ; screen x
        mov     di, ax
        xor     bx, bx  ; BX = pose: 0 stand 1 run 2 jump
        cmp     byte [on_ground], 0
        jne     DrawMario_on_ground
        mov     bx, 2
        jmp     DrawMario_pose_done
DrawMario_on_ground:
        cmp     word [vx], 0
        je      DrawMario_pose_done
        test    byte [anim], 4  ; swap run / stand pictures
        jz      DrawMario_pose_done
        mov     bx, 1
DrawMario_pose_done:
        shl     bx, 1  ; word table index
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
        push    di  ; upper half
        mov     ax, [my]
        sub     ax, 32
        push    ax
        mov     ax, spr_super_top
        push    ax
        push    dx
        call    DrawSprite
        push    di  ; lower half (legs depend on the pose)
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
; DATA (variables grouped by purpose then tables strings and artwork)


; system: timer vectors frame buffer
tick            dw      0  ; incremented by TimerISR (30 per second)
last_tick       dw      0
bios_acc        dw      0  ; decides when the BIOS timer handler is chained
frame_ticks     dw      1  ; ticks since the previous frame
frame_no        dw      0  ; frame counter (animation blinking)
old_int08       dd      0
old_int09       dd      0
handlers_on     db      0
fb_seg          dw      0  ; segment of the 64000 byte frame buffer

; keyboard (Module 7)
key_state       times 128 db 0  ; 1 while the key is held
key_edge        times 128 db 0  ; 1 once per fresh key press

; game
state           db      ST_TITLE
state_timer     dw      0
menu_sel        db      0  ; 0 = START GAME 1 = EXIT
win_phase       db      0
mario_hidden    db      0
arg_temp        dw      0
zero_word       dw      0
score_lo        dw      0  ; 32 bit score (two words)
score_hi        dw      0
coins           dw      0
lives           dw      START_LIVES
time_left       dw      LEVEL_TIME
clock_acc       dw      0  ; ticks collected towards the next second
camera          dw      0  ; world x of the left edge of the screen
flag_y          dw      40  ; y of the flag on the pole
level_bonus     dw      0

; hero (Mario): positions are 16.8 fixed point (word + fraction byte)
; speeds are 8.8 fixed point
mx              dw      0  ; world x of the sprite's left edge
mxf             db      0
my              dw      0  ; world y of the FEET (bottom edge)
myf             db      0
vx              dw      0
vy              dw      0
on_ground       db      0
face            db      0  ; 0 = right 1 = left
form            db      0  ; 0 = Small 1 = Super
hp              db      1  ; health 1 or 2
hero_h          dw      16  ; hitbox height: 16 or 32
invuln          dw      0  ; frames of invulnerability left
stomp_chain     db      0
anim            db      0
jump_ready      db      1
prev_feet       dw      0
mr_x            dw      0  ; Mario's hitbox for entity tests
mr_y            dw      0
dm_col0         dw      0  ; DrawMap scratch
dm_xoff         dw      0

; tables
enemy_tbl       times E_MAX*E_SIZE db 0
fx_tbl          times FX_MAX*FX_SIZE db 0
level_orig      times MAP_SIZE db 0  ; never changed
level_work      times MAP_SIZE db 0  ; changes while playing
small_pose      dw      spr_mario_stand, spr_mario_run, spr_mario_jump
super_pose      dw      spr_super_stand, spr_super_run, spr_super_jump

; palette: 24 colours 6 bits per channel (R G B)
palette_data    db      0,0,0,     23,37,63,  53,8,2,    63,46,28  ; black sky red skin
                db      28,14,2,   50,28,8,   63,50,6,   4,46,8  ; dkbrown brown gold green
                db      2,24,4,    63,63,63,  38,38,38,  6,14,56  ; dkgreen white grey blue
                db      46,26,10,  58,40,18,  63,60,10,  0,0,0  ; (spare) tan yellow outline
                db      36,12,48,  52,30,60,  63,38,4,   63,34,44  ; purple lilac orange pink
                db      6,44,48,   0,0,0,     0,0,0,     0,0,0  ; teal

; character lists used by BuildMap and BuildSprites
map_chars       db      ".#BQME[]()SoF"
MAP_CHARS_LEN   equ     13
spr_chars       db      ".RSNBYGgWKODXTPpELC"
SPR_CHARS_LEN   equ     19
spr_cols        db      0, C_RED, C_SKIN, C_DKBROWN, C_BLUE, C_YELLOW, C_GREEN, C_DKGREEN
                db      C_WHITE, C_OUTLINE, C_BROWN, C_GOOMBA, C_GRAY, C_TAN, 16, 17, 18, 19, 20

; strings (zero terminated; font has 0 to 9 A Z minus : ! ?)
msg_nomem       db      "Not enough memory.", 13, 10, "$"

; the level: 60 columns x 12 rows one character per tile
; . sky # ground B brick Q ? block(coin) M ? block(mushroom) E empty
; [ ] top of pipe ( ) body of pipe S stair block o coin F flag pole
level_src:
        db      "............................................................"  ; row 0
        db      "............................................................"  ; row 1
        db      ".........................................................F.."  ; row 2
        db      ".........................................................F.."  ; row 3
        db      ".........................................................F.."  ; row 4
        db      ".........................................................F.."  ; row 5
        db      "......Q.M.Q.BBB.......oo........MQ..........BBB......S...F.."  ; row 6
        db      ".................ooo......[]..........oo....ooo.....SS...F.."  ; row 7
        db      "....oo................[]..().......................SSS...F.."  ; row 8
        db      "......................()..()......................SSSS...S.."  ; row 9
        db      "#################...##################..####################"  ; row 10
        db      "#################...##################..####################"  ; row 11

; sprite artwork: 16x16 one character = one pixel (converted by BuildSprites)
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
