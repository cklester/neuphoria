; Tower: a game for the CHIP-8. A slab slides to and fro; press W (the key 5 of a CHIP-8)
; to drop it on the tower. What sticks out breaks off. Each tower is faster than the last.
; Until you press the key, it plays by itself.

slab = V3               ; its left end
width = V4
going = V5              ; 1 or 255, which is as good as -1
height = V6             ; the row of the slab
below = V7              ; the left end of the slab under it
score = V8
pace = V9               ; how long a step takes
playing = VA            ; 1: by itself, 0: you
aim = VB                ; how far beside it drops, when it plays by itself
held = VC               ; the key was down before, so it does not count again

    LD playing, 1
begin:
    LD score, 0
    LD pace, 3
    LD held, 1
    LD width, 16
    LD below, 24
tower:
    CLS
    CALL show_score
    LD height, 30
    LD slab, below      ; the lowest slab lies there already
    CALL draw_slab
next_slab:
    ADD height, 254
    SNE height, 6
    JP finished
    LD slab, 0
    LD going, 1
    RND aim, 1
    CALL draw_slab

frame:
    LD V0, DT
    SE V0, 0
    JP frame
    LD DT, pace
    LD V0, 5
    SKP V0
    JP not_pressed
    SE held, 0
    JP slide
    LD held, 1
    SE playing, 1
    JP drop
    LD playing, 0       ; now it is you
    JP begin
not_pressed:
    LD held, 0
    SE playing, 1
    JP slide
    LD V0, below
    ADD V0, aim
    SNE V0, slab
    JP drop

slide:
    SNE slab, 0
    LD going, 1
    LD V0, slab
    ADD V0, width
    SNE V0, 64
    LD going, 255
    LD I, column
    SNE going, 1
    JP slide_right
    ADD slab, 255       ; to the left: a column more there, and one less at the right
    DRW slab, height, 2
    LD V0, slab
    ADD V0, width
    DRW V0, height, 2
    JP frame
slide_right:
    DRW V0, height, 2
    DRW slab, height, 2
    ADD slab, 1
    JP frame

drop:
    LD V0, 3
    LD ST, V0
    LD V1, slab
    SUB V1, below       ; how much sticks out at the right?
    SNE VF, 0
    JP left_out
    LD V2, V1
    SUB V2, width
    SE VF, 0
    JP missed
    LD V0, below
    ADD V0, width
    CALL break_off
    JP landed
left_out:
    LD V1, below
    SUB V1, slab
    LD V2, V1
    SUB V2, width
    SE VF, 0
    JP missed
    LD V0, slab
    LD slab, below
    CALL break_off
landed:
    LD below, slab
    CALL show_score
    ADD score, 1
    CALL show_score
    JP next_slab

; takes away V1 columns from V0 on
break_off:
    LD I, column
break_column:
    SNE V1, 0
    RET
    DRW V0, height, 2
    ADD V0, 1
    ADD V1, 255
    ADD width, 255
    JP break_column

finished:
    SE pace, 1
    ADD pace, 255
    LD V0, 12
    LD ST, V0
    LD V0, 60
    CALL pause
    JP tower

missed:
    LD V0, 30
    LD ST, V0
    LD V0, 150
    CALL pause
    LD playing, 1
    JP begin

pause:
    LD DT, V0
pausing:
    LD V0, DT
    SE V0, 0
    JP pausing
    RET

draw_slab:
    LD I, column
    LD V0, slab
    LD V1, width
draw_column:
    DRW V0, height, 2
    ADD V0, 1
    ADD V1, 255
    SE V1, 0
    JP draw_column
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

column:
    DB %10000000, %10000000
digits:
    DB 0, 0, 0
