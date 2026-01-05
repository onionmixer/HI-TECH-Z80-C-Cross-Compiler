#!/usr/bin/env python3
"""
Convert Intel HEX file to raw binary ROM image
Usage: hextobin.py input.hex output.bin [base_addr] [size]
"""
import sys
import os

def hex_to_bin(hex_file, bin_file, base_addr=0x4000, size=16384):
    """Convert Intel HEX to raw binary with padding"""
    # Initialize with 0xFF (unprogrammed EPROM)
    data = bytearray([0xFF] * size)

    with open(hex_file, 'r') as f:
        for line in f:
            line = line.strip()
            if not line.startswith(':'):
                continue

            byte_count = int(line[1:3], 16)
            addr = int(line[3:7], 16)
            rec_type = int(line[7:9], 16)

            if rec_type == 0:  # Data record
                offset = addr - base_addr
                for i in range(byte_count):
                    b = int(line[9 + i*2 : 11 + i*2], 16)
                    if 0 <= offset + i < size:
                        data[offset + i] = b
            elif rec_type == 1:  # EOF
                break

    with open(bin_file, 'wb') as f:
        f.write(data)

    return size

def main():
    if len(sys.argv) < 3:
        print(f"Usage: {sys.argv[0]} input.hex output.bin [base_addr] [size]")
        print("  base_addr: Base address in hex (default: 4000)")
        print("  size: ROM size in KB (default: 16)")
        sys.exit(1)

    hex_file = sys.argv[1]
    bin_file = sys.argv[2]

    base_addr = 0x4000
    if len(sys.argv) > 3:
        base_addr = int(sys.argv[3], 16)

    size = 16384  # 16KB
    if len(sys.argv) > 4:
        size = int(sys.argv[4]) * 1024

    if not os.path.exists(hex_file):
        print(f"Error: Input file not found: {hex_file}")
        sys.exit(1)

    written = hex_to_bin(hex_file, bin_file, base_addr, size)
    print(f"Created {written} byte ROM image: {bin_file}")

if __name__ == '__main__':
    main()
