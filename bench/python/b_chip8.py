# The machine of demo/raylib/chip8.neu, as b_chip8.ex.
import os

from common import now, report

FIRST, FONT, WIDE, HIGH = 0x200, 0x50, 64, 32
DIGITS = bytes.fromhex(
    "F0909090F02060202070F010F080F0F010F010F09090F01010F080F010F0F080F090F0"
    "F010204040F090F090F0F090F010F0F090F09090E090E090E0F0808080F0E0909090E0"
    "F080F080F0F080F08080")


class Machine:
    def __init__(self, program, seed):
        self.memory = [0] * 4096
        self.memory[FONT:FONT + 80] = DIGITS
        self.memory[FIRST:FIRST + len(program)] = program
        self.picture = [0] * (WIDE * HIGH)
        self.v = [0] * 16
        self.keys = [0] * 16
        self.stack = []
        self.pc = FIRST
        self.i = self.delay = self.sound = 0
        self.waiting = None
        self.chance = seed

    def draw(self, left, top, rows):
        left &= WIDE - 1
        top &= HIGH - 1
        picture = self.picture
        hit = 0
        for row in range(rows):
            if top + row >= HIGH:
                break
            bits = self.memory[(self.i + row) & 4095]
            at = (top + row) * WIDE + left
            for column in range(left, left + 8):
                if column >= WIDE or bits == 0:
                    break
                if bits >= 128:
                    bits -= 128
                    if picture[at]:
                        picture[at] = 0
                        hit = 1
                    else:
                        picture[at] = 1
                bits += bits
                at += 1
        self.v[15] = hit

    def calculate(self, what, x, y):
        v = self.v
        a, b = v[x], v[y]
        flag = -1
        if what == 0:
            a = b
        elif what == 1:
            a |= b
        elif what == 2:
            a &= b
        elif what == 3:
            a ^= b
        elif what == 4:
            a += b
            flag = int(a > 255)
        elif what == 5:
            flag = int(a >= b)
            a -= b
        elif what == 7:
            flag = int(b >= a)
            a = b - a
        elif what == 6:
            flag = a & 1
            a >>= 1
        elif what == 14:
            flag = int(a > 127)
            a += a
        else:
            raise ValueError("no such instruction")
        v[x] = a & 255
        if flag >= 0:
            v[15] = flag

    def other(self, what, x):
        v, memory = self.v, self.memory
        if what == 0x07:
            v[x] = self.delay
        elif what == 0x0A:
            if self.waiting is not None and not self.keys[self.waiting]:
                v[x] = self.waiting
                self.waiting = None
            else:
                if self.waiting is None and 1 in self.keys:
                    self.waiting = self.keys.index(1)
                self.pc -= 2
        elif what == 0x15:
            self.delay = v[x]
        elif what == 0x18:
            self.sound = v[x]
        elif what == 0x1E:
            self.i = (self.i + v[x]) & 0xFFFF
        elif what == 0x29:
            self.i = FONT + 5 * (v[x] & 15)
        elif what == 0x33:
            memory[self.i & 4095] = v[x] // 100
            memory[(self.i + 1) & 4095] = v[x] // 10 % 10
            memory[(self.i + 2) & 4095] = v[x] % 10
        elif what == 0x55:
            for k in range(x + 1):
                memory[(self.i + k) & 4095] = v[k]
        elif what == 0x65:
            for k in range(x + 1):
                v[k] = memory[(self.i + k) & 4095]
        else:
            raise ValueError("no such instruction")

    def step(self):
        v = self.v
        high, low = self.memory[self.pc], self.memory[self.pc + 1]
        x, y = high & 15, low >> 4
        address = x * 256 + low
        self.pc += 2
        kind = high >> 4
        if kind == 0:
            if address == 0x0E0:
                self.picture = [0] * (WIDE * HIGH)
            elif address == 0x0EE:
                self.pc = self.stack.pop()
            else:
                raise ValueError("no such instruction")
        elif kind == 1:
            self.pc = address
        elif kind == 2:
            self.stack.append(self.pc)
            self.pc = address
        elif kind == 3:
            if v[x] == low:
                self.pc += 2
        elif kind == 4:
            if v[x] != low:
                self.pc += 2
        elif kind == 5:
            if v[x] == v[y]:
                self.pc += 2
        elif kind == 6:
            v[x] = low
        elif kind == 7:
            v[x] = (v[x] + low) & 255
        elif kind == 8:
            self.calculate(low & 15, x, y)
        elif kind == 9:
            if v[x] != v[y]:
                self.pc += 2
        elif kind == 10:
            self.i = address
        elif kind == 11:
            self.pc = address + v[x]
        elif kind == 12:
            self.chance = (self.chance * 75 + 74) % 65537
            v[x] = self.chance & 255 & low
        elif kind == 13:
            self.draw(v[x], v[y], low & 15)
        elif kind == 14:
            if self.keys[v[x] & 15] == (low == 0x9E):
                self.pc += 2
        else:
            self.other(low, x)

    def tick(self):
        if self.delay:
            self.delay -= 1
        if self.sound:
            self.sound -= 1


if __name__ == "__main__":
    TICKS, STEPS = 120000, 50
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "..", "chip8_bricks.txt")) as f:
        program = bytes.fromhex(f.read())

    t0 = now()
    total = 0
    machine = Machine(program, 1)
    for i in range(TICKS):
        machine.tick()
        for k in range(STEPS):
            machine.step()
        total = (total * 31 + machine.pc + machine.v[3] + machine.v[8]) % 1000003
    report("chip8", TICKS * STEPS, now() - t0, float(total))
