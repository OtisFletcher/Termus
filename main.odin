package main

import "core:fmt"
import "core:os"
import "core:strings"
import psx "core:sys/posix"
import "core:terminal/ansi"

args := os.args
load_file :: os.read_entire_file_from_path

print :: fmt.print
printf :: fmt.printf
printfln :: fmt.printfln
println :: fmt.println

ctx :: struct {
    filepath: string,
    file_buf: []byte,
    viewport: []string,
    winw: int,
    winh: int,
    cx: int,
    cy: int,
    frame_is_old: bool
}

editor_ctx: ctx

orig_termios: psx.termios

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

init_ctx :: proc() {
    load_file_err: os.Error
    editor_ctx.filepath = len(args) > 1 ? args[1] : #file
    editor_ctx.file_buf, load_file_err = load_file(editor_ctx.filepath, context.allocator)
    editor_ctx.viewport = strings.split_lines_after(cast(string)editor_ctx.file_buf)
    if load_file_err != nil do fmt.panicf("Failed To Load File: %v", load_file_err)
}

main :: proc() {
    init_ctx()
    for visible_row in editor_ctx.viewport[len(editor_ctx.viewport) - 10:][:] { // substitute for winh
        println(visible_row[:min(len(visible_row), 5)]) // substitute for winw
    }
/*
    enable_raw_mode()
    defer disable_raw_mode()
    for {
        exit := read_input()
        if exit do break
    }
*/
}
