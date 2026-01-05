# MSX 플랫폼 지원 문서

## 1. 개요

HI-TECH Z80 C 컴파일러의 MSX 플랫폼 지원 구현 문서입니다.
**원칙**: 기존 HI-TECH C 소스코드는 수정하지 않고, 새로운 파일만 추가합니다.

**구현 상태**: 완료 (2024년 구현)

## 2. 지원 범위

### 2.1 지원 대상

| 타겟 | 상태 | 설명 |
|------|------|------|
| MSX-DOS | 완료 | CP/M 호환, .COM 실행 파일 생성 |
| MSX-DOS2 | 완료 | 서브디렉토리, 환경변수, 메모리 매퍼 지원 |
| ROM 카트리지 | 완료 | 16KB/32KB ROM, MegaROM 지원 |

### 2.2 제외 범위

- 기존 `cpm/`, `gen/`, `stdio/`, `float/` 소스 수정
- 기존 wrapper 스크립트 수정 (새 스크립트 추가만)
- 컴파일러 코어 (cpp, p1, cgen, optim, zas, link) 수정

## 3. 디렉토리 구조

```
lib/
├── src/
│   ├── cpm/              # 기존 (수정 안 함)
│   ├── gen/              # 기존 (수정 안 함)
│   └── msx/              # MSX 전용 소스
│       ├── crt/          # 스타트업 코드 (4개 파일)
│       ├── bios/         # BIOS 래퍼 (24개 파일)
│       ├── vdp/          # VDP 함수 (16개 파일)
│       ├── psg/          # PSG 사운드 (9개 파일)
│       ├── slot/         # 슬롯 관리 (3개 파일)
│       └── dos/          # MSX-DOS 확장 (7개 파일)
├── include/
│   └── msx/              # MSX 헤더 파일 (9개)
│       ├── bios.h        # BIOS 함수 선언
│       ├── vdp.h         # VDP 함수/상수/색상
│       ├── psg.h         # PSG 사운드
│       ├── sprite.h      # 스프라이트 구조체
│       ├── slot.h        # 슬롯 관리
│       ├── msxdos.h      # MSX-DOS/DOS2 함수
│       ├── rom.h         # ROM 개발용
│       ├── system.h      # 시스템 변수 주소
│       └── keycode.h     # 키 코드 정의
└── runtime/
    └── msx/              # MSX 빌드 시스템
        ├── Makefile
        └── libmsx.lib    # 빌드된 라이브러리 (59개 모듈)

scripts/
└── msx/                  # MSX 컴파일 스크립트
    ├── compile-msxdos.sh # MSX-DOS COM 컴파일
    ├── compile-msxrom.sh # ROM 카트리지 컴파일
    └── make-disk.sh      # 디스크 이미지 생성

examples/
└── msx/                  # MSX 예제 (9개)
    ├── hello/            # Hello World 예제
    │   ├── hello.c       # 표준 printf 사용
    │   ├── msxhello.c    # BIOS 호출 사용
    │   ├── romhello.c    # ROM용 (BIOS only)
    │   ├── biostest.c    # BIOS 테스트
    │   └── biostest2.c   # BIOS 테스트 2
    ├── graphics/         # 그래픽 예제
    │   ├── sprite.c      # 스프라이트 예제
    │   └── screen2.c     # SCREEN 2 그래픽
    └── sound/            # 사운드 예제
        ├── beep.c        # PSG 비프음
        └── melody.c      # PSG 멜로디

tests/
└── msx/                  # MSX 테스트 (23개 테스트)
    └── test-msx.sh
```

## 4. 구현된 모듈

### 4.1 CRT 스타트업 코드 (lib/src/msx/crt/)

| 파일 | 용도 | 로드 주소 |
|------|------|----------|
| zcrtmsx.as | MSX-DOS 프로그램 | 0x0100 |
| zcrtrom.as | 16KB ROM 카트리지 | 0x4000-0x7FFF |
| zcrtrom32.as | 32KB ROM 카트리지 | 0x4000-0xBFFF |
| megarom.as | MegaROM 뱅크 스위칭 | 0x4000+ |

### 4.2 BIOS 래퍼 (lib/src/msx/bios/) - 24개 모듈

```
문자 I/O:     chput.as, chget.as, chsns.as
화면:         cls.as, posit.as, beep.as
입력:         gtstck.as, gttrig.as
스크린 모드:  initxt.as, init32.as, inigrp.as, inimlt.as, chgmod.as
VRAM:         wrtvrm.as, rdvrm.as, filvrm.as, ldirvm.as, ldirmv.as
PSG:          wrtpsg.as, rdpsg.as, gicini.as
디스플레이:   disscr.as, enascr.as, clrspr.as
```

### 4.3 VDP 함수 (lib/src/msx/vdp/) - 16개 모듈

```
기본:         vdp_write.as, vdp_read.as, vdp_setreg.as, vdp_status.as
메모리:       vdp_fill.as, vdp_copy2v.as, vdp_copyfv.as
화면:         vdp_screen.as, vdp_mode.as, vdp_color.as, vdp_vsync.as
스프라이트:   vdp_sprite.as, vdp_sptpat.as
텍스트/타일:  vdp_text.as, vdp_tile.as, vdp_pset.as
```

### 4.4 PSG 사운드 (lib/src/msx/psg/) - 9개 모듈

```
기본:         psg_reg.as, psg_init.as
톤:           psg_tone.as, psg_freq.as, psg_note.as
효과:         psg_noise.as, psg_env.as, psg_mixer.as, psg_beep.as
```

### 4.5 슬롯 관리 (lib/src/msx/slot/) - 3개 모듈

```
slot_rw.as    # 슬롯 읽기/쓰기
slot_call.as  # 인터슬롯 콜
slot_util.as  # 슬롯 유틸리티 (검색 등)
```

### 4.6 MSX-DOS 확장 (lib/src/msx/dos/) - 7개 모듈

```
기본:         bdos.as, dos_io.as, dos_file.as
DOS2 전용:    dos2_env.as, dos2_time.as, dos2_dir.as, dos2_map.as
```

## 5. 사용 방법

### 5.1 MSX-DOS 프로그램 컴파일

```bash
# 기본 사용법
./scripts/msx/compile-msxdos.sh hello.c

# 옵션
./scripts/msx/compile-msxdos.sh -v -o myprogram hello.c  # 상세 출력, 출력명 지정
./scripts/msx/compile-msxdos.sh -f calc.c                # 부동소수점 라이브러리 포함

# 결과: HELLO.COM (MSX-DOS에서 실행 가능)
```

### 5.2 ROM 카트리지 컴파일

```bash
# 16KB ROM (기본)
./scripts/msx/compile-msxrom.sh game.c

# 32KB ROM
./scripts/msx/compile-msxrom.sh -32 game.c

# 옵션
./scripts/msx/compile-msxrom.sh -v -32 -o mygame game.c

# 결과: GAME.ROM (openMSX에서 실행: openmsx -cart GAME.ROM)
```

**주의**: ROM 프로그램에서는 printf/stdio를 사용할 수 없습니다. BIOS 호출을 직접 사용하세요.

### 5.3 디스크 이미지 생성

```bash
# 720KB MSX-DOS 디스크 이미지 생성
./scripts/msx/make-disk.sh -o game.dsk HELLO.COM GAME.COM

# 결과: game.dsk (openMSX에서 사용: openmsx -diska game.dsk)
```

### 5.4 라이브러리 빌드

```bash
cd lib/runtime/msx
make clean && make

# 결과: libmsx.lib (59개 모듈), zcrtmsx.obj
```

## 6. 헤더 파일 API

### 6.1 bios.h - BIOS 함수

```c
#include <msx/bios.h>

/* 문자 I/O */
void chput(char c);              /* 문자 출력 */
char chget(void);                /* 문자 입력 (대기) */
int  chsns(void);                /* 키보드 버퍼 확인 */

/* 화면 */
void cls(void);                  /* 화면 지우기 */
void posit(int x, int y);        /* 커서 위치 설정 */
void beep(void);                 /* 비프음 */

/* 입력 장치 */
int gtstck(int stick);           /* 조이스틱 읽기 (0-8) */
int gttrig(int trigger);         /* 트리거 버튼 읽기 */

/* 스크린 모드 */
void initxt(void);               /* SCREEN 0 초기화 */
void init32(void);               /* SCREEN 1 초기화 */
void inigrp(void);               /* SCREEN 2 초기화 */
void chgmod(int mode);           /* 스크린 모드 변경 */

/* BIOS 주소 상수 */
#define BIOS_CHPUT   0x00A2
#define BIOS_CHGET   0x009F
/* ... 전체 BIOS 주소 정의 포함 */
```

### 6.2 vdp.h - VDP 함수 및 색상

```c
#include <msx/vdp.h>

/* 스크린 모드 */
#define SCREEN0     0   /* 40x24 텍스트 */
#define SCREEN1     1   /* 32x24 텍스트 */
#define SCREEN2     2   /* 256x192 그래픽 */
#define SCREEN3     3   /* 64x48 멀티컬러 */

/* 색상 (TMS9918) */
#define COLOR_TRANSPARENT   0
#define COLOR_BLACK         1
#define COLOR_GREEN         2
#define COLOR_WHITE         15
/* ... 16색 전체 정의 */

/* VDP 포트 */
#define VDP_DATA    0x98
#define VDP_CMD     0x99

/* VDP 함수 */
void vdp_set_mode(int mode);
void vdp_set_color(int fg, int bg, int border);
void vdp_write_vram(unsigned addr, unsigned char data);
unsigned char vdp_read_vram(unsigned addr);
void vdp_fill_vram(unsigned addr, unsigned char data, unsigned count);
void vdp_copy_to_vram(unsigned addr, void *src, unsigned count);

/* 스프라이트 */
void vdp_set_sprite_mode(int size, int magnify);
void vdp_set_sprite_pattern(int num, void *pattern);
void vdp_set_sprite(int num, int x, int y, int pattern, int color);
```

### 6.3 psg.h - PSG 사운드

```c
#include <msx/psg.h>

/* PSG 포트 */
#define PSG_ADDR    0xA0
#define PSG_WRITE   0xA1
#define PSG_READ    0xA2

/* PSG 함수 */
void psg_init(void);
void psg_write(int reg, int value);
int  psg_read(int reg);
void psg_tone(int channel, int period);
void psg_volume(int channel, int volume);
void psg_noise(int period);
void psg_envelope(int period, int shape);
void psg_beep(int freq, int duration);
void psg_note(int channel, int note, int octave);
```

### 6.4 slot.h - 슬롯 관리

```c
#include <msx/slot.h>

/* 슬롯 매크로 */
#define MAKE_SLOT(primary, secondary)  ((primary) | ((secondary) << 2) | 0x80)

/* 슬롯 함수 */
unsigned char slot_read(int slot, unsigned addr);
void slot_write(int slot, unsigned addr, unsigned char data);
void slot_call(int slot, unsigned addr);
int  slot_find_rom(void);
```

### 6.5 msxdos.h - MSX-DOS 확장

```c
#include <msx/msxdos.h>

/* BDOS 함수 호출 */
int bdos(int func, int param);

/* DOS2 환경 변수 */
char *dos2_getenv(char *name);
int   dos2_setenv(char *name, char *value);

/* DOS2 디렉토리 */
int dos2_mkdir(char *path);
int dos2_chdir(char *path);
int dos2_rmdir(char *path);

/* DOS2 날짜/시간 */
void dos2_gettime(int *hour, int *min, int *sec);
void dos2_getdate(int *year, int *month, int *day);
```

## 7. 메모리 맵

### 7.1 MSX-DOS 프로그램

```
0x0000-0x00FF: 시스템 영역 (점프 테이블)
0x0100-0xBFFF: TPA (프로그램 영역)
0xC000-0xFFFF: 시스템/DOS 영역
```

### 7.2 16KB ROM 카트리지

```
0x0000-0x3FFF: BIOS ROM (슬롯 0)
0x4000-0x7FFF: 카트리지 ROM (16KB)
0x8000-0xBFFF: 미사용 또는 확장
0xC000-0xFFFF: RAM (스택, 변수)
```

### 7.3 32KB ROM 카트리지

```
0x0000-0x3FFF: BIOS ROM (슬롯 0)
0x4000-0x7FFF: 카트리지 ROM 페이지 1 (16KB)
0x8000-0xBFFF: 카트리지 ROM 페이지 2 (16KB)
0xC000-0xFFFF: RAM (스택, 변수)
```

## 8. ROM 헤더 구조

```
오프셋  크기  내용
0x4000  2     시그니처 'AB' (0x41, 0x42)
0x4002  2     초기화 주소 (INIT)
0x4004  2     STATEMENT 핸들러 (0 = 미사용)
0x4006  2     DEVICE 핸들러 (0 = 미사용)
0x4008  2     TEXT 포인터 (0 = 미사용)
0x400A  6     예약 (0으로 채움)
```

## 9. 테스트

### 9.1 전체 테스트 실행

```bash
./tests/msx/test-msx.sh
```

### 9.2 테스트 결과 (23개 테스트)

```
Infrastructure Tests (7개):
- 컴파일 스크립트 존재 확인
- MSX 디렉토리 구조 확인
- MSX 헤더 파일 확인 (9개)
- MSX 소스 모듈 확인
- CRT 스타트업 파일 확인 (3개)
- HI-TECH C 도구 확인
- 예제 프로그램 확인

MSX-DOS Compilation Tests (4개):
- hello.c 컴파일
- COM 파일 크기 확인
- msxhello.c 컴파일 (BIOS)
- sprite.c 컴파일 (VDP)
- beep.c 컴파일 (PSG)

ROM Compilation Tests (3개):
- 16KB ROM 컴파일
- 32KB ROM 컴파일
- ROM 헤더 시그니처 확인

Script Option Tests (4개):
- 도움말 옵션
- 상세 출력 옵션
- 출력 파일명 옵션
- 없는 파일 에러 처리

Content Verification Tests (4개):
- 헤더 파일 내용 확인
- BIOS 모듈 수 확인 (>20)
- VDP 모듈 수 확인 (>10)
- PSG 모듈 수 확인 (>5)
```

## 10. 에뮬레이터 테스트

### 10.1 openMSX

```bash
# MSX-DOS 프로그램
openmsx -diska mydisk.dsk

# ROM 카트리지
openmsx -cart GAME.ROM

# MSX2로 테스트
openmsx -machine Philips_NMS_8250 -cart GAME.ROM
```

### 10.2 WebMSX

WebMSX (https://webmsx.org)에서 ROM 파일을 드래그앤드롭으로 테스트 가능.

## 11. 제약 사항

1. **기존 파일 수정 금지**: HI-TECH C 원본 소스/바이너리 수정 불가
2. **ROM에서 stdio 불가**: ROM 프로그램은 printf 등 사용 불가 (BIOS 직접 호출 필요)
3. **MSX1 호환**: 기본적으로 MSX1 호환 코드 생성 (MSX2 VDP 기능은 별도 구현 필요)
4. **스택 위치**: ROM에서는 0xF380, MSX-DOS에서는 TPA 상단 사용

## 12. 향후 확장 가능 영역

- MSX2/MSX2+ VDP (V9938/V9958) 고급 기능
- MSX-MUSIC (OPLL) 지원
- MSX-AUDIO (Y8950) 지원
- 터보R 전용 기능
- MegaROM 매퍼 다양화 (ASCII8, ASCII16, Konami, etc.)
