#!/usr/bin/env python3
"""Mends a fault of Godot 4.3's DirectX 12 driver in the exported Windows game. Run after every export:

    python3 tools/patch_windows.py build/windows/AntGames.exe

Before each draw the driver copies one stride per vertex buffer from the pipeline in use
(RenderingDeviceDriverD3D12::_bind_vertex_buffers). If the right pipeline could not be made, the one
before it is still in use and may have fewer; the engine then stops the whole game with an illegal
instruction (0xc000001d). That is how version 11 closed on the owner's laptop. Patched, only that
draw is left out. The vertex buffers stay noted, so the next good draw is right again.
"""
import sys

# The code that prepares the fatal message, up to the address it loads, in draw and in draw indexed:
# mov r9d,8 / lea rax,[...] / and r9d,15 / mov dword [rsp+40h],1 / mov r8d,0ADh (line in local_vector.h).
HEAD = bytes.fromhex("41b908000000")
TAIL = bytes.fromhex("4183e10fc74424400100000041b8ad000000")
CALLS = {  # start of the function -> its way out
	"draw": (bytes.fromhex("415455575653 4883ec50"), bytes.fromhex("4883c450 5b5e5f5d415c c3")),
	"draw indexed": (bytes.fromhex("41554154555756534883ec58"), bytes.fromhex("4883c458 5b5e5f5d415c415d c3")),
}
RESET = bytes.fromhex("c783e000000000000000")   # mov dword [rbx+0E0h],0: this driver's own state


def main(path):
	with open(path, "rb") as file:
		data = bytearray(file.read())
	done = 0
	at = data.find(TAIL)
	while at >= 0:
		fatal = at - 7                              # the lea; every way into the message goes through it
		if data[fatal - 6:fatal] == HEAD and RESET in data[fatal:fatal + 160]:
			for name, (start, out) in CALLS.items():
				if data.rfind(start, fatal - 400, fatal) >= 0:
					data[fatal:fatal + len(out)] = out
					print("%s: mended at %#x" % (name, fatal))
					done += 1
					break
		at = data.find(TAIL, at + 1)
	if done != 2:
		sys.exit("patch_windows.py: expected 2 places, found %d. Nothing written. Another Godot version, or patched already?" % done)
	with open(path, "wb") as file:
		file.write(data)


main(sys.argv[1])
