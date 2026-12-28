"""Hyprland's two sockets, for tests of programs that talk to it."""
import json, re, socket, threading
from pathlib import Path


class FakeHyprland:
    """Listens in `folder`, which has to be $XDG_RUNTIME_DIR/hypr/<signature>."""

    def __init__(self, folder):
        folder = Path(folder)
        folder.mkdir(parents=True)
        self.data = {"monitors": [], "workspaces": [], "clients": []}
        self.requests, self.listeners, self.pid = [], [], 0
        self.silent = False  # takes requests, but does not answer
        self.lock = threading.Lock()
        self.ends, self.kept = [], []
        for name, serve in ((".socket.sock", self._answer), (".socket2.sock", self._listen)):
            s = socket.socket(socket.AF_UNIX)
            s.bind(str(folder / name))
            s.listen(16)
            self.ends.append(s)
            threading.Thread(target=self._accept, args=(s, serve), daemon=True).start()

    def set(self, monitors, workspaces, clients):
        with self.lock:
            self.data = {"monitors": monitors, "workspaces": workspaces, "clients": clients}

    def send(self, *lines):
        for c in list(self.listeners):
            c.sendall("".join(line + "\n" for line in lines).encode("utf-8", "surrogateescape"))

    def close_events(self):
        for c in self.listeners:
            c.close()
        self.listeners = []

    def close(self):
        self.close_events()
        for s in self.ends:
            s.shutdown(socket.SHUT_RDWR)  # or the thread in accept() keeps it open
            s.close()
        self.ends = []

    def _accept(self, s, serve):
        while True:
            try:
                c, _ = s.accept()
            except OSError:
                return
            serve(c)

    def _listen(self, c):
        self.listeners.append(c)

    def _layers(self):
        # Sway does not say which layer window is where. The name holds the number of the output,
        # and the test names the monitors in the order of the outputs. The newest window counts.
        out, monitors = {}, self.data["monitors"]
        for i, m in enumerate(monitors):
            names = [{"namespace": f"rice-bar-{i}-{n}", "pid": self.pid} for n in range(200)]
            out[m["name"]] = {"levels": {"0": [], "2": names}}
        return out

    def _answer(self, c):
        if self.silent:
            self.kept.append(c)
            return
        with c:
            command = c.recv(4096).decode()
            with self.lock:
                self.requests.append(command)
                name = re.sub("^j/", "", command)
                if command == "j/layers":
                    text = json.dumps(self._layers())
                elif command.startswith("j/") and name in self.data:
                    text = json.dumps(self.data[name], ensure_ascii=False)
                else:
                    text = "ok"
            c.sendall(text.encode("utf-8", "surrogateescape"))  # "\udcff" is the broken byte ff
