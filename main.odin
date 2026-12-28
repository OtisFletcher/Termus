package main

import "core:fmt"
import "core:os"
import psx "core:sys/posix"
import "core:c/libc"
import "core:sys/unix"
import "core:terminal/ansi"

print :: fmt.print
printf :: fmt.printf
printfln :: fmt.printfln
println :: fmt.println
orig_termios: psx.termios

ctx :: struct {
    filename: string,
    file_buf: []byte,
    viewport: [][]byte,
    winw: int,
    winh: int,
    cx: int,
    cy: int,
    frame_is_old: bool
}

disable_raw_mode :: proc() {
    psx.tcsetattr(psx.STDIN_FILENO, .TCSAFLUSH, &orig_termios)
}

enable_raw_mode :: proc() {
    psx.tcgetattr(psx.STDIN_FILENO, &orig_termios)
    raw: psx.termios = orig_termios
    raw.c_iflag -= {.BRKINT, .ICRNL, .INPCK, .ISTRIP, .IXON}
    raw.c_oflag -= {.OPOST}
    raw.c_lflag -= {.ECHO, .ICANON, .IEXTEN, .ISIG}
    raw.c_cc[.VMIN] = 0
    raw.c_cc[.VTIME] = 1
    res := psx.tcsetattr(psx.STDIN_FILENO, .TCSAFLUSH, &raw) 
    if res != .OK do panic("Failed To Set Raw Mode Attributes!")
}

ctrl_key :: proc(k: u8) -> u8 {
    return k & 0x1f    
}

file_buf_to_viewport :: proc(file_buf: []byte) -> (ok: bool) {
    unreachable()
}

read_input :: proc() -> bool {
    b: [1]byte
    // read error unused because if err != nil is not working for some reason (prolly me)
    btyes_read, _ := os.read(os.stdin, b[:])
    pressed := b[0]
    // temporarily partial
    switch pressed {
        case ctrl_key('q'):
        return true
    }
    return false
}

main :: proc() {
    enable_raw_mode()
    defer disable_raw_mode()
    for {
        exit := read_input()
        if exit do break
    }
}
