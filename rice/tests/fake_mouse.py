"""A virtual mouse for tests on a headless Sway (protocol wlr-virtual-pointer)."""
import socket, struct, time

BUTTON_LEFT = 0x110
WANTED = "zwlr_virtual_pointer_manager_v1"


class FakeMouse:
    def __init__(self, display, width, height):
        """`display` is the path of the Wayland socket, the size is that of all outputs together."""
        self.size = width, height
        self.s = socket.socket(socket.AF_UNIX)
        self.s.settimeout(5)
        self.s.connect(display)
        self._send(1, 1, struct.pack("<I", 2))  # wl_display.get_registry -> 2
        self._send(1, 0, struct.pack("<I", 3))  # wl_display.sync -> 3
        found, data = None, b""
        while found is None:
            data += self.s.recv(65536)
            while len(data) >= 8:
                who, rest = struct.unpack_from("<II", data)
                if len(data) < rest >> 16:
                    break
                body, data = data[8:rest >> 16], data[rest >> 16:]
                if who == 2 and rest & 0xffff == 0:  # wl_registry.global
                    name, length = struct.unpack_from("<II", body)
                    if body[8:8 + length - 1].decode() == WANTED:
                        found = name
                elif who == 3 and found is None:
                    raise RuntimeError("no virtual pointer here")
        text = WANTED.encode() + b"\0"
        self._send(2, 0, struct.pack("<II", found, len(text)) + text.ljust((len(text) + 3) // 4 * 4, b"\0") + struct.pack("<II", 1, 4))
        self._send(4, 0, struct.pack("<II", 0, 5))  # create_virtual_pointer -> 5

    def move(self, x, y):
        self._send(5, 1, struct.pack("<IIIII", self._now(), x, y, *self.size))
        self._send(5, 4)

    def click(self, x, y, button=BUTTON_LEFT):
        self.move(x, y)
        for state in (1, 0):
            time.sleep(0.1)
            self._send(5, 2, struct.pack("<III", self._now(), button, state))
            self._send(5, 4)

    def wheel(self, x, y, notches):
        """Down is positive."""
        self.move(x, y)
        time.sleep(0.1)
        self._send(5, 5, struct.pack("<I", 0))
        self._send(5, 7, struct.pack("<IIii", self._now(), 0, notches * 15 * 256, notches))
        self._send(5, 4)

    def close(self):
        self.s.close()

    def _now(self):
        return int(time.monotonic() * 1000) & 0xffffffff

    def _send(self, who, what, body=b""):
        self.s.sendall(struct.pack("<II", who, (8 + len(body)) << 16 | what) + body)
