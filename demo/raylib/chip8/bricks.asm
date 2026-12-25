; Bricks: a game for the CHIP-8. Q and E move the bat (the keys 4 and 6 of a CHIP-8).
; Until you press one, the bat plays by itself.

ball_x = V3
ball_y = V4
move_x = V5             ; 1 or 255, which is as good as -1
move_y = V6
bat = V7                ; its left end, always even
score = V8
lives = V9
playing = VA            ; 1: by itself, 0: you, 2: you have just begun
bricks = VB             ; how many are left
aim = VC                ; which part of the bat it will use, when it plays by itself
bat_y = VE

    LD playing, 1
begin:
    CLS
    LD score, 0
    LD lives, 3
    LD bat, 28
    LD bat_y, 30
    LD aim, 3
    LD I, plank
    DRW bat, bat_y, 1
    CALL show_score
    CALL show_lives
    CALL build_wall
    CALL new_ball

frame:
    LD V0, DT           ; 30 steps a second
    SE V0, 0
    JP frame
    LD V0, 2
    LD DT, V0
    CALL move_bat
    SNE playing, 2
    JP you_begin

    LD I, dot           ; the ball goes away, and comes back one step further
    DRW ball_x, ball_y, 1
    SNE ball_x, 0
    LD move_x, 1
    SNE ball_x, 63
    LD move_x, 255
    SNE ball_y, 6
    LD move_y, 1
    ADD ball_x, move_x
    ADD ball_y, move_y
    SNE ball_y, 31
    JP lost
    DRW ball_x, ball_y, 1
    SNE VF, 1
    CALL hit
    SE bricks, 0
    JP frame
    LD I, dot           ; the wall is gone: here is another
    DRW ball_x, ball_y, 1
    CALL build_wall
    CALL new_ball
    JP frame

you_begin:
    LD playing, 0
    JP begin

lost:
    LD V0, 15
    LD ST, V0
    CALL show_lives     ; drawing it again takes it away
    ADD lives, 255
    CALL show_lives
    SNE lives, 0
    JP over
    CALL new_ball
    JP frame
over:
    LD V0, 150
    LD DT, V0
wait_over:
    LD V0, DT
    SE V0, 0
    JP wait_over
    LD playing, 1
    JP begin

; the ball touched something
hit:
    LD V0, 28
    LD V1, ball_y
    SUB V1, V0
    SE VF, 0            ; is it as low as the bat?
    JP hit_bat
    LD V1, 8            ; or else a brick: in which row?
hit_row:
    LD V2, ball_y
    SUB V2, V1
    LD V0, 254
    AND V2, V0
    SNE V2, 0
    JP hit_brick
    ADD V1, 3
    JP hit_row
hit_brick:
    LD I, dot
    DRW ball_x, ball_y, 1
    LD V0, 56
    AND V0, ball_x
    LD I, brick
    DRW V0, V1, 2
    LD I, dot
    DRW ball_x, ball_y, 1
    LD V0, 0
    SUB V0, move_y
    LD move_y, V0
    CALL show_score
    ADD score, 1
    CALL show_score
    ADD bricks, 255
    LD V0, 3
    LD ST, V0
    RET
hit_bat:
    LD move_y, 255
    LD V1, ball_x
    SUB V1, bat         ; 0 to 7, from left to right
    LD V0, 3
    SUBN V0, V1
    SNE VF, 0
    LD move_x, 255      ; the left end sends it left
    LD V0, 5
    SUBN V0, V1
    SE VF, 0
    LD move_x, 1        ; and the right end right
    RND aim, 3
    ADD aim, 1
    LD V0, 2
    LD ST, V0
    RET

move_bat:
    LD V0, 4
    SKNP V0
    JP press_left
    LD V0, 6
    SKNP V0
    JP press_right
    SE playing, 1
    RET
    LD V0, ball_x       ; by itself: where should the bat be?
    SUB V0, aim
    SNE VF, 0
    LD V0, 0
    LD V1, 62
    AND V0, V1
    SNE V0, bat
    RET
    SUB V0, bat
    SE VF, 0
    JP right
left:
    SNE bat, 0
    RET
    LD I, plank
    DRW bat, bat_y, 1
    ADD bat, 254
    DRW bat, bat_y, 1
    RET
right:
    SNE bat, 56
    RET
    LD I, plank
    DRW bat, bat_y, 1
    ADD bat, 2
    DRW bat, bat_y, 1
    RET
press_left:
    SNE playing, 1
    JP take_over
    JP left
press_right:
    SNE playing, 1
    JP take_over
    JP right
take_over:
    LD playing, 2
    RET

new_ball:
    RND ball_x, 31
    ADD ball_x, 16
    LD ball_y, 21
    LD move_y, 255
    LD move_x, 1
    LD V0, 40           ; a moment to get ready
    LD DT, V0
    RND V0, 1
    SE V0, 0
    LD move_x, 255
    LD I, dot
    DRW ball_x, ball_y, 1
    RET

build_wall:
    LD bricks, 32
    LD I, brick
    LD V1, 8
wall_row:
    LD V0, 0
wall_brick:
    DRW V0, V1, 2
    ADD V0, 8
    SE V0, 64
    JP wall_brick
    ADD V1, 3
    SE V1, 20
    JP wall_row
    RET

show_score:
    LD I, digits
    LD B, score
    LD V2, [I]
    LD VD, 0
    LD F, V0
    LD V0, 0
    DRW V0, VD, 5
    LD F, V1
    LD V0, 5
    DRW V0, VD, 5
    LD F, V2
    LD V0, 10
    DRW V0, VD, 5
    RET

show_lives:
    LD F, lives
    LD V0, 59
    LD VD, 0
    DRW V0, VD, 5
    RET

dot:
    DB %10000000
plank:
    DB %11111111
brick:
    DB %11111110, %11111110
digits:
    DB 0, 0, 0
