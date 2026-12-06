# Super Mario Engine

EL2003 Computer Organization and Assembly Language, Fall 2026. Instructor: Muhammad Talha Dar.
Group no.: 11  Section: 3A  Repository: https://github.com/ashrafzarwa03-a11y/Group_11_MARIO-game

16-bit x86 real-mode platformer, NASM `.COM` (ORG 100h), VGA mode 13h, runs in DOSBox.

## Team

| Name | Roll number | Modules built |
|---|---|---|
| Zarwa | 25F-3041 | 2 Video mode and colours, 3 Level map and tiles, 6 Camera, 10 Collision, 15 Win, lose, restart and exit |
| Areej | 25F-3034 | 5 Frame buffer, 8 Timer interrupt, 12 Blocks, coins and mushroom, 13 Score, health and HUD, 14 Game states and screens |
| Rameesha | 25F-3022 | 1 Skeleton and constants, 4 Sprites, 7 Keyboard interrupt, 9 Player physics, 11 Enemies and shells |

The three lines shown on the title screen are at the top of `mario.asm` (`team_line1` to `team_line3`). Use capital letters, digits and the dash only, then build again.

## Build and run
In a clean DOSBox session (`mount c c:\AssmSoft`, then `c:`):
```
nasm mario.asm -o MARIO.COM
MARIO.COM
```
`build.bat` runs the same NASM command. Output is about 17 KB. A 64 KB off-screen frame buffer is allocated with INT 21h AH=48h, after the program shrinks its own memory block with AH=4Ah.

## Controls
Left / Right = walk, Left Shift = run, Space = jump (hold for a higher jump), Up / Down = move the menu highlight, Enter = select / continue, P = pause / resume, Esc = back to title (Esc at the title exits to DOS).

## Debug keys
These work while playing and are meant for the live demo.

| Key | Effect | What it lets you check |
|---|---|---|
| F1 | Clock set to 5 seconds | Death when the clock reaches 0 |
| F2 | Coins set to 99 | One more coin gives +1 life and coins go back to 0 |
| F3 | Mario becomes Super | Two hearts, brick breaking, damage shrinking him |
| F4 | Mario moves near the stairs | Flag pole points and the time bonus |

## Design summary
- Only plain 8086 instructions are used (checked by assembling with `cpu 8086`), with no macros. Registers are saved with plain push and pop, shifts by more than 1 go through CL, and a far conditional jump is written as the opposite jump over a normal jmp. The game states are chosen with a cmp chain.
- Own INT 09h (keyboard: key_state and one-shot key_edge, E0/E1 ignored) and INT 08h (30 Hz game tick, BIOS chained at 18.2 Hz with a 16-bit accumulator). Both vectors and the PIT rate are restored on every exit path.
- Fixed point: positions 16.8, speeds 8.8. 32-bit score uses ADD/ADC.
- Procedures take stack parameters (pushed left to right, `ret n`), save the registers they use with push and pop, and have a short comment above them.
- Level is a 60x12 tile map written as ASCII art and converted at start-up. Enemies, shells and mushrooms share one 12-byte-record entity table. The state machine is a state variable checked with a cmp chain each frame (title, playing, paused, dying, life lost, win sequence, level done, game over, exit).
- Rules implemented: Section 5 and Appendix A of the manual (stomp chain 100/200/400..., shell kick 400, shell kill 500, Super/Small, 2 s invulnerability, coin 100 = life, flag heights 5000/2000/800/400/100, time x 50 bonus, pits, clock).

## Deviations and bonuses
- Original art (not a copy of any franchise): plumber hero, Blobber, Snailer, teal-cap mushroom. Title text is "SUPER PLUMBER ENGINE".
- Blobber (Goomba) turns around at pit edges instead of walking into the pit, so enemies do not drop out of the level. The manual says a Goomba walks off ledges and falls. To get that behaviour set `GOOMBA_EDGE_TURN equ 0` near the top of `mario.asm`. Mushrooms still fall into pits.
- Health: HP is 2 for Super, 1 for Small and 0 while Mario is dying (no hearts shown), then back to 1 after the restart.
- Level note: the three coins under the second brick group are at row 7 so a normal jump reaches them (a full jump only just reaches the top of a row 6 brick).
- Bonus features are listed in the next section.

## Bonus features
1. Walking animation: Mario switches between two walking poses while moving, and has a separate jump pose.
2. Parallax clouds: clouds scroll at half the camera speed.
3. Coin pop effect: a coin rises from a coin block when it is hit.
4. Hurry blink: the clock turns red and blinks when fewer than 100 seconds are left.

## Testing done
Scripted tests on an x86 emulator harness (not real DOSBox): physics, blocks, coins, mushroom, stomp chain, damage, death and restart, pit, clock, shells, flag heights, win bonus, pause, game over, new game, clean exit and vector restore, pit and tall-pipe crossings. **Please also play it in real DOSBox** and fix anything timing-related.

## Source files
`mario.asm` is the whole game in one file and `build.bat` builds it. `mario_commented.asm` is the same program with a full comment block on every procedure (name, purpose, inputs, outputs, registers changed). Both give the identical MARIO.COM.

## Known limitations
No sound. Timing was verified on the emulator only.
