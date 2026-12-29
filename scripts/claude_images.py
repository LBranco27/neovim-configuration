#!/usr/bin/python3 -I
"""Runs claude in a pty that identifies as kitty, so it draws image thumbnails inside Neovim."""

import os
import pty
import re
import select
import signal
import sys
import termios
import tty

TERMINAL_NAME = re.compile(rb"\x1bP>\|libvterm\([\d.]+\)")
KITTY_NAME = b"\x1bP>|kitty(0.51.1)"
# Neovim's terminal garbles the "repeat last character" sequence Claude sends to kitty.
REPEAT = re.compile(rb"([\x20-\x7e]|[\xc2-\xf4][\x80-\xbf]+)\x1b\[(\d*)b")
UNFINISHED_SEQUENCE = re.compile(rb"\x1b(\[\d*)?\Z")
LONGEST_CHARACTER = 4


class RepeatExpander:
    """Replaces repeat sequences with the characters they stand for, across read boundaries."""

    def __init__(self):
        self._held = b""
        self._shown = b""

    def feed(self, chunk: bytes) -> bytes:
        data = self._held + chunk
        unfinished = UNFINISHED_SEQUENCE.search(data)
        end = unfinished.start() if unfinished else len(data)
        data, self._held = data[:end], data[end:]
        expanded = REPEAT.sub(lambda m: m[1] * (int(m[2] or 1) + 1), self._shown + data)
        expanded = expanded[len(self._shown) :]
        self._shown = (self._shown + expanded)[-LONGEST_CHARACTER:]
        return expanded


def _relay(claude: int):
    repeats = RepeatExpander()
    typed = b""
    while True:
        ready, writable, _ = select.select([0, claude], [claude] if typed else [], [])
        if writable:
            typed = typed[os.write(claude, typed) :]
        if 0 in ready:
            data = os.read(0, 65536)
            if not data:
                return
            typed += TERMINAL_NAME.sub(KITTY_NAME, data)
        if claude in ready:
            try:
                data = os.read(claude, 65536)
            except OSError:  # claude exited
                return
            sys.stdout.buffer.write(repeats.feed(data))
            sys.stdout.buffer.flush()


def main() -> int:
    size = termios.tcgetwinsize(0)
    pid, claude = pty.fork()
    if pid == 0:
        termios.tcsetwinsize(0, size)
        os.execvp("claude", ["claude", *sys.argv[1:]])

    signal.signal(signal.SIGWINCH, lambda *_: termios.tcsetwinsize(claude, termios.tcgetwinsize(0)))
    tty.setraw(0)
    os.set_blocking(claude, False)
    _relay(claude)
    os.close(claude)
    return os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1])


if __name__ == "__main__":
    sys.exit(main())
