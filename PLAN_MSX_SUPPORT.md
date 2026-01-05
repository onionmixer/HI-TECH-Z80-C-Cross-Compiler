# MSX 플랫폼 지원 개발 계획

## 1. 개요

HI-TECH Z80 C 컴파일러에 MSX 플랫폼 지원을 추가합니다.
**원칙**: 기존 HI-TECH C 소스코드는 수정하지 않고, 새로운 파일만 추가합니다.

## 2. 개발 범위

### 2.1 지원 대상

| 타겟 | 우선순위 | 설명 |
|------|----------|------|
| MSX-DOS | P1 (필수) | CP/M 호환, 가장 쉬움 |
| MSX-DOS2 | P2 (권장) | 서브디렉토리, 환경변수 지원 |
| MSX BIOS | P3 (선택) | ROM/게임 개발용 |

### 2.2 제외 범위

- 기존 `cpm/`, `gen/`, `stdio/`, `float/` 소스 수정
- 기존 wrapper 스크립트 수정 (새 스크립트 추가만)
- 컴파일러 코어 (cpp, p1, cgen, optim, zas, link) 수정

## 3. 디렉토리 구조

```
lib/
├── src/
│   ├── cpm/          # 기존 (수정 안 함)
│   ├── gen/          # 기존 (수정 안 함)
│   └── msx/          # 신규 - MSX 전용 소스
│       ├── crt/      # 스타트업 코드
│       ├── bios/     # BIOS 래퍼
│       ├── vdp/      # VDP 함수
│       ├── psg/      # PSG 사운드
│       ├── slot/     # 슬롯 관리
│       └── dos/      # MSX-DOS 확장
├── include/
│   └── msx/          # 신규 - MSX 헤더 파일
│       ├── bios.h
│       ├── vdp.h
│       ├── psg.h
│       ├── slot.h
│       └── msxdos.h
└── runtime/
    └── msx/          # 신규 - MSX 빌드 시스템
        └── Makefile

scripts/
└── msx/              # 신규 - MSX 컴파일 스크립트
    ├── compile-msxdos.sh
    ├── compile-msxrom.sh
    └── make-disk.sh

examples/
└── msx/              # 신규 - MSX 예제
    ├── hello/
    ├── graphics/
    └── sound/

tests/
└── msx/              # 신규 - MSX 테스트
    └── test-msx.sh
```

## 4. 개발 단계

### Phase 1: MSX-DOS 기본 지원 (8-16시간) ✅ 완료

#### 1.1 MSX-DOS 스타트업 코드
```
lib/src/msx/crt/
├── zcrtmsx.as      # MSX-DOS 스타트업 (0x100)
├── crt0msx.as      # 최소 스타트업
└── exitmsix.as     # 종료 처리
```

**zcrtmsx.as 주요 내용:**
- BSS 초기화
- 스택 설정 (MSX-DOS 호환)
- main() 호출
- 종료 코드 처리

#### 1.2 컴파일 스크립트
```
scripts/msx/
├── compile-msxdos.sh   # MSX-DOS COM 컴파일
├── zc-msx.sh           # zc 래퍼 (MSX 모드)
└── config-msx.sh       # MSX 환경 설정
```

#### 1.3 기본 테스트
- Hello World 컴파일
- openMSX에서 실행 확인

### Phase 2: MSX BIOS 래퍼 (16-24시간) ✅ 완료

#### 2.1 BIOS 함수 래퍼
```
lib/src/msx/bios/
├── chput.as        # 문자 출력 (0x00A2)
├── chget.as        # 문자 입력 (0x009F)
├── posit.as        # 커서 위치 (0x00C6)
├── cls.as          # 화면 지우기 (0x00C3)
├── beep.as         # 비프음 (0x00C0)
├── gtstck.as       # 조이스틱 (0x00D5)
├── gttrig.as       # 트리거 버튼 (0x00D8)
└── bios.as         # 범용 BIOS 호출
```

#### 2.2 헤더 파일
```
lib/include/msx/
├── bios.h          # BIOS 함수 선언
├── system.h        # 시스템 변수 주소
└── keycode.h       # 키 코드 정의
```

### Phase 3: VDP 지원 (16-24시간) ✅ 완료

#### 3.1 VDP 함수
```
lib/src/msx/vdp/
├── vdp_init.as     # VDP 초기화
├── vdp_mode.as     # 스크린 모드 설정
├── vdp_write.as    # VRAM 쓰기
├── vdp_read.as     # VRAM 읽기
├── vdp_sprite.c    # 스프라이트 관리
├── vdp_tile.c      # 타일/패턴 관리
└── vdp_text.c      # 텍스트 출력
```

#### 3.2 헤더 파일
```
lib/include/msx/
├── vdp.h           # VDP 함수/상수
├── color.h         # 색상 정의
└── sprite.h        # 스프라이트 구조체
```

### Phase 4: PSG 사운드 (8-16시간) ✅ 완료

#### 4.1 PSG 함수
```
lib/src/msx/psg/
├── psg_init.as     # PSG 초기화
├── psg_write.as    # 레지스터 쓰기
├── psg_read.as     # 레지스터 읽기
├── psg_tone.c      # 톤 생성
├── psg_noise.c     # 노이즈 생성
└── psg_env.c       # 엔벨로프
```

### Phase 5: MSX-DOS2 확장 (8-16시간) ✅ 완료

#### 5.1 DOS2 함수
```
lib/src/msx/dos/
├── dos2_env.c      # 환경 변수
├── dos2_dir.c      # 서브디렉토리
├── dos2_time.c     # 날짜/시간
└── dos2_mapper.c   # 메모리 매퍼
```

### Phase 6: ROM 카트리지 지원 (24-40시간) ✅ 완료

#### 6.1 ROM 스타트업
```
lib/src/msx/crt/
├── zcrtrom.as      # ROM 스타트업 (0x4000)
├── zcrtrom32.as    # 32KB ROM (0x4000-0xBFFF)
├── romheader.as    # ROM 헤더
└── megarom.as      # 메가롬 뱅크 스위칭
```

#### 6.2 슬롯 관리
```
lib/src/msx/slot/
├── slot_read.as    # 슬롯 읽기
├── slot_write.as   # 슬롯 쓰기
├── slot_call.as    # 인터슬롯 콜
└── slot_search.as  # 슬롯 검색
```

## 5. 파일 상세 설계

### 5.1 zcrtmsx.as (MSX-DOS 스타트업)

```asm
; zcrtmsx.as - MSX-DOS C Runtime Startup
; Compatible with HI-TECH C, does not modify original files

        psect   text,global,pure
        psect   data,global
        psect   bss,global

        psect   text

        defs    100h            ; MSX-DOS load address

        global  start, _main, __Lbss, __Hbss

start:
        ; MSX-DOS provides stack pointer
        ; Get TPA top from MSX-DOS
        ld      hl,(0006h)      ; BDOS entry (same as CP/M)
        ld      sp,hl

        ; Clear BSS section
        ld      de,__Lbss
        or      a
        ld      hl,__Hbss
        sbc     hl,de
        jr      z,nobss
        ld      c,l
        ld      b,h
        dec     bc
        ld      l,e
        ld      h,d
        inc     de
        ld      (hl),0
        ldir
nobss:
        ; Parse command line (optional)
        ld      hl,80h          ; Command tail
        ; ... argument parsing ...

        ; Call main()
        call    _main

        ; Exit to MSX-DOS
        ld      c,0             ; System reset
        jp      0005h           ; BDOS

        end     start
```

### 5.2 bios.h (MSX BIOS 헤더)

```c
/* bios.h - MSX BIOS function declarations */
#ifndef _MSX_BIOS_H
#define _MSX_BIOS_H

/* Character I/O */
void chput(char c);             /* Output character */
char chget(void);               /* Input character */
int chsns(void);                /* Check keyboard buffer */

/* Screen */
void cls(void);                 /* Clear screen */
void posit(int x, int y);       /* Set cursor position */
void beep(void);                /* Beep sound */

/* Joystick/Input */
int gtstck(int stick);          /* Read joystick */
int gttrig(int trigger);        /* Read trigger button */

/* System */
void initxt(void);              /* Initialize SCREEN 0 */
void init32(void);              /* Initialize SCREEN 1 */
void inigrp(void);              /* Initialize SCREEN 2 */

/* BIOS entry points */
#define BIOS_CHKRAM  0x0000
#define BIOS_SYNCHR  0x0008
#define BIOS_RDSLT   0x000C
#define BIOS_CHRGTR  0x0010
#define BIOS_WRSLT   0x0014
#define BIOS_OUTDO   0x0018
#define BIOS_CALSLT  0x001C
#define BIOS_DCOMPR  0x0020
#define BIOS_ENASLT  0x0024
#define BIOS_GETYPR  0x0028
#define BIOS_CALLF   0x0030
#define BIOS_KEYINT  0x0038
#define BIOS_INITIO  0x003B
#define BIOS_INIFNK  0x003E
#define BIOS_DISSCR  0x0041
#define BIOS_ENASCR  0x0044
#define BIOS_WRTVDP  0x0047
#define BIOS_RDVRM   0x004A
#define BIOS_WRTVRM  0x004D
#define BIOS_SETRD   0x0050
#define BIOS_SETWRT  0x0053
#define BIOS_FILVRM  0x0056
#define BIOS_LDIRMV  0x0059
#define BIOS_LDIRVM  0x005C
#define BIOS_CHGMOD  0x005F
#define BIOS_CHGCLR  0x0062
#define BIOS_NMI     0x0066
#define BIOS_CLRSPR  0x0069
#define BIOS_INITXT  0x006C
#define BIOS_INIT32  0x006F
#define BIOS_INIGRP  0x0072
#define BIOS_INIMLT  0x0075
#define BIOS_SETTXT  0x0078
#define BIOS_SETT32  0x007B
#define BIOS_SETGRP  0x007E
#define BIOS_SETMLT  0x0081
#define BIOS_CALPAT  0x0084
#define BIOS_CALATR  0x0087
#define BIOS_GSPSIZ  0x008A
#define BIOS_GRPPRT  0x008D
#define BIOS_GICINI  0x0090
#define BIOS_WRTPSG  0x0093
#define BIOS_RDPSG   0x0096
#define BIOS_STRTMS  0x0099
#define BIOS_CHSNS   0x009C
#define BIOS_CHGET   0x009F
#define BIOS_CHPUT   0x00A2
#define BIOS_LPTOUT  0x00A5
#define BIOS_LPTSTT  0x00A8
#define BIOS_CNVCHR  0x00AB
#define BIOS_PINLIN  0x00AE
#define BIOS_INLIN   0x00B1
#define BIOS_QINLIN  0x00B4
#define BIOS_BREAKX  0x00B7
#define BIOS_ISCNTC  0x00BA
#define BIOS_CKCNTC  0x00BD
#define BIOS_BEEP    0x00C0
#define BIOS_CLS     0x00C3
#define BIOS_POSIT   0x00C6
#define BIOS_FNKSB   0x00C9
#define BIOS_ERAFNK  0x00CC
#define BIOS_DSPFNK  0x00CF
#define BIOS_TOTEXT  0x00D2
#define BIOS_GTSTCK  0x00D5
#define BIOS_GTTRIG  0x00D8
#define BIOS_GTPAD   0x00DB
#define BIOS_GTPDL   0x00DE
#define BIOS_TAPION  0x00E1
#define BIOS_TAPIN   0x00E4
#define BIOS_TAPIOF  0x00E7
#define BIOS_TAPOON  0x00EA
#define BIOS_TAPOUT  0x00ED
#define BIOS_TAPOOF  0x00F0
#define BIOS_STMOTR  0x00F3
#define BIOS_LFTQ    0x00F6
#define BIOS_PUTQ    0x00F9
#define BIOS_RIGHTC  0x00FC
#define BIOS_LEFTC   0x00FF
#define BIOS_UPC     0x0102
#define BIOS_TUPC    0x0105
#define BIOS_DOWNC   0x0108
#define BIOS_TDOWNC  0x010B
#define BIOS_SCALXY  0x010E
#define BIOS_MAPXY   0x0111
#define BIOS_FETCHC  0x0114
#define BIOS_STOREC  0x0117
#define BIOS_SETATR  0x011A
#define BIOS_READC   0x011D
#define BIOS_SETC    0x0120
#define BIOS_NSETCX  0x0123
#define BIOS_GTASPC  0x0126
#define BIOS_PNTINI  0x0129
#define BIOS_SCANR   0x012C
#define BIOS_SCANL   0x012F

#endif /* _MSX_BIOS_H */
```

### 5.3 vdp.h (VDP 헤더)

```c
/* vdp.h - MSX VDP (TMS9918/V9938/V9958) functions */
#ifndef _MSX_VDP_H
#define _MSX_VDP_H

/* Screen modes */
#define SCREEN0     0   /* 40x24 text */
#define SCREEN1     1   /* 32x24 text */
#define SCREEN2     2   /* 256x192 graphics */
#define SCREEN3     3   /* 64x48 multicolor */

/* VDP ports */
#define VDP_DATA    0x98
#define VDP_CMD     0x99

/* Colors */
#define COLOR_TRANSPARENT   0
#define COLOR_BLACK         1
#define COLOR_GREEN         2
#define COLOR_LIGHT_GREEN   3
#define COLOR_BLUE          4
#define COLOR_LIGHT_BLUE    5
#define COLOR_DARK_RED      6
#define COLOR_CYAN          7
#define COLOR_RED           8
#define COLOR_LIGHT_RED     9
#define COLOR_YELLOW        10
#define COLOR_LIGHT_YELLOW  11
#define COLOR_DARK_GREEN    12
#define COLOR_MAGENTA       13
#define COLOR_GRAY          14
#define COLOR_WHITE         15

/* VDP functions */
void vdp_set_mode(int mode);
void vdp_set_color(int fg, int bg, int border);
void vdp_write_vram(unsigned addr, unsigned char data);
unsigned char vdp_read_vram(unsigned addr);
void vdp_fill_vram(unsigned addr, unsigned char data, unsigned count);
void vdp_copy_to_vram(unsigned addr, void *src, unsigned count);
void vdp_copy_from_vram(unsigned addr, void *dst, unsigned count);

/* Sprite functions */
void vdp_set_sprite_mode(int size, int magnify);
void vdp_set_sprite_pattern(int num, void *pattern);
void vdp_set_sprite(int num, int x, int y, int pattern, int color);
void vdp_hide_sprite(int num);

/* Text functions */
void vdp_locate(int x, int y);
void vdp_print(char *str);
void vdp_putchar(char c);

#endif /* _MSX_VDP_H */
```

## 6. 빌드 시스템

### 6.1 lib/runtime/msx/Makefile

```makefile
# MSX Runtime Library Makefile
# Does not modify any existing HI-TECH C files

HITECH_DOS ?= ../../build/dos
PATH := ../../build/host/bin:$(PATH)

# MSX source directories
MSX_SRC = ../../src/msx
CRT_SRC = $(MSX_SRC)/crt
BIOS_SRC = $(MSX_SRC)/bios
VDP_SRC = $(MSX_SRC)/vdp
PSG_SRC = $(MSX_SRC)/psg

# Output
LIBMSX = libmsx.lib
CRTMSX = zcrtmsx.obj

# Objects
CRT_OBJ = $(CRT_SRC)/zcrtmsx.obj
BIOS_OBJ = $(wildcard $(BIOS_SRC)/*.obj)
VDP_OBJ = $(wildcard $(VDP_SRC)/*.obj)
PSG_OBJ = $(wildcard $(PSG_SRC)/*.obj)

all: $(CRTMSX) $(LIBMSX)

$(CRTMSX): $(CRT_SRC)/zcrtmsx.as
	zas $< -o$@

$(LIBMSX): $(BIOS_OBJ) $(VDP_OBJ) $(PSG_OBJ)
	libr r $@ $^

%.obj: %.as
	zas $< -o$@

%.obj: %.c
	cpp $< $*.i
	p1 $*.i $*.p1
	cgen $*.p1 $*.as
	optim $*.as $*.opt
	zas $*.opt -o$@
	rm -f $*.i $*.p1 $*.as $*.opt

clean:
	rm -f $(LIBMSX) $(CRTMSX)
	rm -f $(MSX_SRC)/*/*.obj
	rm -f $(MSX_SRC)/*/*.i $(MSX_SRC)/*/*.p1
	rm -f $(MSX_SRC)/*/*.as $(MSX_SRC)/*/*.opt
```

### 6.2 scripts/msx/compile-msxdos.sh

```bash
#!/bin/bash
# compile-msxdos.sh - Compile C source to MSX-DOS COM file
# Uses HI-TECH C without modifying original files

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Configuration
HITECH_DOS="${HITECH_DOS:-$PROJECT_ROOT/build/dos}"
MSX_LIB="$PROJECT_ROOT/lib/runtime/msx"
MSX_INC="$PROJECT_ROOT/lib/include/msx"

# Add to PATH
export PATH="$PROJECT_ROOT/build/host/bin:$PATH"

# Parse arguments
USE_FLOAT=0
VERBOSE=0
OUTPUT=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -f|--float) USE_FLOAT=1; shift ;;
        -v|--verbose) VERBOSE=1; shift ;;
        -o) OUTPUT="$2"; shift 2 ;;
        -*) echo "Unknown option: $1"; exit 1 ;;
        *) SOURCES+=("$1"); shift ;;
    esac
done

if [ ${#SOURCES[@]} -eq 0 ]; then
    echo "Usage: $0 [-f] [-v] [-o output] source.c [source2.c ...]"
    echo "  -f, --float    Link floating point library"
    echo "  -v, --verbose  Verbose output"
    echo "  -o output      Output filename (default: first source name)"
    exit 1
fi

# Determine output name
if [ -z "$OUTPUT" ]; then
    OUTPUT=$(basename "${SOURCES[0]}" .c)
fi
OUTPUT_UPPER=$(echo "$OUTPUT" | tr '[:lower:]' '[:upper:]')

[ $VERBOSE -eq 1 ] && echo "Compiling for MSX-DOS: ${SOURCES[*]} -> $OUTPUT_UPPER.COM"

# Compile each source file
OBJECTS=()
for src in "${SOURCES[@]}"; do
    name=$(basename "$src" .c)

    [ $VERBOSE -eq 1 ] && echo "  Preprocessing: $src"
    cpp -I"$MSX_INC" "$src" "$name.i"

    [ $VERBOSE -eq 1 ] && echo "  Parsing: $name.i"
    p1 "$name.i" "$name.p1"

    [ $VERBOSE -eq 1 ] && echo "  Code generation: $name.p1"
    cgen "$name.p1" "$name.as"

    [ $VERBOSE -eq 1 ] && echo "  Optimization: $name.as"
    optim "$name.as" "$name.opt"

    [ $VERBOSE -eq 1 ] && echo "  Assembly: $name.opt"
    zas "$name.opt" -o"$name.obj"

    OBJECTS+=("$name.obj")

    # Cleanup intermediate files
    rm -f "$name.i" "$name.p1" "$name.as" "$name.opt"
done

# Build library list
LIBS=""
if [ -f "$MSX_LIB/libmsx.lib" ]; then
    LIBS="$LIBS $MSX_LIB/libmsx.lib"
fi
if [ $USE_FLOAT -eq 1 ]; then
    LIBS="$LIBS $HITECH_DOS/ZLIBF.LIB"
fi
LIBS="$LIBS $HITECH_DOS/ZLIBC.LIB"

# Select CRT
if [ -f "$MSX_LIB/zcrtmsx.obj" ]; then
    CRT="$MSX_LIB/zcrtmsx.obj"
else
    CRT="$HITECH_DOS/ZCRTCPM.OBJ"
    echo "Warning: Using CP/M CRT (MSX CRT not found)"
fi

# Link
[ $VERBOSE -eq 1 ] && echo "  Linking..."
link -Z -Ptext=0,data,bss -o"$OUTPUT.lnk" "$CRT" ${OBJECTS[*]} $LIBS

# Generate COM file
[ $VERBOSE -eq 1 ] && echo "  Generating COM..."
objtohex -R -B100H "$OUTPUT.lnk" "$OUTPUT_UPPER.COM"

# Cleanup
rm -f "$OUTPUT.lnk" ${OBJECTS[*]}

echo "Created: $OUTPUT_UPPER.COM"
```

## 7. 예제 프로그램

### 7.1 examples/msx/hello/hello.c

```c
/* hello.c - Simple MSX-DOS Hello World */
#include <stdio.h>

int main(void) {
    printf("Hello, MSX World!\n");
    printf("Compiled with HI-TECH C\n");
    return 0;
}
```

### 7.2 examples/msx/graphics/sprite.c

```c
/* sprite.c - MSX Sprite Example */
#include <msx/bios.h>
#include <msx/vdp.h>

/* Simple 8x8 sprite pattern */
unsigned char player_pattern[] = {
    0x18, 0x3C, 0x7E, 0xFF,
    0xFF, 0x7E, 0x3C, 0x18
};

int main(void) {
    int x = 128, y = 96;
    int stick;

    /* Initialize screen */
    vdp_set_mode(SCREEN2);
    vdp_set_sprite_mode(8, 0);  /* 8x8 sprites */

    /* Set sprite pattern */
    vdp_set_sprite_pattern(0, player_pattern);

    /* Main loop */
    while (1) {
        /* Read joystick */
        stick = gtstck(0);

        /* Move sprite */
        if (stick == 1) y--;      /* Up */
        if (stick == 5) y++;      /* Down */
        if (stick == 3) x--;      /* Left */
        if (stick == 7) x++;      /* Right */

        /* Update sprite position */
        vdp_set_sprite(0, x, y, 0, COLOR_WHITE);

        /* Check for trigger to exit */
        if (gttrig(0)) break;
    }

    return 0;
}
```

## 8. 테스트 계획

### 8.1 tests/msx/test-msx.sh

```bash
#!/bin/bash
# MSX compilation and emulator tests

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

source "$PROJECT_ROOT/scripts/msx/compile-msxdos.sh"

PASSED=0
FAILED=0

echo "MSX Platform Tests"
echo "=================="

# Test 1: Compile hello world
echo -n "Test 1: Hello World compilation... "
if compile_msxdos "$PROJECT_ROOT/examples/msx/hello/hello.c" >/dev/null 2>&1; then
    if [ -f "HELLO.COM" ]; then
        echo "PASS"
        PASSED=$((PASSED + 1))
    else
        echo "FAIL (no output)"
        FAILED=$((FAILED + 1))
    fi
else
    echo "FAIL (compilation error)"
    FAILED=$((FAILED + 1))
fi

# Test 2: Check COM file size
echo -n "Test 2: COM file size check... "
if [ -f "HELLO.COM" ]; then
    SIZE=$(wc -c < HELLO.COM)
    if [ "$SIZE" -gt 100 ] && [ "$SIZE" -lt 65536 ]; then
        echo "PASS ($SIZE bytes)"
        PASSED=$((PASSED + 1))
    else
        echo "FAIL (unexpected size: $SIZE)"
        FAILED=$((FAILED + 1))
    fi
else
    echo "SKIP"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
```

## 9. 일정 및 마일스톤

| 단계 | 작업 | 예상 시간 | 산출물 |
|------|------|----------|--------|
| M1 | Phase 1: MSX-DOS 기본 | 8-16h | zcrtmsx.obj, compile-msxdos.sh |
| M2 | Phase 2: BIOS 래퍼 | 16-24h | libmsx.lib (BIOS) |
| M3 | Phase 3: VDP 지원 | 16-24h | libmsx.lib (VDP) |
| M4 | Phase 4: PSG 지원 | 8-16h | libmsx.lib (PSG) |
| M5 | Phase 5: DOS2 확장 | 8-16h | libmsx.lib (DOS2) |
| M6 | Phase 6: ROM 지원 | 24-40h | zcrtrom.obj |

**총 예상 시간: 80-136시간**

## 10. 검증 방법

1. **컴파일 테스트**: 각 예제 프로그램 컴파일 성공
2. **크기 테스트**: 생성된 COM 파일 크기 적정 범위
3. **에뮬레이터 테스트**: openMSX에서 실행 확인
4. **호환성 테스트**: 기존 CP/M 컴파일 영향 없음 확인

## 11. 제약 사항

1. 기존 HI-TECH C 소스 파일 수정 금지
2. 기존 라이브러리 바이너리 수정 금지
3. 새 파일은 `lib/src/msx/`, `lib/include/msx/`, `scripts/msx/` 하위에만 생성
4. 기존 빌드 프로세스에 영향 없어야 함
