
from pathlib import Path
import math

ROOT = Path(__file__).resolve().parents[1]

# Thu muc chua RTL VHDL
OUT = ROOT / "rtl_vhdl"
OUT.mkdir(exist_ok=True)

# Tao Sigmoid LUT
lut = []

for i in range(256):
    z = (i - 128) / 16
    p = 1 / (1 + math.exp(-z))
    lut.append(round(p * 255))

# Tao cac phan tu ROM
entries = ",\n".join(
    f"        {i} => to_unsigned({v}, 8)"
    for i, v in enumerate(lut)
)

# Tao ma nguon VHDL
code = f"""library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity sigmoid_lut is
    port (
        addr : in  unsigned(7 downto 0);
        data : out unsigned(7 downto 0)
    );
end entity sigmoid_lut;

architecture RTL of sigmoid_lut is

    type rom_t is array (0 to 255)
        of unsigned(7 downto 0);

    constant ROM : rom_t := (
{entries}
    );

begin

    data <= ROM(to_integer(addr));

end architecture RTL;
"""

path = OUT / "sigmoid_lut.vhd"
path.write_text(code, encoding="utf-8")

print("VHDL Sigmoid LUT exported:", path)
print("Number of entries:", len(lut))
print("LUT[0]   =", lut[0])
print("LUT[66]  =", lut[66])
print("LUT[128] =", lut[128])
print("LUT[255] =", lut[255])
