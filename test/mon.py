#!/usr/bin/env python3
"""Types keys into the emulator started by run-qemu.sh and takes screenshots.

  python3 test/mon.py line:"tc-uefi-install" wait:5 line:sda wait:10 shot:step1.png

Steps, carried out in the order given:
  line:TEXT    type TEXT and press Enter (US keyboard layout)
  type:TEXT    type TEXT without Enter
  key:NAME     press one key by its QEMU name: ret, esc, up, down, left,
               right, tab, meta_l (Windows key), ctrl-c, ...
  wait:N       wait N seconds
  shot:FILE    save the screen as a PNG file
  rclick       click the right mouse button where the pointer is
  quit         end the emulator at once, without shutting the system down

The control socket is test/work/monitor; set WORK if run-qemu.sh used another
folder. Only Python's own modules are used.
"""
import os
import socket
import struct
import sys
import time
import zlib

WORK = os.environ.get('WORK') or os.path.join(os.path.dirname(os.path.abspath(__file__)), 'work')
SOCK = os.path.join(WORK, 'monitor')

KEYS = {' ': 'spc', '\n': 'ret', '-': 'minus', '=': 'equal', '.': 'dot', ',': 'comma',
        '/': 'slash', ';': 'semicolon', "'": 'apostrophe', '\\': 'backslash',
        '[': 'bracket_left', ']': 'bracket_right', '`': 'grave_accent', '\t': 'tab'}
SHIFT = {'_': 'minus', '+': 'equal', ':': 'semicolon', '"': 'apostrophe', '|': 'backslash',
         '?': 'slash', '<': 'comma', '>': 'dot', '~': 'grave_accent', '!': '1', '@': '2',
         '#': '3', '$': '4', '%': '5', '^': '6', '&': '7', '*': '8', '(': '9', ')': '0',
         '{': 'bracket_left', '}': 'bracket_right'}


def talk(sock, line, pause=0.15):
    sock.sendall((line + '\n').encode())
    time.sleep(pause)
    try:
        return sock.recv(65536).decode(errors='replace')
    except socket.timeout:
        return ''


def key_name(char):
    if char in KEYS:
        return KEYS[char]
    if char in SHIFT:
        return 'shift-' + SHIFT[char]
    if char.isupper():
        return 'shift-' + char.lower()
    return char


def type_text(sock, text):
    for char in text:
        talk(sock, 'sendkey ' + key_name(char), 0.12)


def save_png(ppm, out):
    """Converts the emulator's screen dump (binary PPM) to PNG."""
    data = open(ppm, 'rb').read()
    parts = data.split(b'\n', 3)
    width, height = map(int, parts[1].split())
    pixels = parts[3]
    raw = b''.join(b'\0' + pixels[y * width * 3:(y + 1) * width * 3] for y in range(height))

    def chunk(kind, body):
        return (struct.pack('>I', len(body)) + kind + body
                + struct.pack('>I', zlib.crc32(kind + body) & 0xffffffff))

    with open(out, 'wb') as png:
        png.write(b'\x89PNG\r\n\x1a\n'
                  + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 2, 0, 0, 0))
                  + chunk(b'IDAT', zlib.compress(raw, 6)) + chunk(b'IEND', b''))
    print('screenshot %s, %dx%d' % (out, width, height))


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    if not os.path.exists(SOCK):
        print('No emulator is running: %s does not exist.' % SOCK)
        return 1
    sock = socket.socket(socket.AF_UNIX)
    sock.connect(SOCK)
    sock.settimeout(0.5)
    try:
        sock.recv(65536)
    except socket.timeout:
        pass
    for step in sys.argv[1:]:
        kind, _, value = step.partition(':')
        if kind == 'line':
            type_text(sock, value)
            talk(sock, 'sendkey ret')
        elif kind == 'type':
            type_text(sock, value)
        elif kind == 'key':
            talk(sock, 'sendkey ' + value)
        elif kind == 'wait':
            time.sleep(float(value))
        elif kind == 'shot':
            ppm = os.path.join(WORK, 'screen.ppm')
            if os.path.exists(ppm):
                os.remove(ppm)
            talk(sock, 'screendump ' + ppm, 0.5)
            for _ in range(40):
                if os.path.exists(ppm) and os.path.getsize(ppm) > 100:
                    break
                time.sleep(0.25)
            time.sleep(0.5)
            save_png(ppm, value)
            os.remove(ppm)
        elif kind == 'rclick':
            # In the emulator's control language 2 is the right button.
            talk(sock, 'mouse_button 2', 1.0)
            talk(sock, 'mouse_button 0')
        elif kind == 'quit':
            talk(sock, 'quit')
        else:
            print('Unknown step: %s' % step)
            return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
