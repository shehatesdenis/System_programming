from collections import deque
import math
from pathlib import Path
import struct
import subprocess
import tempfile
import time
import wave


def make_tone(path, frequency):
    rate = 44100
    count = rate * 120 // 1000
    ramp = rate * 5 // 1000
    samples = bytearray()
    for i in range(count):
        fade = min(1, i / ramp, (count - 1 - i) / ramp)
        value = int(8000 * fade * math.sin(2 * math.pi * frequency * i / rate))
        samples.extend(struct.pack("<h", value))
    with wave.open(str(path), "wb") as audio:
        audio.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        audio.writeframes(samples)


def main():
    events = Path(__file__).resolve().with_name(".beep-events")
    with tempfile.TemporaryDirectory() as folder:
        tones = {b"L": Path(folder) / "440.wav", b"R": Path(folder) / "880.wav"}
        for path in tones.values():
            make_tone(path, int(path.stem))
        try:
            stream = events.open("xb+")
        except FileExistsError:
            raise SystemExit("Audio relay already running or .beep-events left after an abrupt stop.")
        try:
            with stream:
                print("Mac audio ready. Ctrl+C to stop.", flush=True)
                pending = deque()
                player = None
                try:
                    while True:
                        incoming = stream.read()
                        if b"C" in incoming:
                            pending.clear()
                            incoming = incoming.rsplit(b"C", 1)[1]
                            if player is not None and player.poll() is None:
                                player.terminate()
                                player.wait()
                            player = None
                            print("Audio stopped.", flush=True)
                        pending.extend(incoming)
                        if player is not None and player.poll() is not None:
                            if player.returncode:
                                print("Mac audio playback failed.", flush=True)
                            player = None
                        if player is None and pending:
                            event = bytes([pending.popleft()])
                            if event in tones:
                                path = tones[event]
                                player = subprocess.Popen(["/usr/bin/afplay", str(path)])
                                print(f"Playing {path.stem} Hz", flush=True)
                        time.sleep(0.02)
                finally:
                    if player is not None and player.poll() is None:
                        player.terminate()
                        player.wait()
        except KeyboardInterrupt:
            pass
        finally:
            events.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
