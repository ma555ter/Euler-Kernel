import io
import tempfile
from unittest.mock import patch
from euler_kernel.cli import main as cli_main

def main():
    with tempfile.NamedTemporaryFile(delete=True) as dump:
        k_horizon = 62
        k_level2 = 62 + 125 * 14

        commands = "\n".join([
            f"PUT {k_horizon} 0xDEADBEEFCAFEBABE",
            f"PUT {k_level2} 0x1122334455667788",
            f"TRACE {k_level2}",
            "GET 999999",
            "STATS",
            f"SAVE {dump.name}",
            f"LOAD {dump.name}",
            f"GET {k_level2}",
            "EXIT",
        ]) + "\n"

        out_buf = io.StringIO()
        with patch("sys.stdin", io.StringIO(commands)), patch("sys.stdout", out_buf):
            cli_main(["--standalone", "--clusters", "50"])

        output = out_buf.getvalue()
        print(output)
        assert "Klein(2,2,2) idx= 62 [HORIZON e7]" in output
        assert "BOUNCE_COLLISION" in output
        assert "PAYLOAD: 1234605616436508552 (0x1122334455667788)" in output
        print("CLI TRAJECTORY VISUALIZER VERIFIED!")

if __name__ == "__main__":
    main()
