"""Receive Windows IME preedit separately from committed Unicode text."""
import ctypes
import sys

_user32=ctypes.WinDLL('user32') if sys.platform=='win32' else None

def movement_state(get_state=None):
    """Return physical WASD state, independent of the active Windows IME/layout."""
    if _user32 is None and get_state is None:return 0,0
    state=get_state or _user32.GetAsyncKeyState
    down=lambda code:bool(state(code)&0x8000)
    return int(down(0x44))-int(down(0x41)),int(down(0x57))-int(down(0x53))

def install(window):
    if sys.platform!='win32':return
    imm=ctypes.WinDLL('imm32')
    imm.ImmGetContext.argtypes=[ctypes.c_void_p];imm.ImmGetContext.restype=ctypes.c_void_p
    imm.ImmReleaseContext.argtypes=[ctypes.c_void_p,ctypes.c_void_p]
    imm.ImmGetCompositionStringW.argtypes=[ctypes.c_void_p,ctypes.c_uint,ctypes.c_void_p,ctypes.c_uint]
    imm.ImmGetCompositionStringW.restype=ctypes.c_long
    def handler(hwnd):
        def receive(msg,wparam,lparam):
            active=(window.state=='ranking' and window.admin_state=='edit') or (window.state=='result' and not window.saved and window.input_stage=='name')
            if not active:return None
            if msg==0x10E:
                window.set_preedit('');return 0
            if msg==0x10D:return 0
            context=imm.ImmGetContext(hwnd)
            if not context:return None
            def read(flag):
                length=imm.ImmGetCompositionStringW(context,flag,None,0)
                if length<=0:return ''
                data=ctypes.create_string_buffer(length)
                imm.ImmGetCompositionStringW(context,flag,data,length)
                return data.raw.decode('utf-16-le')
            try:
                if lparam&0x800:
                    window.set_preedit('');window.on_text(read(0x800))
                if lparam&8:window.set_preedit(read(8))
            finally:imm.ImmReleaseContext(hwnd,context)
            # Suppress DefWindowProc's duplicate WM_IME_CHAR/WM_CHAR emission.
            return 0
        return receive
    for mapping,hwnd in ((window._event_handlers,window._hwnd),(window._view_event_handlers,window._view_hwnd)):
        callback=handler(hwnd)
        for message in (0x10D,0x10E,0x10F):mapping[message]=callback
