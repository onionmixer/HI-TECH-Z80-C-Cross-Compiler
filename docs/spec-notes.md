# HI-TECH Z80 C Compiler v4.11 - Specification Notes

이 문서는 HI-TECH Z80 C Cross Compiler의 핵심 사양을 정리합니다.
매뉴얼(Hi-Tech-Z80-V411.pdf)과 소스 코드에서 추출한 정보입니다.

## 1. 버전 정보

- **원본 버전**: v4.11 (1989년 10월)
- **저작권**: Copyright (C) 1984-1989 HI-TECH SOFTWARE
- **현재 라이선스**: Microchip Technology Inc. (2018년 공개)
- **VERSION.H 표기**: 5.02 (Microchip 재배포 버전)

## 2. 컴파일러 드라이버 (ZC) 옵션

소스: `z80/ZC.C`

### 2.1 일반 옵션

| 옵션 | 설명 |
|------|------|
| `-q` | Quiet 모드 - 배너 출력 안 함 |
| `-V` | Verbose 모드 - 실행 명령 표시 |
| `-O` | 옵티마이저 활성화 |
| `-C` | 컴파일만 (링크 안 함), .obj 파일 생성 |
| `-S` | 어셈블리 출력 (.as 파일 생성, 어셈블 안 함) |

### 2.2 전처리기 옵션

| 옵션 | 설명 |
|------|------|
| `-Dname` | 매크로 정의 |
| `-Dname=value` | 값을 가진 매크로 정의 |
| `-Uname` | 매크로 정의 해제 |
| `-Ipath` | 인클루드 검색 경로 추가 |

### 2.3 출력 옵션

| 옵션 | 설명 |
|------|------|
| `-Ofilename` | 출력 파일 이름 지정 |
| `-CPM` | CP/M COM 파일 생성 (기본: ROM HEX) |
| `-Arom,ram,size` | 메모리 주소 지정 (16진수) |

### 2.4 링커/디버그 옵션

| 옵션 | 설명 |
|------|------|
| `-Lname` | 라이브러리 링크 |
| `-Fpsect=addr` | psect 주소 지정 (링커 전달) |
| `-G` | 심볼릭 디버깅 정보 생성 |
| `-H` | 링커에 -H 옵션 전달 |
| `-M` | 맵 파일 생성 |
| `-X` | 로컬 심볼 제거 |

### 2.5 기타 옵션

| 옵션 | 설명 |
|------|------|
| `-W[n]` | 경고 레벨 설정 |
| `-Cr[file]` | 교차 참조 생성 |
| `-T` | Avocet 어셈블러 호환 출력 |
| `-P` | 실행 프로파일링 |

## 3. 메모리 모델

### 3.1 CP/M 모드 (-CPM)

```
0000h - 00FFh : CP/M Zero Page (시스템 예약)
0100h         : 프로그램 시작 (TPA 시작)
              : TEXT 섹션
              : DATA 섹션
              : BSS 섹션
              : HEAP (위쪽으로 성장)
              : ...
BDOS-1        : STACK (아래쪽으로 성장)
BDOS          : CP/M BDOS
```

### 3.2 ROM 모드 (-A옵션)

```
-Arom,ram,size 형식으로 지정
예: -A8000,6000,2000

rom (0x8000)  : TEXT (ROM에 배치)
              : 초기화 데이터 원본

ram (0x6000)  : DATA (RAM에 복사)
              : BSS
size (0x2000) : STACK 영역 크기
```

### 3.3 Program Sections (psect)

| psect | 설명 | 특성 |
|-------|------|------|
| text | 코드 섹션 | ROM, 읽기전용 |
| data | 초기화된 데이터 | RAM, 읽기/쓰기 |
| bss | 미초기화 데이터 | RAM, 0으로 초기화 |
| stack | 스택 영역 | RAM |

## 4. 컴파일 파이프라인

```
소스파일.c
    |
    v
[CPP] ─────────────────────── C 전처리기
    |  -D, -U, -I 옵션 처리
    |  매크로 확장, 조건부 컴파일
    v
전처리된 출력 (tmpf1)
    |
    v
[P1] ──────────────────────── 파서/분석기 (Pass 1)
    |  구문 분석, 타입 검사
    |  중간 코드 생성
    v
중간 파일 (tmpf2, tmpf3)
    |
    v
[CGEN] ────────────────────── 코드 생성기
    |  Z80 어셈블리 생성
    v
어셈블리 출력 (.as 또는 tmpf1)
    |
    v
[OPTIM] ───────────────────── 피폴 옵티마이저 (선택)
    |  -O 옵션시 실행
    v
최적화된 어셈블리
    |
    v
[ZAS] ─────────────────────── Z80 어셈블러
    |  오브젝트 파일 생성
    v
오브젝트 파일 (.obj)
    |
    v
[LINK] ────────────────────── 링커
    |  심볼 해결, 재배치
    v
링크된 오브젝트 (l.obj)
    |
    v
[OBJTOHEX] ────────────────── 변환기
    |  -CPM: COM 파일
    |  기본: Intel HEX
    v
최종 출력 (.com 또는 .hex)
```

## 5. 라이브러리 구성

### 5.1 표준 라이브러리

| 라이브러리 | 설명 | 소스 위치 |
|------------|------|-----------|
| zlibc.lib | 일반 C 라이브러리 | gen/ |
| zlibcpm.lib | CP/M 전용 함수 | cpm/ |
| zlibstdio.lib | 표준 I/O (전체) | stdio/ |
| zlibstds.lib | 표준 I/O (축소) | stdio/ |
| zlibf.lib | 부동소수점 수학 | float/ |

### 5.2 스타트업 코드

| 파일 | 설명 | 용도 |
|------|------|------|
| zcrtcpm.obj | CP/M 스타트업 | -CPM 모드 |
| zcrt.obj | ROM 스타트업 | 기본 (임베디드) |
| zcrti.obj | 초기화 코드 | 공통 |
| zdrtcpm.obj | 디버그 스타트업 | 디버깅 |
| zrrtcpm.obj | ROM 재배치 스타트업 | ROM 실행 |

### 5.3 자동 링크 순서

```
1. zcrtcpm.obj (또는 zcrt.obj)  - 스타트업
2. 사용자 오브젝트 파일들
3. zlibc.lib                    - 자동 링크 (-Lc)
4. 추가 라이브러리 (-L옵션)
```

## 6. 데이터 타입

소스: `diskA/HITECH/HITECH.H`, `diskA/HITECH/LIMITS.H`

### 6.1 기본 타입 크기

| 타입 | 크기 | 범위 |
|------|------|------|
| char | 1 byte | -128 ~ 127 (signed) |
| unsigned char | 1 byte | 0 ~ 255 |
| short | 2 bytes | -32768 ~ 32767 |
| unsigned short | 2 bytes | 0 ~ 65535 |
| int | 2 bytes | -32768 ~ 32767 |
| unsigned int | 2 bytes | 0 ~ 65535 |
| long | 4 bytes | -2^31 ~ 2^31-1 |
| unsigned long | 4 bytes | 0 ~ 2^32-1 |
| float | 4 bytes | IEEE 754 단정밀도 |
| double | 4 bytes | float와 동일 |
| pointer | 2 bytes | 16비트 주소 |

### 6.2 HI-TECH 타입 별칭

소스: `diskA/HITECH/HITECH.H`

```c
#define uchar   unsigned char
#define ulong   unsigned long
#define ushort  unsigned short

#define BOOL    unsigned char   /* 불리언 */
#define FAST    char            /* 빠른 카운터 */
#define UFAST   unsigned char   /* 빠른 unsigned 카운터 */
#define BYTE    unsigned char   /* 1바이트 */
#define INT_16  short           /* 16비트 signed */
#define UINT_16 unsigned short  /* 16비트 unsigned */
#define INT_32  long            /* 32비트 signed */
#define UINT_32 unsigned long   /* 32비트 unsigned */
```

### 6.3 레지스터 변수

Z80은 레지스터 변수를 1개만 지원 (IX 또는 IY 레지스터):

```c
#define REG1    register  /* 반드시 레지스터 */
#define REG2    auto      /* 가능하면 레지스터 */
#define REG3    auto      /* 여유 있으면 레지스터 */
```

## 7. 헤더 파일

| 헤더 | 설명 |
|------|------|
| assert.h | assert 매크로 |
| conio.h | 콘솔 I/O (getch, putch 등) |
| cpm.h | CP/M BDOS/BIOS 인터페이스 |
| ctype.h | 문자 분류 함수 |
| exec.h | 프로그램 실행 |
| float.h | 부동소수점 상수 |
| hitech.h | HI-TECH 공통 정의 |
| intrpt.h | 인터럽트 처리 |
| limits.h | 타입 한계값 |
| math.h | 수학 함수 |
| setjmp.h | 비지역 점프 |
| signal.h | 시그널 처리 |
| stat.h | 파일 상태 |
| stdarg.h | 가변 인자 |
| stddef.h | 표준 정의 |
| stdio.h | 표준 I/O |
| stdlib.h | 일반 유틸리티 |
| string.h | 문자열 함수 |
| sys.h | 시스템 호출 |
| time.h | 시간 함수 |
| unixio.h | Unix 스타일 I/O |

## 8. 어셈블러 (ZAS) 구문

### 8.1 지시어

| 지시어 | 설명 |
|--------|------|
| psect name | 프로그램 섹션 선언 |
| global name | 전역 심볼 선언 |
| equ value | 상수 정의 |
| defb b1,b2,... | 바이트 정의 |
| defw w1,w2,... | 워드 정의 (리틀 엔디안) |
| defs n | n 바이트 공간 예약 |
| if cond | 조건부 어셈블리 시작 |
| else | 조건부 else |
| endif | 조건부 종료 |
| include "file" | 파일 포함 |
| macro name | 매크로 정의 시작 |
| endm | 매크로 정의 종료 |

### 8.2 연산자

| 연산자 | 설명 |
|--------|------|
| + - * / | 산술 연산 |
| & \| ^ | 비트 연산 |
| << >> | 시프트 |
| high() | 상위 바이트 |
| low() | 하위 바이트 |

### 8.3 예제

```asm
    psect   text
    global  _main

_main:
    push    ix
    ld      ix,0
    add     ix,sp

    ; 함수 본문

    pop     ix
    ret

    psect   data
_mydata:
    defb    1,2,3,4
    defw    0x1234

    psect   bss
_buffer:
    defs    64      ; 64바이트 버퍼
```

## 9. 링커 스크립트 형식

### 9.1 psect 배치

```
-ptext=0,data,bss           # CP/M 모드
-ptext=0x8000,data=0x6000   # ROM 모드
```

### 9.2 옵션

| 옵션 | 설명 |
|------|------|
| -z | 미사용 함수 제거 |
| -m | 맵 파일 생성 |
| -o file | 출력 파일 지정 |

## 10. CP/M BDOS 인터페이스

소스: `cpm/CPM.H`

### 10.1 BDOS 함수 호출

```c
#include <cpm.h>

int bdos(int func, int param);
int bdoshl(int func, int param);  /* HL 반환 */
```

### 10.2 주요 BDOS 함수

| 번호 | 함수 | 설명 |
|------|------|------|
| 0 | P_TERMCPM | 프로그램 종료 |
| 1 | C_READ | 콘솔 입력 |
| 2 | C_WRITE | 콘솔 출력 |
| 9 | C_WRITESTR | 문자열 출력 |
| 10 | C_READSTR | 문자열 입력 |
| 15 | F_OPEN | 파일 열기 |
| 16 | F_CLOSE | 파일 닫기 |
| 17 | F_SFIRST | 첫 번째 파일 검색 |
| 18 | F_SNEXT | 다음 파일 검색 |
| 19 | F_DELETE | 파일 삭제 |
| 20 | F_READ | 순차 읽기 |
| 21 | F_WRITE | 순차 쓰기 |
| 22 | F_MAKE | 파일 생성 |
| 25 | DRV_GET | 현재 드라이브 |
| 26 | F_DMAOFF | DMA 주소 설정 |
| 33 | F_READRAND | 랜덤 읽기 |
| 34 | F_WRITERAND | 랜덤 쓰기 |
| 35 | F_SIZE | 파일 크기 |
| 36 | F_RANDREC | 랜덤 레코드 설정 |

## 11. 사전 정의 매크로

| 매크로 | 값 | 설명 |
|--------|-----|------|
| HI_TECH_C | 1 | HI-TECH C 컴파일러 표시 |
| z80 | 1 | Z80 타겟 |
| CPM | 1 | CP/M 모드시 (-CPM) |
| _HOSTED | 1 | 호스팅 환경시 |

## 12. 참고 문서

- `manuals/Hi-Tech-Z80-V411.pdf` - 공식 매뉴얼
- `manuals/Z80DOC.pdf` - Z80 언어 참조
- `manuals/2018 Microchip licence.pdf` - 라이선스 문서

---

*이 문서는 Linux 포팅 프로젝트의 일환으로 작성되었습니다.*
*최종 업데이트: 2025-01-04*
