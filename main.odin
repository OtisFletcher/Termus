package main

import "core:fmt"
import "core:os"
import "core:sys/linux"
import "core:strings"
import psx "core:sys/posix"
import "core:terminal/ansi"

args := os.args
load_file :: os.read_entire_file_from_path

print :: fmt.print
println :: fmt.println
printf :: fmt.printf
printfln :: fmt.printfln

on_first_frame: bool = true

ctx :: struct {
    filepath: string,
    file_buf: [dynamic]strings.Builder,
    cur_frame: strings.Builder,
    winw: u16,
    winh: u16,
    coloff: u16,
    rowoff: u16,
    cx: u16,
    cy: u16,
    frame_is_old: bool
}

editor_ctx: ctx

orig_termios: psx.termios

// NOTE: when the user edits the file it will be edited in the file_buf and then the update_frame will be called
// NOTE: if the cx and cy are incremented or decremented when on any edge of the screen the corrosponding operation will be
// applyed to editor_ctx.rowff or editor_ctx.coloff

main :: proc() {
    init_ctx()
    enable_raw_mode()
    defer println("goodbyte user (:")
    defer disable_raw_mode()
    defer clear_reset_cursor()
    update_frame()
    editor_ctx.frame_is_old = false
    reset_cursor()
    for {
        update_frame()
        exit := user_input()
        if exit do break
    }
}

clear_reset_cursor :: proc() {print("\e[2J\e[H")}
clear_screen :: proc() {print("\e[2J")}
reset_cursor :: proc() {print("\e[H")}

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

error :: enum {
    READ_ERR,
    TOO_FEW_ARGS,
}

user_input :: proc() -> (exit: bool) {
    b: [1]byte
    btyes_read, _ := os.read(os.stdin, b[:])
    pressed := b[0]
    switch pressed {
    case ctrl_key('q'):
        return true
    case ctrl_key('w'):
        if editor_ctx.cy > 0 { editor_ctx.cy -= 1; print("\e[1A") }
    case ctrl_key('s'):
        if editor_ctx.cy < editor_ctx.winh {editor_ctx.cy += 1; print("\e[1B")}
    case ctrl_key('a'):
        if editor_ctx.cx > 0 { editor_ctx.cx -= 1; print("\e[1D"); }
    case ctrl_key('d'):
        if editor_ctx.cx < editor_ctx.winw { editor_ctx.cx += 1; print("\e[1C") }
    }
    return false
}

usage :: proc(err: error, should_exit: bool) {
    printfln("[Error]: %v", err)
    printfln("Usage: %s <filename|src>", args[0])
    if should_exit do os.exit(1)
}

update_frame :: proc() {
    if editor_ctx.frame_is_old {
        clear_screen()
        print(make_cur_frame())
        editor_ctx.frame_is_old = false
    }
}

make_cur_frame :: proc() -> (cur_frame_str: string){
    strings.builder_reset(&editor_ctx.cur_frame)
    for i in 0..<editor_ctx.rowoff {
        strings.write_string(&editor_ctx.cur_frame, string(editor_ctx.file_buf[i].buf[:min(int(editor_ctx.coloff), int(len(editor_ctx.file_buf[i].buf)))]))
        strings.write_byte(&editor_ctx.cur_frame, '\r')
    }
    return strings.to_string(editor_ctx.cur_frame)
}

init_ctx_buf :: proc() -> os.Error {
    file_buf, err := load_file(editor_ctx.filepath, context.allocator)
    file_str := cast(string)file_buf
    file_lines, _ := strings.split_lines_after(file_str)
    for line in file_lines {
        sb, _ := strings.builder_make()
        strings.write_string(&sb, line)
        append(&editor_ctx.file_buf, sb)
    }
    return err
}

init_ctx :: proc() {
    if len(args) < 2 do usage(.TOO_FEW_ARGS, should_exit = true)
    editor_ctx.filepath = args[1] == "src" ? #file : args[1]
    win: [4]u16
    winsize_ok := linux.ioctl(linux.Fd(os.fd(os.stdout)), 0x5413, uintptr(&win))
    editor_ctx.winw = win[1]
    editor_ctx.winh = win[0]
    editor_ctx.winh -= 1
    editor_ctx.rowoff = editor_ctx.winh
    editor_ctx.coloff = editor_ctx.winw
    editor_ctx.cx = 0
    editor_ctx.cy = 0
    editor_ctx.frame_is_old = true
    ctx_buf_err := init_ctx_buf()
    if ctx_buf_err != nil do fmt.panicf("Failed To Load File: %v", ctx_buf_err)
}
