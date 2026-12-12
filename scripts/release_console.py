"""Read the final release decision from the operator's console only."""
import os
import sys


def read_confirmation(prompt):
    if not sys.stdout.isatty():
        raise ValueError('发布摘要须在交互式终端显示，请在本机终端或双击 release.bat 操作。')
    sys.stdout.flush()
    if os.name == 'nt':
        return _read_windows_line(prompt)

    if not sys.stdin.isatty():
        raise ValueError('需要交互式终端手动确认发布，禁止通过管道确认。')
    import termios
    termios.tcflush(sys.stdin, termios.TCIFLUSH)
    return input(prompt)


def _read_windows_line(prompt):
    import ctypes
    from ctypes import wintypes
    import msvcrt

    api = ctypes.WinDLL('kernel32', use_last_error=True)

    def checked(ok):
        if not ok:
            raise ctypes.WinError(ctypes.get_last_error())

    # A fresh handle bypasses inherited stdin, redirected pipes and buffered text.
    # FlushConsoleInputBuffer needs GENERIC_WRITE in addition to GENERIC_READ.
    fd = os.open('CONIN$', os.O_RDWR | os.O_BINARY)
    try:
        handle = wintypes.HANDLE(msvcrt.get_osfhandle(fd))
        previous = wintypes.DWORD()
        checked(api.GetConsoleMode(handle, ctypes.byref(previous)))
        # Restore normal Ctrl+C, line editing and echo even after native tools ran.
        line_mode = previous.value | 0x0001 | 0x0002 | 0x0004
        checked(api.SetConsoleMode(handle, line_mode))
        try:
            # Discard type-ahead BEFORE displaying the prompt, never after it.
            checked(api.FlushConsoleInputBuffer(handle))
            print(prompt, end='', flush=True)
            buffer = ctypes.create_unicode_buffer(256)
            count = wintypes.DWORD()
            checked(api.ReadConsoleW(handle, buffer, len(buffer), ctypes.byref(count), None))
            line = buffer[:count.value]
            if not line.endswith(('\r', '\n')):
                raise ValueError('确认输入被中断或过长，发布已停止。')
            return line.rstrip('\r\n')
        finally:
            checked(api.SetConsoleMode(handle, previous))
    finally:
        os.close(fd)
