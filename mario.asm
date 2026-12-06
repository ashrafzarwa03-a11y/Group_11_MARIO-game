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

; Module 7 : keyboard interrupt (INT 09h)
; Keeps key_state[scan] = 1 while a key is held and key_edge[scan] = 1
; once per new key press (auto repeat is ignored). Arrow keys send an
; E0h byte first; it is skipped and the code after it is used.
KbdISR:
        push    ax
        push    bx
        push    ds
        mov     ax, cs
        mov     ds, ax
        in      al, 60h  ; scan code from the keyboard controller
        cmp     al, 0E0h  ; extended key prefix: ignore the prefix
        je      KbdISR_done
        cmp     al, 0E1h  ; Pause key prefix: ignore as well
        je      KbdISR_done
        mov     bl, al
        and     bl, 7Fh  ; bits 0 to 6 = key number
        xor     bh, bh
        test    al, 80h  ; bit 7 set = key released
        jnz     KbdISR_release
        cmp     byte [key_state + bx], 0
        jne     KbdISR_done
        mov     byte [key_state + bx], 1
        mov     byte [key_edge + bx], 1
        jmp     KbdISR_done
KbdISR_release:
        mov     byte [key_state + bx], 0
KbdISR_done:
        mov     al, 20h  ; end of interrupt to the PIC
        out     20h, al
        pop     ds
        pop     bx
        pop     ax
        iret

; Module 8 : timer interrupt (INT 08h) at 30 Hz.
; Counts ticks for the game loop. The original BIOS handler is called
; only on 18.2 times per second (16 bit accumulator overflow) so that
; the DOS clock keeps correct time.
TimerISR:
        inc     word [cs:tick]
        push    ax
        mov     ax, [cs:bios_acc]
        add     ax, TIMER_DIV
        mov     [cs:bios_acc], ax
        jc      TimerISR_chain
        mov     al, 20h  ; otherwise acknowledge the PIC ourselves
        out     20h, al
        pop     ax
        iret
TimerISR_chain:
        pop     ax
        jmp     far [cs:old_int08]  ; BIOS handler does EOI and IRET

; InstallHandlers
; Purpose : save old vectors hook INT 08h and INT 09h set timer to 30 Hz
; Inputs : none Outputs : handlers_on = 1
; Changes : none (all registers preserved)
InstallHandlers:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    es
        mov     ax, 3508h  ; DOS: get vector 08h to ES:BX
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
        mov     dx, TimerISR  ; DOS: set vector (DS:DX = handler)
        mov     ax, 2508h
        int     21h
        mov     dx, KbdISR
        mov     ax, 2509h
        int     21h
        mov     al, 36h  ; PIT channel 0 mode 3 lobyte/hibyte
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

; WaitTick
; Purpose : wait until the timer interrupt has counted a new tick so
; the game speed is the same on every computer
; Outputs : frame_ticks = ticks since the previous frame (1..4)
; Changes : none
WaitTick:
        push    ax
        push    bx
WaitTick_wait:
        mov     ax, [tick]
        cmp     ax, [last_tick]
        je      WaitTick_wait
        mov     bx, ax  ; (BX saved below)
        sub     ax, [last_tick]
        cmp     ax, 4
        jbe     WaitTick_ok
        mov     ax, 4  ; after a long stall do not jump ahead
WaitTick_ok:
        mov     [frame_ticks], ax
        mov     [last_tick], bx
        inc     word [frame_no]
        pop     bx
        pop     ax
        ret

; ConsumeKey(scancode) to AX
; Purpose : was the key newly pressed since the last call? Clears the flag.
; Outputs : AX = 1 if pressed else 0 Changes : AX only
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
        xchg    al, [key_edge + bx]  ; read the flag and clear it
        mov     [bp - 2], ax  ; result goes into the saved AX
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2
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

; Module 13 (part) : text and numbers with our own 5x7 bitmap font

; DrawGlyph(x y char colour scale)
; Purpose : draw one character; every font pixel becomes scale x scale pixels
; Inputs : [bp+12]=x [bp+10]=y [bp+8]=char [bp+6]=colour [bp+4]=scale
; Changes : none
DrawGlyph:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        sub     sp, 4  ; locals: [bp minus 18] row [bp minus 20] glyph pointer
        mov     ax, [bp + 8]
        cmp     al, '0'
        jb      DrawGlyph_not_digit
        cmp     al, '9'
        ja      DrawGlyph_not_digit
        sub     al, '0'  ; digits are glyphs 0..9
        jmp     DrawGlyph_have_index
DrawGlyph_not_digit:
        cmp     al, 'A'
        jb      DrawGlyph_symbols
        cmp     al, 'Z'
        ja      DrawGlyph_symbols
        sub     al, 'A' - 10  ; letters are glyphs 10..35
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
        jmp     DrawGlyph_out  ; space or unknown: draw nothing
DrawGlyph_sym_ok:
        mov     al, ah
DrawGlyph_have_index:
        xor     ah, ah
        mov     bl, 7
        mul     bl  ; AX = index * 7 bytes per glyph
        add     ax, font_data
        mov     [bp - 16], ax
        mov     word [bp - 14], 0
DrawGlyph_glyph_row:
        mov     si, [bp - 16]
        mov     bx, [bp - 14]
        mov     al, [si + bx]  ; 5 pixel bits of this row
        push    cx
        mov     cl, 3
        shl     al, cl
        pop     cx  ; bit 7 = leftmost pixel
        xor     si, si  ; SI = column 0..4
DrawGlyph_glyph_col:
        shl     al, 1  ; carry = this pixel
        jnc     DrawGlyph_no_pixel
        push    ax
        mov     ax, si  ; px = x + col*scale
        mul     word [bp + 4]
        add     ax, [bp + 12]
        push    ax
        mov     ax, [bp - 14]  ; py = y + row*scale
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

; DrawText(x y string colour scale)
; Purpose : draw a zero terminated string; characters are 6*scale apart
; Inputs : [bp+12]=x [bp+10]=y [bp+8]=string address [bp+6]=colour
; [bp+4]=scale Changes : none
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
        add     di, ax  ; next character position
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

; DrawNumber(x y hi lo digits colour scale)
; Purpose : print the 32 bit number hi:lo as 'digits' zero padded decimal
; digits. Digits come from repeated division by 10 (32 bit
; division in two 16 bit steps); the remainders are pushed on
; the stack and popped in reverse order = most significant first.
; Inputs : [bp+16]=x [bp+14]=y [bp+12]=hi [bp+10]=lo [bp+8]=digits
; [bp+6]=colour [bp+4]=scale Changes : none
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
        mov     ax, [bp + 12]  ; high word / 10
        xor     dx, dx
        div     bx
        mov     [bp + 12], ax
        mov     ax, [bp + 10]  ; (remainder:low word) / 10
        div     bx
        mov     [bp + 10], ax
        push    dx  ; remainder = next digit (least significant first)
        loop    DrawNumber_divide
        mov     di, [bp + 16]
        mov     cx, [bp + 8]
DrawNumber_show:
        pop     ax  ; most significant digit first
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

; DrawHeart(x y filled)
; Purpose : draw one 8x6 heart from a bit pattern (red when filled
; dark grey when empty)
; Inputs : [bp+8]=x [bp+6]=y [bp+4]=filled (0/1) Changes : none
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
        xor     bx, bx  ; BX = row 0..5
DrawHeart_hrow:
        mov     al, [si + bx]
        xor     cx, cx  ; CX = column 0..7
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

; ColumnSolid(px ytop yend) to AX
; Purpose : is any tile on the vertical line x = px from ytop up to (not
; including) yend solid? Samples every 16 pixels plus the
; last pixel row so no tile in between is missed.
; Inputs : [bp+8]=px [bp+6]=ytop [bp+4]=yend Outputs : AX = 0/1
; Changes : AX only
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

; RowSolid(py xleft xright) to AX
; Purpose : is any tile on the horizontal line y = py from xleft to xright
; (inclusive) solid? (used for feet and head tests)
; Inputs : [bp+8]=py [bp+6]=xleft [bp+4]=xright Outputs : AX = 0/1
; Changes : AX only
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

; MoveFixed(pWhole pFrac delta)
; Purpose : add a signed 8.8 speed to a position stored as a whole pixel
; word plus a fraction byte (16.8 fixed point)
; Inputs : [bp+8]=address of the whole word [bp+6]=address of the
; fraction byte [bp+4]=delta (8.8 two's complement)
; Changes : none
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
        add     dl, al  ; fraction + low byte of the speed
        mov     [bx], dl  ; (carry flag = pixel boundary crossed)
        mov     al, ah
        cbw  ; AX = signed whole pixel part (flags unchanged)
        adc     [si], ax  ; whole part + carry
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; RectOverlap(ax ay aw ah bx by bw bh) to AX
; Purpose : do two rectangles overlap? (entity collision Section 5.6)
; Inputs : [bp+18]=ax [bp+16]=ay [bp+14]=aw [bp+12]=ah
; [bp+10]=bx [bp+8]=by [bp+6]=bw [bp+4]=bh
; Outputs : AX = 1 if they overlap else 0 Changes : AX only
RectOverlap:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     ax, [bp + 10]  ; a.x < b.x + b.w ?
        add     ax, [bp + 6]
        cmp     [bp + 18], ax
        jge     RectOverlap_no
        mov     ax, [bp + 18]  ; b.x < a.x + a.w ?
        add     ax, [bp + 14]
        cmp     [bp + 10], ax
        jge     RectOverlap_no
        mov     ax, [bp + 8]  ; a.y < b.y + b.h ?
        add     ax, [bp + 4]
        cmp     [bp + 16], ax
        jge     RectOverlap_no
        mov     ax, [bp + 16]  ; b.y < a.y + a.h ?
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

; DrawMap
; Purpose : draw the visible part of the working map. First column =
; camera/16 pixel offset = camera mod 16 so the picture
; scrolls one pixel at a time. Draws 20 columns + 1 partial.
; Inputs : camera Outputs : none Changes : none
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
        mov     [dm_col0], ax  ; first map column on screen
        mov     ax, [camera]
        and     ax, 15
        neg     ax
        mov     [dm_xoff], ax  ; screen x of that column = (camera mod 16)
        xor     si, si  ; SI = screen column 0..20
DrawMap_column:
        mov     ax, [dm_col0]
        add     ax, si  ; map column
        cmp     ax, MAP_W
        jae     DrawMap_out
        mov     di, ax
        xor     bx, bx  ; BX = map row 0..11
DrawMap_row:
        mov     ax, bx  ; index = row*60 + column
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
        mov     cx, ax  ; CX = tile code
        mov     ax, si  ; x = screen column * 16 + offset
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        add     ax, [dm_xoff]
        push    ax
        mov     ax, bx  ; y = row * 16
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        push    ax
        push    cx
        call    DrawTile  ; DrawTile(x y code)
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
; Tile artwork (drawn with FillRect) background and HUD

; Helpers for readable drawing code. SI = tile x DI = tile y.

; DrawTile(x y code)
; Purpose : draw one 16x16 tile at screen position (x y)
; Inputs : [bp+8]=x (signed) [bp+6]=y [bp+4]=tile code (Appendix A.2)
; Changes : none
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

DrawTile_ground:  ; brown earth with a brick pattern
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

DrawTile_brick:  ; light bricks with dark mortar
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

DrawTile_qblock:  ; golden block with a question mark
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

DrawTile_empty:  ; used up block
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

DrawTile_stair:  ; solid grey step block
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

DrawTile_coin:  ; loose coin: a sprite blinks its width
        push    si
        push    di
        mov     ax, spr_coin
        push    ax
        mov     ax, 0
        push    ax
        call    DrawSprite
        jmp     DrawTile_out

DrawTile_pole:  ; flag pole piece (ball on the top piece)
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

; DrawBackground
; Purpose : clouds scrolling at half the camera speed (bonus: parallax)
; the castle behind the flag pole and the sliding flag
; Inputs : camera flag_y Changes : none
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
        mov     ax, [si]  ; world x of the cloud
        mov     bx, [camera]
        shr     bx, 1  ; half speed
        sub     ax, bx
        cmp     ax, -40
        jl      DrawBackground_next_cloud
        cmp     ax, SCREEN_W
        jge     DrawBackground_next_cloud
        mov     dx, [si + 2]  ; y of the cloud
        mov     bx, ax  ; BX = x DX = y
        mov     ax, bx  ; three overlapping boxes = a cloud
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
; castle (world x 928..959)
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
        mov     bx, 0  ; three battlements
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
        mov     ax, 128  ; door
        push    ax
        mov     ax, 16
        push    ax
        mov     ax, 32
        push    ax
        mov     ax, C_BLACK
        push    ax
        call    FillRect
DrawBackground_flag:
; the flag hangs on the pole at column 57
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

; DrawHUD (Module 13)
; Purpose : top 16 pixel strip: SCORE COINS WORLD TIME LIVES HEALTH.
; Never scrolls. Time turns red and blinks below 100 (bonus).
; Inputs : score_hi/lo coins world time lives form Changes : none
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
        test    word [frame_no], 8  ; blink when the clock is below 100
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
        mov     ax, 1  ; first heart is filled while HP is 1 or 2
        cmp     byte [hp], 0
        jne     DrawHUD_heart1
        xor     ax, ax  ; HP 0 (dying): no hearts
DrawHUD_heart1:
        mov     word [arg_temp], 256
        push    word [arg_temp]
        mov     word [arg_temp], 9
        push    word [arg_temp]
        push    ax
        call    DrawHeart
        xor     ax, ax  ; second heart only for Super Mario (HP 2)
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
; Module 9 : player movement and physics (8.8 fixed point)
; Module 10 : tile collision (one axis at a time)
; Module 6 : camera
; Module 13 : score lives coins (AddScore AddCoin AddLife)

; AccelVx(max)
; Purpose : accelerate Mario's horizontal speed in the POSITIVE direction
; (the caller negates vx first for the left direction).
; Braking against the movement is faster than normal acceleration.
; Above the limit (Shift released) he slows down by friction.
; Inputs : [bp+4]=maximum speed (8.8) Outputs : vx changed
; Changes : none
AccelVx:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        mov     cx, [vx]  ; old speed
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
        mov     ax, cx  ; over the limit: only friction slows us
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

; SetForm(form)
; Purpose : switch Small (0) / Super (1) Mario: HP and hitbox height
; follow. The feet stay fixed (the top is feet minus height).
; Inputs : [bp+4]=form Changes : none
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
        mov     [hp], al  ; HP = form + 1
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

; UpdateMario (frame step 3)
; Purpose : keys to speed gravity jump move X then Y with tile collision
; Inputs : key_state hero variables Outputs : hero variables
; Changes : none
UpdateMario:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [my]
        mov     [prev_feet], ax  ; feet of the previous frame (stomp test)

; horizontal speed
        mov     bx, WALK_MAX
        cmp     byte [key_state + SC_SHIFT], 0
        je      UpdateMario_have_max
        mov     bx, RUN_MAX  ; Left Shift = run
UpdateMario_have_max:
        xor     dx, dx  ; DX = +1 right minus 1 left 0 none/both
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
        neg     word [vx]  ; mirror the problem: left = right with vx
        push    bx
        call    AccelVx
        neg     word [vx]
        jmp     UpdateMario_vertical_speed
UpdateMario_friction:  ; no key: slow down to zero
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

; gravity and jump
UpdateMario_vertical_speed:
        mov     ax, [vy]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL
        jle     UpdateMario_grav_ok
        mov     ax, MAX_FALL  ; limit the falling speed
UpdateMario_grav_ok:
        mov     [vy], ax
        cmp     byte [key_state + SC_SPACE], 0
        jne     UpdateMario_space_down
        mov     byte [jump_ready], 1  ; Space released: next press may jump
        cmp     word [vy], JUMP_CUT  ; variable height: cut a rising jump
        jge     UpdateMario_jump_done
        mov     word [vy], JUMP_CUT
        jmp     UpdateMario_jump_done
UpdateMario_space_down:
        cmp     byte [on_ground], 0  ; only from solid ground (no double jump)
        je      UpdateMario_jump_done
        cmp     byte [jump_ready], 0  ; and only after a fresh key press
        je      UpdateMario_jump_done
        mov     word [vy], JUMP_V
        mov     byte [on_ground], 0
        mov     byte [jump_ready], 0
UpdateMario_jump_done:

; move X then collide move Y then collide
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

; walking animation counter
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

; ResolveMarioX
; Purpose : after the horizontal move push Mario out of walls and keep
; him inside the level (never past x = 944)
; Changes : none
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
        mov     bx, [mx]  ; moving right: test the right edge column
        add     bx, 13  ; (hitbox = x+2 .. x+13 12 pixels wide)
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
        pop     cx  ; tile column hit
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx
        sub     ax, 14  ; stand against its left side
        mov     [mx], ax
        jmp     ResolveMarioX_stop
ResolveMarioX_left:
        mov     bx, [mx]  ; moving left: test the left edge column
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
        sub     ax, 2  ; stand against its right side
        mov     [mx], ax
ResolveMarioX_stop:
        mov     byte [mxf], 0
        mov     word [vx], 0
ResolveMarioX_limits:
        cmp     word [mx], MARIO_MAX_X  ; right end of the level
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

; ResolveMarioY
; Purpose : after the vertical move: land on floors (resets the stomp
; chain) or bump the head on ceilings and trigger the block
; Changes : none
ResolveMarioY:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     bx, [mx]
        add     bx, 2  ; left foot / head sample
        mov     cx, bx
        add     cx, 11  ; right sample (x+13)
        cmp     word [vy], 0
        jl      ResolveMarioY_rising
        push    word [my]  ; pixel row just below the feet
        push    bx
        push    cx
        call    RowSolid
        test    ax, ax
        jz      ResolveMarioY_in_air
        mov     ax, [my]  ; land: stand exactly on the tile top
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
        sub     dx, [hero_h]  ; DX = top pixel row of Mario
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
        pop     cx  ; SI = tile row that was hit
        mov     ax, si
        inc     ax
        push    cx
        mov     cl, 4
        shl     ax, cl
        pop     cx  ; new top = just below that tile row
        add     ax, [hero_h]
        mov     [my], ax
        mov     byte [myf], 0
        mov     word [vy], 0  ; he starts falling
        mov     ax, [mx]
        add     ax, 8  ; centre of the head decides which block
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

; UpdateCamera (Module 6 frame step 8 rule of Section 5.3)
; Purpose : follow Mario once he passes screen x = 160 never scroll left
; stop at the end of the level keep Mario inside the left edge
; Inputs : mx camera Outputs : camera mx vx
; Changes : none
UpdateCamera:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     ax, [mx]
        sub     ax, [camera]  ; screen_x = world_x minus camera_x
        cmp     ax, CAM_FOLLOW
        jle     UpdateCamera_left_wall
        mov     ax, [mx]
        sub     ax, CAM_FOLLOW  ; new camera = Mario minus 160
        cmp     ax, CAM_MAX
        jle     UpdateCamera_not_past_end
        mov     ax, CAM_MAX  ; clamp at the last position
UpdateCamera_not_past_end:
        cmp     ax, [camera]  ; never decrease
        jle     UpdateCamera_left_wall
        mov     [camera], ax
UpdateCamera_left_wall:
        mov     ax, [mx]
        cmp     ax, [camera]
        jge     UpdateCamera_out
        mov     ax, [camera]  ; invisible wall at the left edge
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

; AddScore(points) (the ONLY place where score changes)
; Purpose : 32 bit score += points with ADD/ADC clamped to 999 999
; Inputs : [bp+4]=points (0..65535) Changes : none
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

; AddLife
; Purpose : lives + 1 (never above 99) Changes : none
AddLife:
        cmp     word [lives], MAX_LIVES
        jae     AddLife_out
        inc     word [lives]
AddLife_out:
        ret

; AddCoin
; Purpose : coins + 1; the 100th coin gives a life and the counter
; returns to 0 (no points for it) Changes : none
AddCoin:
        inc     word [coins]
        cmp     word [coins], 100
        jb      AddCoin_out
        mov     word [coins], 0
        call    AddLife
AddCoin_out:
        ret
; Module 11 : enemies and shells (table of 12 byte records)
; Module 12 : blocks coins mushroom
; Module 10 : entity collision (stomp / hurt / kick / collect)

; EntityStep(record speed edge_check)
; Purpose : one frame of physics for one entity: walk in its direction at
; 'speed' (turn around at walls; optionally at platform edges)
; then apply gravity and land on floors.
; Inputs : [bp+8]=record address [bp+6]=speed (8.8 positive)
; [bp+4]=1 to turn around at platform edges (Koopa)
; Changes : none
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
        neg     ax  ; walking left = negative speed
EntityStep_move:
        mov     bx, si
        add     bx, E_X
        push    bx
        mov     bx, si
        add     bx, E_XF
        push    bx
        push    ax
        call    MoveFixed
        mov     dx, [si + E_X]  ; DX = x of the leading edge pixel
        test    byte [si + E_DIR], 80h
        jnz     EntityStep_have_lead
        add     dx, 15
EntityStep_have_lead:
        mov     bx, [si + E_Y]
        push    dx  ; wall ahead? (rows y+1 .. y+14)
        mov     ax, bx
        add     ax, 1
        push    ax
        mov     ax, bx
        add     ax, 15
        push    ax
        call    ColumnSolid
        test    ax, ax
        jz      EntityStep_no_wall
        mov     ax, dx  ; snap to the wall and turn around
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
        sub     ax, 16  ; hit a wall on the right
        jmp     EntityStep_snap_done
EntityStep_snap_left:
        add     ax, 16  ; hit a wall on the left
EntityStep_snap_done:
        mov     [si + E_X], ax
        mov     byte [si + E_XF], 0
        neg     byte [si + E_DIR]
        jmp     EntityStep_vertical
EntityStep_no_wall:
        cmp     word [bp + 4], 0
        je      EntityStep_vertical
        cmp     word [si + E_VY], 0  ; only while standing on the ground
        jne     EntityStep_vertical
        push    dx  ; is there floor under the leading foot?
        mov     ax, bx
        add     ax, 16
        push    ax
        call    IsSolid
        test    ax, ax
        jnz     EntityStep_vertical
        neg     byte [si + E_DIR]  ; platform edge: turn around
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
        add     bx, 16  ; pixel row under the feet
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
        and     bx, 0FFF0h  ; stand on the tile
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

; EntityBump(record)
; Purpose : a walking Goomba/Koopa turns around when it walks into
; another walking Goomba/Koopa
; Inputs : [bp+4]=record address Changes : none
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
        mov     ax, [di + E_Y]  ; same height?
        sub     ax, [si + E_Y]
        cmp     ax, 10
        jge     EntityBump_next
        cmp     ax, -10
        jle     EntityBump_next
        mov     ax, [di + E_X]  ; AX = other.x minus my.x
        sub     ax, [si + E_X]
        cmp     ax, 14
        jge     EntityBump_next
        cmp     ax, -14
        jle     EntityBump_next
        test    byte [si + E_DIR], 80h  ; is it in front of me?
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

; ShellKills(record)
; Purpose : a sliding shell removes every Goomba/Koopa it touches (+500)
; Inputs : [bp+4]=shell record address Changes : none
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

; UpdateEntities (frame step 4)
; Purpose : walk through the entity table: activation walking flat timer
; shell states removal (far left of the camera / below the map)
; Changes : none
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
        mov     ax, [si + E_X]  ; more than 32 pixels left of the screen?
        mov     bx, [camera]
        sub     bx, 48  ; (32 + one 16 pixel sprite)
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
UpdateEntities_wait:  ; start walking when one tile from the screen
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

; StompScore
; Purpose : award the stomp chain points for this stomp (table 11th and
; later stomps give a life) and advance the chain counter
; Changes : none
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

; HurtMario
; Purpose : an enemy touched Mario (Section 5.7). Super Mario shrinks and
; is invulnerable for 2 s; Small Mario dies.
; Changes : none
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
        mov     ax, 0  ; Super to Small feet stay where they are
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

; StompEnemy(record)
; Purpose : Mario landed on an enemy: Goomba is flattened Koopa (or a
; sliding shell) becomes a stationary shell; chain points; bounce
; Inputs : [bp+4]=record address Changes : none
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

; BounceMario
; Purpose : upward speed after a stomp (higher while Space is held)
; Changes : none
BounceMario:
        mov     word [vy], STOMP_BOUNCE
        cmp     byte [key_state + SC_SPACE], 0
        je      BounceMario_out
        mov     word [vy], STOMP_BOUNCE_HI
BounceMario_out:
        mov     byte [on_ground], 0
        ret

; KickShell(record)
; Purpose : kick a stationary shell: +400 it slides away from Mario and
; ignores him for 8 frames so the kick cannot hurt
; Inputs : [bp+4]=record address Changes : none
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
        mov     byte [si + E_DIR], 1  ; Mario on its left: slide right
        mov     ax, [mx]
        cmp     ax, [si + E_X]
        jl      KickShell_dir_ok
        mov     byte [si + E_DIR], 0FFh  ; Mario on its right: slide left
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

; ResolveEntities (frame step 5)
; Purpose : Mario against map coins and every entity in the order of the
; collision table of Section 5.6:
; stomp / hurt / kick / collect / shell contact
; Changes : none
ResolveEntities:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        call    CollectMapCoins
        mov     ax, [mx]  ; Mario's hitbox: 12 wide centred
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
        xor     bl, bl  ; BL = 1 when this is a stomp:
        cmp     word [vy], 0  ; Mario moving down and his feet
        jle     ResolveEntities_stomp_known
        mov     ax, [si + E_Y]  ; enemy in the previous frame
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
        cmp     byte [si + E_TIMER], 0  ; grace period after a stomp/kick
        jne     ResolveEntities_next
        push    si
        call    KickShell
        test    bl, bl
        jz      ResolveEntities_next
        mov     word [vy], STOMP_BOUNCE  ; stomping a shell also bounces a little
        mov     byte [on_ground], 0
        jmp     ResolveEntities_next
ResolveEntities_sliding_shell:
        cmp     byte [si + E_TIMER], 0
        jne     ResolveEntities_next
        test    bl, bl
        jz      ResolveEntities_hurt
        push    si
        call    StompEnemy  ; stomping a sliding shell stops it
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

; CheckDeathAndFlag (frame step 7)
; Purpose : pit death (top of Mario below the map) clock at 0 and
; touching the flag pole (starts the win sequence)
; Changes : none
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
        cmp     ax, MAP_BOTTOM  ; y >= 192: fell into a pit
        jl      CheckDeathAndFlag_not_pit
        mov     ax, 0
        push    ax
        call    StartDying
        jmp     CheckDeathAndFlag_out
CheckDeathAndFlag_not_pit:
        cmp     word [time_left], 0  ; the clock ran out
        jne     CheckDeathAndFlag_not_time
        mov     ax, 1
        push    ax
        call    StartDying
        jmp     CheckDeathAndFlag_out
CheckDeathAndFlag_not_time:
        mov     bx, [mx]
        add     bx, 8  ; centre of Mario
        mov     si, [my]
        sub     si, [hero_h]  ; SI = scan from the head down to the feet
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

; UpdateTimers (frame step 6)
; Purpose : the 300 second clock (one unit per 30 timer ticks counted from
; the real tick counter) invulnerability frames effects
; Changes : none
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

enemy_init:  ; 4 Blobbers (Goomba rules) 2 Snailers (Koopa rules)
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
        times   4*E_SIZE db 0  ; four free slots (mushrooms)

chain_points    dw      100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000
cloud_table     dw      30,26, 130,44, 230,28, 330,46, 430,26, 530,42, 630,30, 90,60, 480,62
small_pose      dw      spr_mario_stand, spr_mario_run, spr_mario_jump
super_pose      dw      spr_super_stand, spr_super_run, spr_super_jump
heart_rows      db      066h, 0FFh, 0FFh, 07Eh, 03Ch, 018h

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
str_score       db      "SCORE", 0
str_coins       db      "COINS", 0
str_world       db      "WORLD", 0
str_world_no    db      "1-1", 0
str_time        db      "TIME", 0
str_lives       db      "LIVES", 0
str_health      db      "HEALTH", 0
str_x           db      "X", 0

; 5x7 bitmap font: 7 bytes per glyph 5 pixel bits per row (bit 4 = left)
; order: 0 to 9 A Z ' ' ':' '!' '?'
font_data:
        db 0Eh,11h,13h,15h,19h,11h,0Eh  ; 0
        db 04h,0Ch,04h,04h,04h,04h,0Eh  ; 1
        db 0Eh,11h,01h,02h,04h,08h,1Fh  ; 2
        db 1Fh,02h,04h,02h,01h,11h,0Eh  ; 3
        db 02h,06h,0Ah,12h,1Fh,02h,02h  ; 4
        db 1Fh,10h,1Eh,01h,01h,11h,0Eh  ; 5
        db 06h,08h,10h,1Eh,11h,11h,0Eh  ; 6
        db 1Fh,01h,02h,04h,08h,08h,08h  ; 7
        db 0Eh,11h,11h,0Eh,11h,11h,0Eh  ; 8
        db 0Eh,11h,11h,0Fh,01h,02h,0Ch  ; 9
        db 0Eh,11h,11h,1Fh,11h,11h,11h  ; A
        db 1Eh,11h,11h,1Eh,11h,11h,1Eh  ; B
        db 0Eh,11h,10h,10h,10h,11h,0Eh  ; C
        db 1Eh,11h,11h,11h,11h,11h,1Eh  ; D
        db 1Fh,10h,10h,1Eh,10h,10h,1Fh  ; E
        db 1Fh,10h,10h,1Eh,10h,10h,10h  ; F
        db 0Eh,11h,10h,17h,11h,11h,0Fh  ; G
        db 11h,11h,11h,1Fh,11h,11h,11h  ; H
        db 0Eh,04h,04h,04h,04h,04h,0Eh  ; I
        db 07h,02h,02h,02h,02h,12h,0Ch  ; J
        db 11h,12h,14h,18h,14h,12h,11h  ; K
        db 10h,10h,10h,10h,10h,10h,1Fh  ; L
        db 11h,1Bh,15h,15h,11h,11h,11h  ; M
        db 11h,11h,19h,15h,13h,11h,11h  ; N
        db 0Eh,11h,11h,11h,11h,11h,0Eh  ; O
        db 1Eh,11h,11h,1Eh,10h,10h,10h  ; P
        db 0Eh,11h,11h,11h,15h,12h,0Dh  ; Q
        db 1Eh,11h,11h,1Eh,14h,12h,11h  ; R
        db 0Fh,10h,10h,0Eh,01h,01h,1Eh  ; S
        db 1Fh,04h,04h,04h,04h,04h,04h  ; T
        db 11h,11h,11h,11h,11h,11h,0Eh  ; U
        db 11h,11h,11h,11h,11h,0Ah,04h  ; V
        db 11h,11h,11h,15h,15h,15h,0Ah  ; W
        db 11h,11h,0Ah,04h,0Ah,11h,11h  ; X
        db 11h,11h,11h,0Ah,04h,04h,04h  ; Y
        db 1Fh,01h,02h,04h,08h,10h,1Fh  ; Z
        db 00h,00h,00h,1Fh,00h,00h,00h
        db 00h,04h,04h,00h,04h,04h,00h  ; :
        db 04h,04h,04h,04h,04h,00h,04h  ; !
        db 0Eh,11h,01h,02h,04h,00h,04h  ; ?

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
