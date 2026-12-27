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

disable_raw_mode :: proc() {
    psx.tcsetattr(psx.STDIN_FILENO, .TCSAFLUSH, &orig_termios)
}

enable_raw_mode :: proc() {
    psx.tcgetattr(psx.STDIN_FILENO, &orig_termios)
    raw: psx.termios = orig_termios
    raw.c_lflag -= {.ECHO, .ICANON, .ISIG}
    res := psx.tcsetattr(psx.STDIN_FILENO, .TCSAFLUSH, &raw) 
    if res != .OK do panic("Failed To Set Raw Mode Attributes!")
}

main :: proc() {
    enable_raw_mode()
    defer disable_raw_mode()
    b: [1]u8
    for  {
        n, _ := os.read(os.stdin, b[:])
        if n != 1 || b[0] == 'q' do break
        if bool(libc.iscntrl(i32(b[0]))) {
            printf("%d\n", b[0]) 
        } else {
            printf("%d ('%c')\n", b[0], b[0])
        }
    }
}
