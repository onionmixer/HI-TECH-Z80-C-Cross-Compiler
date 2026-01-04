# HI-TECH Z80 C Cross Compiler v4.11 - Linux 포팅 상세 개발계획

## 목차
1. [프로젝트 개요](#1-프로젝트-개요)
2. [현재 상태 분석](#2-현재-상태-분석)
3. [기술적 도전과제](#3-기술적-도전과제)
4. [개발 환경 구성](#4-개발-환경-구성)
5. [Phase 0: 사전 준비](#5-phase-0-사전-준비)
6. [Phase 1: 빌드 시스템 구축](#6-phase-1-빌드-시스템-구축)
7. [Phase 2: 호스트 도구 포팅](#7-phase-2-호스트-도구-포팅)
8. [Phase 3: 타겟 라이브러리 재빌드](#8-phase-3-타겟-라이브러리-재빌드)
9. [Phase 4: 통합 및 패키징](#9-phase-4-통합-및-패키징)
10. [Phase 5: 테스트 전략](#10-phase-5-테스트-전략)
11. [Phase 6: 릴리스 및 유지보수](#11-phase-6-릴리스-및-유지보수)
12. [디렉토리 구조 설계](#12-디렉토리-구조-설계)
13. [위험 요소 및 대응 방안](#13-위험-요소-및-대응-방안)
14. [참고 자료](#14-참고-자료)

---

## 1. 프로젝트 개요

### 1.1 목표
MS-DOS 전용 HI-TECH Z80 C Cross Compiler v4.11을 현대 Linux x86_64 호스트에서 에뮬레이션 없이 네이티브로 실행되도록 포팅한다.

### 1.2 범위
- **포함**: C 컴파일 파이프라인, 옵티마이저, 어셈블러, 링커, CP/M COM 생성, 표준 라이브러리, 예제 빌드
- **제외**: GUI 도구, Windows 지원, 다른 타겟 아키텍처 (8086, 8096, m68k)

### 1.3 라이선스 고려사항
- Microchip 라이선스 (LICENSE, manuals/2018 Microchip licence.pdf) 준수
- 바이너리 및 소스 변경 재배포 시 라이선스 조건 확인 필요

---

## 2. 현재 상태 분석

### 2.1 저장소 구조
```
HI-TECH-Z80-C-Cross-Compiler/
├── diskA/HITECH/          # 원본 DOS 설치 파일
│   ├── *.EXE              # DOS 실행파일 (CPP, P1, CGEN, OPTIM, ZAS, LINK, OBJTOHEX, DEHUFF)
│   ├── *.H                # 헤더 파일 (18개)
│   └── *.OBJ              # 런타임 객체 파일
├── diskB/HITECH/          # 추가 도구
│   ├── LIBR.EXE           # 라이브러리 관리자
│   ├── CREF.EXE           # 교차 참조 도구
│   ├── DUMP.COM           # 덤프 유틸리티
│   └── *.LIB              # 사전 빌드 라이브러리
├── diskB/EXAMPLES/        # CP/M 예제 프로그램
├── diskB/SOURCES/         # ZC.C 소스 (드라이버)
├── z80/                   # ZC.C 드라이버 소스
├── cpm/                   # CP/M 런타임 소스 (.C + .AS)
├── gen/                   # 일반 라이브러리 소스
├── stdio/                 # 표준 I/O 라이브러리 소스
├── float/                 # 부동소수점 라이브러리 소스
├── romstdio/              # ROM stdio 라이브러리 소스
└── manuals/               # PDF 문서
```

### 2.2 DOS 실행파일 인벤토리

| 파일명 | 크기 | 위치 | 소스 가용성 | 용도 |
|--------|------|------|-------------|------|
| CPP.EXE | 18,774 | diskA/HITECH | 없음 | C 전처리기 |
| P1.EXE | 48,762 | diskA/HITECH | 없음 | 파서/분석기 (Pass 1) |
| CGEN.EXE | 76,570 | diskA/HITECH | 없음 | 코드 생성기 |
| OPTIM.EXE | 30,042 | diskA/HITECH | 없음 | 피폴 옵티마이저 |
| ZAS.EXE | 38,522 | diskA/HITECH | 없음 | Z80 어셈블러 |
| LINK.EXE | 31,836 | diskA/HITECH | 없음 | 링커 |
| OBJTOHEX.EXE | 26,482 | diskA/HITECH | 없음 | OBJ→HEX/COM 변환기 |
| DEHUFF.EXE | 9,140 | diskA/HITECH | 없음 | 허프만 압축 해제 |
| LIBR.EXE | 14,478 | diskB/HITECH | 없음 | 라이브러리 관리자 |
| CREF.EXE | 15,540 | diskB/HITECH | 없음 | 교차 참조 생성기 |

### 2.3 소스 코드 현황

#### 가용한 소스
1. **z80/ZC.C** - 컴파일러 드라이버 (808줄)
   - 이미 `#if unix` 조건부 코드 포함
   - K&R 스타일 함수 정의
   - DOS 전용 코드: `spawnv`, `_getargs`, 경로 처리

2. **cpm/*.C, cpm/*.AS** - CP/M 런타임 (25개 .C, 19개 .AS)
3. **gen/*.C, gen/*.AS** - 일반 라이브러리 (12개 .C, 64개 .AS)
4. **stdio/*.C** - 표준 I/O 함수
5. **float/*.C, float/*.AS** - 부동소수점 연산
6. **romstdio/*.C** - ROM stdio 버전

#### 미가용 소스 (핵심 도구)
- cpp, p1, cgen, optim, zas, link, objtohex, libr, cref, enhuff, dehuff, packup

### 2.4 ZC.C 분석

```c
// 경로 설정 (lines 90-116)
static char * paths[] = {
#if unix
    "bin/link",           // Unix: bin/디렉토리 + 확장자 없음
    "bin/objtohex",
    ...
#else
    "link.exe",           // DOS: 현재 디렉토리 + .exe
    "objtohex.exe",
    ...
#endif
};

// 임시 파일 (lines 131-148)
static char * temps[] = {
#if unix
    "ctmp1XXXXX",         // Unix: mktemp 패턴
    ...
#else
    "$ctmp1.$$$",         // DOS: 고정 이름
    ...
#endif
};

// 프로세스 실행 (lines 568-587)
#if unix
unx_exec(name, vec) {
    short pid;
    int status;
    if(pid = fork()) {
        while(wait(&status) != pid) continue;
        return status;
    }
    execv(name, vec);
    exit(1);
}
#endif
```

---

## 3. 기술적 도전과제

### 3.1 핵심 도전과제

| 우선순위 | 과제 | 설명 | 난이도 |
|----------|------|------|--------|
| 1 | 소스 부재 | cpp, p1, cgen, optim, zas, link, objtohex, libr 소스 없음 | 높음 |
| 2 | DOS API 의존성 | spawnv, _getargs, stat 등 DOS 전용 API | 중간 |
| 3 | 경로 규칙 | 백슬래시, 드라이브 문자, 대소문자 처리 | 중간 |
| 4 | 어셈블러 구문 | .AS 파일은 HI-TECH zas 전용 구문 사용 | 높음 |
| 5 | 파일 인코딩 | CRLF 줄바꿈, high-bit 문자 | 낮음 |
| 6 | K&R C 구문 | 레거시 코드, 암묵적 int, deprecated 함수 | 중간 |

### 3.2 소스 확보 전략

#### 옵션 A: HI-TECH C v3.09 소스 활용
- GitHub `agn453/HI-TECH-Z80-C` 저장소에서 v3.09 소스 확보
- v4.11과의 차이점 분석 후 forward-port
- 장점: 검증된 소스, 커뮤니티 지원
- 단점: 버전 차이로 인한 호환성 문제 가능

#### 옵션 B: DOSBox 래퍼 (임시 방안)
- 원본 DOS 바이너리를 DOSBox/dosemu로 실행
- 쉘 스크립트로 래핑하여 Linux 인터페이스 제공
- 장점: 빠른 구현, 완벽한 호환성
- 단점: 성능 저하, 외부 의존성

#### 옵션 C: Clean-room 재구현
- 입출력 동작 분석 후 독립적 재구현
- 장점: 라이선스 명확, 최적화 기회
- 단점: 시간 소요, 호환성 검증 필요

### 3.3 권장 전략
**하이브리드 접근법**:
1. Phase 2 동안 DOSBox 래퍼로 부트스트랩
2. v3.09 소스를 기반으로 점진적 네이티브 포팅
3. 각 도구 완성 시 래퍼 대체

---

## 4. 개발 환경 구성

### 4.1 필수 패키지 (Ubuntu/Debian)

```bash
# 빌드 도구
sudo apt install build-essential gcc g++ make cmake

# 개발 도구
sudo apt install git bison flex

# DOS 에뮬레이션 (부트스트랩용)
sudo apt install dosbox dosemu2

# CP/M 에뮬레이션 (테스트용)
sudo apt install cpmtools
# 또는 직접 빌드: zxcc, runz80

# 추가 유틸리티
sudo apt install python3 python3-pip dos2unix
```

### 4.2 필수 패키지 (Fedora/RHEL)

```bash
sudo dnf install gcc gcc-c++ make cmake bison flex git
sudo dnf install dosbox dos2unix python3
```

### 4.3 필수 패키지 (Arch Linux)

```bash
sudo pacman -S base-devel cmake bison flex dosbox python dos2unix
```

### 4.4 CP/M 에뮬레이터 빌드

```bash
# ZXCC (권장)
git clone https://github.com/agn453/ZXCC.git
cd ZXCC
make && sudo make install

# 또는 RunZ80
git clone https://github.com/xxx/runz80.git
cd runz80
make && sudo make install
```

### 4.5 프로젝트 복제 및 초기화

```bash
git clone https://github.com/xxx/HI-TECH-Z80-C-Cross-Compiler.git
cd HI-TECH-Z80-C-Cross-Compiler

# 서브모듈 초기화 (v3.09 소스용)
git submodule add https://github.com/agn453/HI-TECH-Z80-C.git external/hitech-v309
git submodule update --init --recursive
```

---

## 5. Phase 0: 사전 준비

### 5.1 저장소 무결성 검증

#### 작업 5.1.1: SHA-256 체크섬 검증
```bash
# scripts/verify-archive.sh
#!/bin/bash
EXPECTED_SHA256="<계산된 해시값>"
ACTUAL_SHA256=$(sha256sum Microchip_Hitech_C_Z80.zip | cut -d' ' -f1)

if [ "$EXPECTED_SHA256" = "$ACTUAL_SHA256" ]; then
    echo "Archive integrity verified."
else
    echo "WARNING: Archive checksum mismatch!"
    exit 1
fi
```

#### 작업 5.1.2: 원본 아카이브 내용 비교
```bash
# diskA/, diskB/와 ZIP 내용 비교
unzip -l Microchip_Hitech_C_Z80.zip > /tmp/zip_contents.txt
diff <(find diskA diskB -type f | sort) <(cat /tmp/zip_contents.txt | awk '{print $4}' | sort)
```

### 5.2 문서 추출

#### 작업 5.2.1: 명세 요약 문서 생성
```bash
mkdir -p docs
# PDF에서 핵심 정보 추출 (수동 또는 pdftotext 활용)
pdftotext manuals/Hi-Tech-Z80-V411.pdf docs/v411-spec-raw.txt
```

**docs/spec-notes.md 생성 내용:**
- 컴파일러 옵션 정리
- 메모리 모델 설명
- 라이브러리 구성
- 링커 스크립트 문법

### 5.3 파일 정규화

#### 작업 5.3.1: CRLF → LF 변환 스크립트
```bash
# scripts/normalize-eol.sh
#!/bin/bash
set -e

# 변환 대상 확장자
EXTENSIONS=("c" "C" "h" "H" "as" "AS" "txt" "md")

for ext in "${EXTENSIONS[@]}"; do
    find . -name "*.$ext" -type f -exec dos2unix {} \;
done

echo "Line ending normalization complete."
```

#### 작업 5.3.2: 파일명 대소문자 정규화
```bash
# scripts/normalize-case.sh
#!/bin/bash
# 소문자로 통일 (옵션)
# 주의: git에서 대소문자 변경 추적 필요

for file in $(find diskA diskB -name "*.[CH]" -o -name "*.AS"); do
    lowercase=$(echo "$file" | tr '[:upper:]' '[:lower:]')
    if [ "$file" != "$lowercase" ]; then
        git mv "$file" "${file}.tmp"
        git mv "${file}.tmp" "$lowercase"
    fi
done
```

### 5.4 버전 관리 설정

#### 작업 5.4.1: .gitignore 업데이트
```gitignore
# 빌드 산출물
build/
*.o
*.obj
*.lib
*.com
*.hex
*.bin

# 임시 파일
*.tmp
*.$$$
/tmp/

# 에디터
*.swp
*~
.vscode/
.idea/

# DOS 에뮬레이터 설정
dosbox*.conf
```

#### 작업 5.4.2: .editorconfig 생성
```ini
# .editorconfig
root = true

[*]
end_of_line = lf
charset = utf-8
trim_trailing_whitespace = true
insert_final_newline = true

[*.{c,C,h,H}]
indent_style = tab
tab_width = 8

[*.{as,AS}]
indent_style = tab
tab_width = 8

[Makefile]
indent_style = tab

[*.md]
indent_style = space
indent_size = 2
```

---

## 6. Phase 1: 빌드 시스템 구축

### 6.1 디렉토리 구조 생성

```bash
mkdir -p src/host-tools/{zc,cpp,p1,cgen,optim,zas,link,objtohex,libr,cref}
mkdir -p src/host-tools/utils/{enhuff,dehuff,packup}
mkdir -p lib/{include,runtime}
mkdir -p build/{host,target}
mkdir -p config
mkdir -p scripts
mkdir -p tests/{unit,integration}
mkdir -p wrappers
```

### 6.2 경로 설정 파일

#### config/paths.mk
```makefile
# HI-TECH Z80 C Compiler - Path Configuration
# 이 파일을 수정하여 설치 경로를 사용자화하세요

# 설치 접두사
PREFIX ?= /usr/local/hitech

# 하위 디렉토리
BINDIR = $(PREFIX)/bin
LIBDIR = $(PREFIX)/lib
INCDIR = $(PREFIX)/include
DOCDIR = $(PREFIX)/share/doc/hitech-z80

# 소스 디렉토리 (빌드 시스템 내부용)
SRCDIR = $(CURDIR)/src
BUILDDIR = $(CURDIR)/build

# 호스트 컴파일러 설정
HOST_CC = gcc
HOST_CFLAGS = -Wall -Wextra -O2 -g
HOST_LDFLAGS =

# 크로스 컴파일러 설정 (타겟 라이브러리 빌드용)
ZC = $(BINDIR)/zc
ZAS = $(BINDIR)/zas
LIBR = $(BINDIR)/libr

# 기본 환경 변수
export HITECH = $(PREFIX)
export HITBIN = $(BINDIR)
export HITLIB = $(LIBDIR)
export HITINC = $(INCDIR)
```

#### config/config.h
```c
/*
 * HI-TECH Z80 C Compiler - Configuration Header
 * 이 파일은 configure 스크립트에 의해 생성됩니다
 */

#ifndef _HITECH_CONFIG_H
#define _HITECH_CONFIG_H

/* 설치 경로 */
#define HITECH_PREFIX     "/usr/local/hitech"
#define HITECH_BINDIR     HITECH_PREFIX "/bin"
#define HITECH_LIBDIR     HITECH_PREFIX "/lib"
#define HITECH_INCDIR     HITECH_PREFIX "/include"

/* 기본 검색 경로 */
#define DEFAULT_INCLUDE_PATH    HITECH_INCDIR
#define DEFAULT_LIBRARY_PATH    HITECH_LIBDIR

/* 환경 변수 이름 */
#define ENV_HITECH      "HITECH"
#define ENV_HITBIN      "HITBIN"
#define ENV_HITLIB      "HITLIB"
#define ENV_HITINC      "HITINC"
#define ENV_TMPDIR      "TMPDIR"

/* 임시 파일 기본 디렉토리 */
#define DEFAULT_TMPDIR  "/tmp"

/* 버전 정보 */
#define HITECH_VERSION  "4.11-linux"
#define HITECH_YEAR     "2025"

/* 플랫폼 감지 */
#if defined(__linux__)
#define PLATFORM_LINUX  1
#define PLATFORM_UNIX   1
#elif defined(__APPLE__)
#define PLATFORM_MACOS  1
#define PLATFORM_UNIX   1
#elif defined(_WIN32)
#define PLATFORM_WINDOWS 1
#else
#error "Unsupported platform"
#endif

/* 경로 구분자 */
#if PLATFORM_UNIX
#define PATH_SEPARATOR      '/'
#define PATH_SEPARATOR_STR  "/"
#define PATH_LIST_SEPARATOR ':'
#else
#define PATH_SEPARATOR      '\\'
#define PATH_SEPARATOR_STR  "\\"
#define PATH_LIST_SEPARATOR ';'
#endif

/* 실행 파일 확장자 */
#if PLATFORM_UNIX
#define EXE_SUFFIX      ""
#else
#define EXE_SUFFIX      ".exe"
#endif

#endif /* _HITECH_CONFIG_H */
```

### 6.3 루트 Makefile

```makefile
# HI-TECH Z80 C Compiler for Linux - Root Makefile
#
# 타겟:
#   all       - 모든 것 빌드 (호스트 도구 + 타겟 라이브러리)
#   host      - 호스트 도구만 빌드
#   target    - 타겟 라이브러리만 빌드
#   install   - 시스템에 설치
#   check     - 테스트 실행
#   clean     - 빌드 산출물 정리
#   distclean - 모든 생성 파일 정리

include config/paths.mk

.PHONY: all host target install check clean distclean

# 기본 타겟
all: host target

# 호스트 도구 빌드
host: host-zc host-utils
	@echo "Host tools build complete."

host-zc:
	$(MAKE) -C src/host-tools/zc

host-utils:
	$(MAKE) -C src/host-tools/utils

# DOSBox 래퍼 (임시 부트스트랩)
wrappers:
	$(MAKE) -C wrappers

# 타겟 라이브러리 빌드 (호스트 도구 필요)
target: host wrappers
	$(MAKE) -C lib/runtime

# 설치
install: all
	install -d $(DESTDIR)$(BINDIR)
	install -d $(DESTDIR)$(LIBDIR)
	install -d $(DESTDIR)$(INCDIR)
	install -d $(DESTDIR)$(DOCDIR)

	# 호스트 도구 설치
	install -m 755 build/host/bin/* $(DESTDIR)$(BINDIR)/

	# 래퍼 스크립트 설치 (아직 네이티브가 없는 도구용)
	install -m 755 wrappers/*.sh $(DESTDIR)$(BINDIR)/

	# 라이브러리 설치
	install -m 644 build/target/lib/*.lib $(DESTDIR)$(LIBDIR)/
	install -m 644 build/target/lib/*.obj $(DESTDIR)$(LIBDIR)/

	# 헤더 설치
	install -m 644 lib/include/*.h $(DESTDIR)$(INCDIR)/

	# 문서 설치
	install -m 644 docs/*.md $(DESTDIR)$(DOCDIR)/

	# 환경 설정 스크립트
	install -m 644 env/hitech-env.sh $(DESTDIR)$(PREFIX)/

	@echo "Installation complete. Run 'source $(PREFIX)/hitech-env.sh' to set up environment."

# 테스트
check: all
	$(MAKE) -C tests run

# 정리
clean:
	$(MAKE) -C src/host-tools/zc clean
	$(MAKE) -C src/host-tools/utils clean
	$(MAKE) -C wrappers clean
	$(MAKE) -C lib/runtime clean
	rm -rf build/

distclean: clean
	rm -f config/config.h
	rm -f config/*.generated

# 도움말
help:
	@echo "HI-TECH Z80 C Compiler for Linux"
	@echo ""
	@echo "Targets:"
	@echo "  all       - Build everything"
	@echo "  host      - Build host tools only"
	@echo "  target    - Build target libraries only"
	@echo "  install   - Install to PREFIX (default: /usr/local/hitech)"
	@echo "  check     - Run tests"
	@echo "  clean     - Remove build artifacts"
	@echo ""
	@echo "Variables:"
	@echo "  PREFIX    - Installation prefix (default: /usr/local/hitech)"
	@echo "  DESTDIR   - Staging directory for packaging"
```

### 6.4 Configure 스크립트

```bash
#!/bin/bash
# configure - HI-TECH Z80 C Compiler 설정 스크립트

set -e

# 기본값
PREFIX="/usr/local/hitech"
ENABLE_WRAPPERS=yes
ENABLE_NATIVE=no

# 인자 파싱
for arg in "$@"; do
    case $arg in
        --prefix=*)
            PREFIX="${arg#*=}"
            ;;
        --enable-wrappers)
            ENABLE_WRAPPERS=yes
            ;;
        --disable-wrappers)
            ENABLE_WRAPPERS=no
            ;;
        --enable-native)
            ENABLE_NATIVE=yes
            ;;
        --help)
            echo "Usage: ./configure [options]"
            echo ""
            echo "Options:"
            echo "  --prefix=PATH       Installation prefix [/usr/local/hitech]"
            echo "  --enable-wrappers   Use DOSBox wrappers for missing tools [default]"
            echo "  --disable-wrappers  Require native tools only"
            echo "  --enable-native     Build native versions from v3.09 source"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            exit 1
            ;;
    esac
done

# 필수 프로그램 검사
echo "Checking for required programs..."

check_program() {
    if command -v "$1" &> /dev/null; then
        echo "  $1: found"
        return 0
    else
        echo "  $1: NOT FOUND"
        return 1
    fi
}

MISSING=0
check_program gcc || MISSING=1
check_program make || MISSING=1
check_program git || MISSING=1

if [ "$ENABLE_WRAPPERS" = "yes" ]; then
    check_program dosbox || echo "  WARNING: dosbox not found, wrappers won't work"
fi

if [ $MISSING -eq 1 ]; then
    echo "ERROR: Required programs are missing. Please install them."
    exit 1
fi

# config/config.h 생성
echo "Generating config/config.h..."
cat > config/config.h << EOF
/*
 * HI-TECH Z80 C Compiler - Configuration Header
 * Generated by configure on $(date)
 */

#ifndef _HITECH_CONFIG_H
#define _HITECH_CONFIG_H

#define HITECH_PREFIX     "${PREFIX}"
#define HITECH_BINDIR     HITECH_PREFIX "/bin"
#define HITECH_LIBDIR     HITECH_PREFIX "/lib"
#define HITECH_INCDIR     HITECH_PREFIX "/include"

#define DEFAULT_INCLUDE_PATH    HITECH_INCDIR
#define DEFAULT_LIBRARY_PATH    HITECH_LIBDIR

#define ENV_HITECH      "HITECH"
#define ENV_TMPDIR      "TMPDIR"
#define DEFAULT_TMPDIR  "/tmp"

#define HITECH_VERSION  "4.11-linux"

#define PLATFORM_LINUX  1
#define PLATFORM_UNIX   1
#define PATH_SEPARATOR      '/'
#define PATH_SEPARATOR_STR  "/"
#define EXE_SUFFIX      ""

#endif /* _HITECH_CONFIG_H */
EOF

# config/paths.mk 업데이트
echo "Generating config/paths.mk..."
cat > config/paths.mk << EOF
# Generated by configure on $(date)
PREFIX = ${PREFIX}
ENABLE_WRAPPERS = ${ENABLE_WRAPPERS}
ENABLE_NATIVE = ${ENABLE_NATIVE}

BINDIR = \$(PREFIX)/bin
LIBDIR = \$(PREFIX)/lib
INCDIR = \$(PREFIX)/include
DOCDIR = \$(PREFIX)/share/doc/hitech-z80

SRCDIR = \$(CURDIR)/src
BUILDDIR = \$(CURDIR)/build

HOST_CC = gcc
HOST_CFLAGS = -Wall -Wextra -O2 -g -I\$(CURDIR)/config
HOST_LDFLAGS =

ZC = \$(BINDIR)/zc
ZAS = \$(BINDIR)/zas
LIBR = \$(BINDIR)/libr

export HITECH = \$(PREFIX)
export HITBIN = \$(BINDIR)
export HITLIB = \$(LIBDIR)
export HITINC = \$(INCDIR)
EOF

echo ""
echo "Configuration complete."
echo ""
echo "  PREFIX: ${PREFIX}"
echo "  Wrappers: ${ENABLE_WRAPPERS}"
echo "  Native tools: ${ENABLE_NATIVE}"
echo ""
echo "Run 'make' to build."
```

---

## 7. Phase 2: 호스트 도구 포팅

### 7.1 ZC.C 컴파일러 드라이버 포팅

#### 7.1.1 소스 파일 구조
```
src/host-tools/zc/
├── Makefile
├── zc.c              # 수정된 메인 소스
├── hitech.h          # 플랫폼 호환성 헤더
├── version.h         # 버전 정보
└── compat/
    ├── compat.h      # POSIX 호환성 래퍼
    └── compat.c
```

#### 7.1.2 주요 수정 사항

**A. K&R → ANSI C 변환**

```c
// 변경 전 (K&R 스타일)
static void
setout(s)
register char * s;
{
    ...
}

// 변경 후 (ANSI C)
static void
setout(char *s)
{
    ...
}
```

**B. 함수 프로토타입 추가**
```c
// zc.c 상단에 추가
static void setout(char *s);
static void print(const char *s);
static void rm(const char *file);
static void doit(void);
static void addlib(const char *s);
static void addobj(const char *s);
static void compile(char *s);
static void assemble(char *s);
static int doexec(const char *name, char **vec);
static char *xalloc(size_t s);
static void error(const char *s, ...);
static void get_addresses(void);
```

**C. Deprecated 함수 대체**

```c
// 변경 전
extern char * mktemp();
gets(buf);

// 변경 후
#include <stdlib.h>
#include <unistd.h>

// mktemp → mkstemp
static char *safe_mktemp(char *template) {
    int fd = mkstemp(template);
    if (fd >= 0) {
        close(fd);
        return template;
    }
    return NULL;
}

// gets → fgets
if (fgets(buf, sizeof(buf), stdin)) {
    buf[strcspn(buf, "\n")] = '\0';  // 줄바꿈 제거
}
```

**D. DOS 전용 코드 제거/대체**

```c
// 변경 전 (lines 199-202)
#if !unix
    if(argc == 1)
        argv = _getargs((char *)0, PROMPT);
#endif

// 변경 후
// DOS의 _getargs 기능 제거 - Unix에서는 명령줄 사용

// 변경 전 (line 676)
while((i = spawnv(name, vec))) {

// 변경 후 - unx_exec 함수 통일 사용
i = unx_exec(name, vec);
```

**E. 경로 처리 개선**

```c
// 새로운 경로 처리 함수
static char *path_join(const char *dir, const char *file) {
    size_t dlen = strlen(dir);
    size_t flen = strlen(file);
    char *result = xalloc(dlen + flen + 2);

    strcpy(result, dir);
    if (dlen > 0 && dir[dlen-1] != PATH_SEPARATOR) {
        result[dlen] = PATH_SEPARATOR;
        result[dlen+1] = '\0';
    }
    strcat(result, file);
    return result;
}

static char *find_executable(const char *name) {
    // HITBIN 환경 변수 확인
    char *bindir = getenv("HITBIN");
    if (!bindir) {
        bindir = getenv("HITECH");
        if (bindir) {
            bindir = path_join(bindir, "bin");
        } else {
            bindir = HITECH_BINDIR;  // 기본값
        }
    }
    return path_join(bindir, name);
}
```

**F. 임시 파일 처리 개선**

```c
// 안전한 임시 파일 생성
static char *create_temp_file(const char *prefix) {
    char *tmpdir = getenv("TMPDIR");
    if (!tmpdir) tmpdir = "/tmp";

    size_t len = strlen(tmpdir) + strlen(prefix) + 12;
    char *path = xalloc(len);
    snprintf(path, len, "%s/%sXXXXXX", tmpdir, prefix);

    int fd = mkstemp(path);
    if (fd < 0) {
        error("Cannot create temporary file");
    }
    close(fd);
    return path;
}

// 정리 함수
static void cleanup_temps(void) {
    for (int i = 0; i < sizeof(temps)/sizeof(temps[0]); i++) {
        if (temps[i]) {
            unlink(temps[i]);
        }
    }
}
```

#### 7.1.3 ZC Makefile

```makefile
# src/host-tools/zc/Makefile

include ../../../config/paths.mk

SRCS = zc.c compat/compat.c
OBJS = $(SRCS:.c=.o)
TARGET = $(BUILDDIR)/host/bin/zc

CFLAGS = $(HOST_CFLAGS) -I. -I../../../config
LDFLAGS = $(HOST_LDFLAGS)

.PHONY: all clean install

all: $(TARGET)

$(TARGET): $(OBJS)
	@mkdir -p $(dir $@)
	$(HOST_CC) $(LDFLAGS) -o $@ $(OBJS)

%.o: %.c
	$(HOST_CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f $(OBJS) $(TARGET)

install: $(TARGET)
	install -m 755 $(TARGET) $(DESTDIR)$(BINDIR)/zc
```

### 7.2 DOSBox 래퍼 스크립트

래퍼는 아직 네이티브로 포팅되지 않은 도구들을 DOSBox를 통해 실행합니다.

#### 7.2.1 공통 래퍼 라이브러리

```bash
# wrappers/dosbox-common.sh
#!/bin/bash
# DOSBox 래퍼 공통 함수

DOSBOX_CONF="${HITECH:-/usr/local/hitech}/etc/dosbox.conf"
HITECH_DOS="${HITECH:-/usr/local/hitech}/dos"

# DOSBox 구성 파일 생성
generate_dosbox_conf() {
    local workdir="$1"
    local conf_file="$workdir/dosbox-auto.conf"

    cat > "$conf_file" << EOF
[sdl]
output=surface
fullscreen=false

[cpu]
core=auto
cycles=max

[dosbox]
memsize=16

[autoexec]
mount C "$HITECH_DOS"
mount D "$workdir"
D:
EOF
    echo "$conf_file"
}

# DOS 경로로 변환
to_dos_path() {
    local path="$1"
    # /path/to/file -> D:\PATH\TO\FILE
    echo "D:$(echo "$path" | sed 's|/|\\|g' | tr '[:lower:]' '[:upper:]')"
}

# 임시 작업 디렉토리 생성
create_work_dir() {
    local dir=$(mktemp -d)
    echo "$dir"
}

# DOSBox 실행
run_dosbox() {
    local conf="$1"
    shift
    local commands="$@"

    # 명령을 autoexec에 추가
    echo "$commands" >> "$conf"
    echo "exit" >> "$conf"

    # 무음 모드로 실행
    dosbox -conf "$conf" -noconsole 2>/dev/null
}
```

#### 7.2.2 개별 도구 래퍼

```bash
# wrappers/cpp.sh
#!/bin/bash
# C 전처리기 래퍼

source "$(dirname "$0")/dosbox-common.sh"

TOOL_NAME="CPP.EXE"

# 인자 처리
ARGS=""
INPUT=""
OUTPUT=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        -I*)
            # 인클루드 경로 변환
            path="${1:2}"
            dos_path=$(to_dos_path "$path")
            ARGS="$ARGS -I$dos_path"
            ;;
        -D*|-U*)
            ARGS="$ARGS $1"
            ;;
        -o)
            shift
            OUTPUT="$1"
            ;;
        *)
            if [[ -f "$1" ]]; then
                INPUT="$1"
            else
                ARGS="$ARGS $1"
            fi
            ;;
    esac
    shift
done

if [[ -z "$INPUT" ]]; then
    echo "Error: No input file specified" >&2
    exit 1
fi

# 작업 디렉토리 설정
WORKDIR=$(create_work_dir)
trap "rm -rf $WORKDIR" EXIT

# 입력 파일 복사
cp "$INPUT" "$WORKDIR/"
INPUT_BASE=$(basename "$INPUT")

# DOSBox 설정 생성
CONF=$(generate_dosbox_conf "$WORKDIR")

# 명령 구성
DOS_CMD="C:\\$TOOL_NAME $ARGS $(to_dos_path "$INPUT_BASE")"
if [[ -n "$OUTPUT" ]]; then
    DOS_CMD="$DOS_CMD > $(to_dos_path "$(basename "$OUTPUT")")"
fi

# 실행
run_dosbox "$CONF" "$DOS_CMD"

# 출력 복사
if [[ -n "$OUTPUT" ]]; then
    cp "$WORKDIR/$(basename "$OUTPUT")" "$OUTPUT"
else
    cat "$WORKDIR"/*.i 2>/dev/null
fi
```

```bash
# wrappers/zas.sh
#!/bin/bash
# Z80 어셈블러 래퍼

source "$(dirname "$0")/dosbox-common.sh"

TOOL_NAME="ZAS.EXE"

# 인자 파싱
ARGS=""
INPUT=""
OUTPUT=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        -o|-O)
            shift
            OUTPUT="$1"
            ;;
        -j|-x|-n)
            ARGS="$ARGS $1"
            ;;
        *)
            if [[ -f "$1" ]]; then
                INPUT="$1"
            else
                ARGS="$ARGS $1"
            fi
            ;;
    esac
    shift
done

if [[ -z "$INPUT" ]]; then
    echo "Error: No input file specified" >&2
    exit 1
fi

WORKDIR=$(create_work_dir)
trap "rm -rf $WORKDIR" EXIT

cp "$INPUT" "$WORKDIR/"
INPUT_BASE=$(basename "$INPUT")

CONF=$(generate_dosbox_conf "$WORKDIR")

# 출력 파일명 결정
if [[ -z "$OUTPUT" ]]; then
    OUTPUT="${INPUT%.as}.obj"
    OUTPUT="${OUTPUT%.AS}.obj"
fi
OUTPUT_BASE=$(basename "$OUTPUT")

DOS_CMD="C:\\$TOOL_NAME $ARGS -O$OUTPUT_BASE $INPUT_BASE"

run_dosbox "$CONF" "$DOS_CMD"

# 결과 복사
if [[ -f "$WORKDIR/$OUTPUT_BASE" ]]; then
    cp "$WORKDIR/$OUTPUT_BASE" "$OUTPUT"
else
    echo "Error: Assembly failed" >&2
    exit 1
fi
```

#### 7.2.3 래퍼 Makefile

```makefile
# wrappers/Makefile

include ../config/paths.mk

WRAPPERS = cpp.sh p1.sh cgen.sh optim.sh zas.sh link.sh objtohex.sh libr.sh cref.sh
COMMON = dosbox-common.sh

TARGETS = $(addprefix $(BUILDDIR)/host/bin/,$(WRAPPERS:.sh=))

.PHONY: all clean install

all: $(TARGETS)

$(BUILDDIR)/host/bin/%: %.sh $(COMMON)
	@mkdir -p $(dir $@)
	cat $(COMMON) $< > $@
	chmod +x $@

clean:
	rm -f $(TARGETS)

install: $(TARGETS)
	@for wrapper in $(TARGETS); do \
		name=$$(basename $$wrapper); \
		if [ ! -f $(DESTDIR)$(BINDIR)/$$name ]; then \
			install -m 755 $$wrapper $(DESTDIR)$(BINDIR)/$$name; \
		fi; \
	done
```

### 7.3 핵심 도구 네이티브 포팅 (v3.09 기반)

#### 7.3.1 소스 확보 및 분석

```bash
# external/hitech-v309 서브모듈에서 소스 분석
cd external/hitech-v309

# v3.09 도구 소스 목록 확인
ls -la cpp/
ls -la cgen/
ls -la optim/
ls -la zas/
ls -la link/
ls -la objtohex/
ls -la libr/
```

#### 7.3.2 버전 차이 분석 체크리스트

각 도구에 대해:

| 항목 | v3.09 | v4.11 | 차이점 |
|------|-------|-------|--------|
| CPP | | | |
| - 매크로 처리 | | | |
| - 인클루드 경로 | | | |
| - 조건부 컴파일 | | | |
| P1 | | | |
| - 언어 기능 | | | |
| - 타입 시스템 | | | |
| CGEN | | | |
| - 코드 생성 패턴 | | | |
| - 레지스터 할당 | | | |
| OPTIM | | | |
| - 최적화 패스 | | | |
| ZAS | | | |
| - 지시어 | | | |
| - 명령어 세트 | | | |
| LINK | | | |
| - 객체 포맷 | | | |
| - psect 처리 | | | |
| OBJTOHEX | | | |
| - 출력 포맷 | | | |
| LIBR | | | |
| - 아카이브 포맷 | | | |

#### 7.3.3 포팅 절차 (도구별)

**CPP (C 전처리기)**

```bash
# 1. 소스 복사
cp -r external/hitech-v309/cpp src/host-tools/cpp/

# 2. DOS 의존성 제거
# - 파일 I/O를 POSIX API로 변환
# - 경로 처리 수정

# 3. 빌드 테스트
cd src/host-tools/cpp
make

# 4. 기능 테스트
./cpp -DHI_TECH_C -Dz80 test.c test.i
diff test.i expected.i
```

**ZAS (Z80 어셈블러)**

ZAS는 가장 중요한 도구 중 하나입니다. `.AS` 파일 구문을 정확히 처리해야 합니다.

```c
// src/host-tools/zas/zas.h
// HI-TECH 어셈블러 구문 정의

// psect (Program Section) 지시어
typedef enum {
    PSECT_TEXT,     // 코드 섹션
    PSECT_DATA,     // 초기화된 데이터
    PSECT_BSS,      // 미초기화 데이터
    PSECT_ABS,      // 절대 주소 섹션
} PsectType;

// 지시어
typedef enum {
    DIR_PSECT,      // psect 선언
    DIR_GLOBAL,     // 전역 심볼
    DIR_EQU,        // 상수 정의
    DIR_DEFB,       // 바이트 정의
    DIR_DEFW,       // 워드 정의
    DIR_DEFS,       // 공간 예약
    DIR_IF,         // 조건부 어셈블리
    DIR_ELSE,
    DIR_ENDIF,
    DIR_INCLUDE,    // 파일 포함
    DIR_MACRO,      // 매크로 정의
    DIR_ENDM,
} Directive;
```

**LIBR (라이브러리 관리자)**

```c
// src/host-tools/libr/libr.c
// HI-TECH .LIB 포맷 처리

/*
 * HI-TECH 라이브러리 포맷:
 * - 헤더: 매직 넘버 + 모듈 테이블
 * - 모듈: 각 .OBJ 파일
 * - 심볼 테이블
 */

#define LIB_MAGIC   0x1234  // 확인 필요

typedef struct {
    uint16_t magic;
    uint16_t module_count;
    // ...
} LibHeader;

// 명령:
// libr r library.lib module.obj   - 추가/교체
// libr d library.lib module       - 삭제
// libr t library.lib              - 목록
// libr x library.lib              - 추출
```

### 7.4 유틸리티 도구

#### 7.4.1 ENHUFF/DEHUFF 구현

`.HUF` 파일은 허프만 압축 아카이브입니다.

```c
// src/host-tools/utils/dehuff.c

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

/*
 * HI-TECH .HUF 파일 포맷 (리버스 엔지니어링 필요)
 *
 * 구조 추정:
 * - 파일 헤더
 * - 허프만 트리 인코딩
 * - 압축된 데이터
 * - 파일 디렉토리 (파일명, 오프셋, 크기)
 */

typedef struct {
    uint8_t  magic[4];      // "HUF\0" 또는 유사
    uint16_t version;
    uint16_t file_count;
    uint32_t tree_offset;
    uint32_t data_offset;
    uint32_t dir_offset;
} HufHeader;

typedef struct {
    char     filename[13];  // 8.3 형식
    uint32_t orig_size;
    uint32_t comp_size;
    uint32_t offset;
} HufEntry;

// 허프만 디코딩 함수
int dehuff_file(const char *huf_path, const char *out_dir) {
    FILE *fp = fopen(huf_path, "rb");
    if (!fp) return -1;

    HufHeader hdr;
    fread(&hdr, sizeof(hdr), 1, fp);

    // TODO: 실제 포맷 분석 후 구현

    fclose(fp);
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "Usage: dehuff archive.huf [output_dir]\n");
        return 1;
    }

    const char *archive = argv[1];
    const char *outdir = argc > 2 ? argv[2] : ".";

    return dehuff_file(archive, outdir);
}
```

```python
# scripts/analyze-huf.py
# .HUF 파일 포맷 분석 스크립트

import sys
import struct

def analyze_huf(filepath):
    with open(filepath, 'rb') as f:
        data = f.read()

    print(f"File size: {len(data)} bytes")
    print(f"First 64 bytes (hex):")
    print(' '.join(f'{b:02x}' for b in data[:64]))
    print(f"First 64 bytes (ascii):")
    print(''.join(chr(b) if 32 <= b < 127 else '.' for b in data[:64]))

    # 패턴 검색
    # ...

if __name__ == '__main__':
    if len(sys.argv) < 2:
        print("Usage: analyze-huf.py <file.huf>")
        sys.exit(1)
    analyze_huf(sys.argv[1])
```

---

## 8. Phase 3: 타겟 라이브러리 재빌드

### 8.1 라이브러리 구조

```
lib/
├── include/              # 헤더 파일
│   ├── assert.h
│   ├── conio.h
│   ├── cpm.h
│   ├── ctype.h
│   ├── float.h
│   ├── limits.h
│   ├── math.h
│   ├── setjmp.h
│   ├── signal.h
│   ├── stat.h
│   ├── stdarg.h
│   ├── stddef.h
│   ├── stdio.h
│   ├── stdlib.h
│   ├── string.h
│   ├── sys.h
│   ├── time.h
│   └── unixio.h
├── runtime/
│   ├── cpm/              # CP/M 런타임
│   ├── gen/              # 일반 라이브러리
│   ├── stdio/            # stdio 구현
│   ├── float/            # 부동소수점
│   └── romstdio/         # ROM용 stdio
└── prebuilt/             # 원본 사전빌드 라이브러리 (참조용)
```

### 8.2 헤더 파일 처리

```bash
# scripts/prepare-headers.sh
#!/bin/bash

SRCDIR="diskA/HITECH"
DSTDIR="lib/include"

mkdir -p "$DSTDIR"

for header in "$SRCDIR"/*.H; do
    base=$(basename "$header" | tr '[:upper:]' '[:lower:]')

    # CRLF -> LF 변환
    dos2unix < "$header" > "$DSTDIR/$base"

    echo "Processed: $base"
done
```

### 8.3 CPM 런타임 빌드

#### lib/runtime/cpm/Makefile
```makefile
# CP/M Runtime Library Build

include ../../../config/paths.mk

VPATH = ../../../cpm

CC = $(ZC)
AS = $(ZAS)
LIBR = $(LIBR)

CFLAGS = -O -x -Uunix
ASFLAGS = -j

# C 소스
C_SRCS = abort.c chmod.c cleanup.c close.c convtime.c creat.c dup.c \
         fcbname.c getch.c getfcb.c intrpt.c isatty.c open.c read.c \
         rename.c seek.c signal.c srand1.c stat.c sys_err.c time.c \
         timezone.c unlink.c write.c

# 어셈블리 소스
AS_SRCS = bdos.as bdoshl.as bios.as csv.as exec.as execl.as exit.as \
          fakeclea.as fakecpcl.as getuid.as srand.as start1.as start2.as \
          zcrt.as zcrtcpm.as zcrti.as zdrtcpm.as zrrtcpm.as _exit.as

C_OBJS = $(C_SRCS:.c=.obj)
AS_OBJS = $(AS_SRCS:.as=.obj)
OBJS = $(C_OBJS) $(AS_OBJS)

LIBRARY = zlibcpm.lib
CRT_OBJS = zcrtcpm.obj zcrt.obj zcrti.obj zdrtcpm.obj zrrtcpm.obj

.PHONY: all clean install

all: $(LIBRARY) $(CRT_OBJS)

$(LIBRARY): $(filter-out $(CRT_OBJS),$(OBJS))
	$(LIBR) r $@ $^

%.obj: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

%.obj: %.as
	$(AS) $(ASFLAGS) -o$@ $<

clean:
	rm -f $(OBJS) $(LIBRARY)

install: all
	install -m 644 $(LIBRARY) $(DESTDIR)$(LIBDIR)/
	install -m 644 $(CRT_OBJS) $(DESTDIR)$(LIBDIR)/
```

### 8.4 일반 라이브러리 빌드

#### lib/runtime/gen/Makefile
```makefile
# General Library Build

include ../../../config/paths.mk

VPATH = ../../../gen

CC = $(ZC)
AS = $(ZAS)
LIBR = $(LIBR)

CFLAGS = -O -x -Uunix
ASFLAGS = -j

C_SRCS = atol.c blkcpy.c calloc.c ctype.c ctype_.c malloc.c memcmp.c \
         memcpy.c memset.c pnum.c qsort.c realloc.c sbrk.c strdup.c \
         strtok.c strtol.c

AS_SRCS = abs.as allsh.as alrsh.as asallsh.as asalrsh.as asar.as asdiv.as \
          asladd.as asland.as asll.as asllrsh.as aslmul.as aslor.as aslr.as \
          aslsub.as aslxor.as asmod.as asmul.as atoi.as bitfield.as blkclr.as \
          bmove.as brelop.as csv.as frelop.as getsp.as idiv.as imul.as \
          index.as inout.as iregset.as isalpha.as isdigit.as islower.as \
          isspace.as isupper.as ladd.as land.as ldiv.as linc.as llrsh.as \
          lmul.as longjmp.as lor.as lrelop.as lsub.as lxor.as max.as rcsv.as \
          rindex.as sbrk.as shar.as shll.as shlr.as strcat.as strchr.as \
          strcmp.as strcpy.as strlen.as strncat.as strncmp.as strncpy.as \
          strrchr.as swap.as tolower.as toupper.as wrelop.as xtoi.as

C_OBJS = $(C_SRCS:.c=.obj)
AS_OBJS = $(AS_SRCS:.as=.obj)
OBJS = $(C_OBJS) $(AS_OBJS)

LIBRARY = zlibc.lib

.PHONY: all clean

all: $(LIBRARY)

$(LIBRARY): $(OBJS)
	$(LIBR) r $@ $^

%.obj: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

%.obj: %.as
	$(AS) $(ASFLAGS) -o$@ $<

clean:
	rm -f $(OBJS) $(LIBRARY)
```

### 8.5 부동소수점 라이브러리 빌드

#### lib/runtime/float/Makefile
```makefile
# Floating Point Library Build

include ../../../config/paths.mk

VPATH = ../../../float

CC = $(ZC)
AS = $(ZAS)
LIBR = $(LIBR)

CFLAGS = -O -x -Uunix
ASFLAGS = -j

C_SRCS = acos.c asin.c atan.c atan2.c atof.c ceil.c cos.c cosh.c \
         doprnt.c doscan.c evalpoly.c exp.c fabs.c fbcd.c floor.c \
         fnum.c fprintf.c fscanf.c log.c modf.c pow.c printf.c scanf.c \
         sin.c sinh.c sprintf.c sqrt.c sscanf.c tan.c tanh.c vprintf.c \
         vscanf.c vsprintf.c vsscanf.c

AS_SRCS = asfloat.as finc.as float.as frexp.as frndint.as ftol.as ltof.as

C_OBJS = $(C_SRCS:.c=.obj)
AS_OBJS = $(AS_SRCS:.as=.obj)
OBJS = $(C_OBJS) $(AS_OBJS)

LIBRARY = zlibf.lib

.PHONY: all clean

all: $(LIBRARY)

$(LIBRARY): $(OBJS)
	$(LIBR) r $@ $^

%.obj: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

%.obj: %.as
	$(AS) $(ASFLAGS) -o$@ $<

clean:
	rm -f $(OBJS) $(LIBRARY)
```

### 8.6 STDIO 라이브러리 빌드

#### lib/runtime/stdio/Makefile
```makefile
# Standard I/O Library Build

include ../../../config/paths.mk

VPATH = ../../../stdio

CC = $(ZC)
AS = $(ZAS)
LIBR = $(LIBR)

CFLAGS = -O -x -Uunix
ASFLAGS = -j

C_SRCS = clearerr.c doprnt.c doscan.c fclose.c fdopen.c feof.c ferror.c \
         fflush.c fgetc.c fgets.c fileno.c fopen.c fprintf.c fputc.c \
         fputs.c fread.c freopen.c fscanf.c fseek.c ftell.c fwrite.c \
         getc.c getchar.c gets.c getw.c perror.c printf.c putc.c putchar.c \
         puts.c putw.c rewind.c scanf.c setbuf.c setvbuf.c sprintf.c \
         sscanf.c stderr.c stdin.c stdout.c tmpfile.c tmpnam.c ungetc.c \
         vfprintf.c vfscanf.c vprintf.c vscanf.c vsprintf.c vsscanf.c

C_OBJS = $(C_SRCS:.c=.obj)
OBJS = $(C_OBJS)

# 두 가지 버전: 전체 stdio와 간소화 버전
LIBRARY = zlibstdio.lib
LIBRARY_SMALL = zlibstds.lib

.PHONY: all clean

all: $(LIBRARY)

$(LIBRARY): $(OBJS)
	$(LIBR) r $@ $^

%.obj: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f $(OBJS) $(LIBRARY)
```

### 8.7 통합 런타임 빌드

#### lib/runtime/Makefile
```makefile
# Runtime Libraries - Master Makefile

include ../../config/paths.mk

SUBDIRS = gen cpm stdio float romstdio

.PHONY: all clean install $(SUBDIRS)

all: $(SUBDIRS)

$(SUBDIRS):
	$(MAKE) -C $@

# 의존성
cpm: gen
stdio: gen
float: gen stdio
romstdio: gen

clean:
	@for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir clean; \
	done

install: all
	install -d $(DESTDIR)$(LIBDIR)
	install -m 644 gen/zlibc.lib $(DESTDIR)$(LIBDIR)/
	install -m 644 cpm/zlibcpm.lib $(DESTDIR)$(LIBDIR)/
	install -m 644 cpm/zcrtcpm.obj $(DESTDIR)$(LIBDIR)/
	install -m 644 cpm/zcrt.obj $(DESTDIR)$(LIBDIR)/
	install -m 644 cpm/zcrti.obj $(DESTDIR)$(LIBDIR)/
	install -m 644 stdio/zlibstdio.lib $(DESTDIR)$(LIBDIR)/
	install -m 644 float/zlibf.lib $(DESTDIR)$(LIBDIR)/
```

---

## 9. Phase 4: 통합 및 패키징

### 9.1 환경 설정 스크립트

#### env/hitech-env.sh
```bash
#!/bin/bash
# HI-TECH Z80 C Compiler 환경 설정
# 사용법: source /usr/local/hitech/hitech-env.sh

export HITECH="${HITECH:-/usr/local/hitech}"
export HITBIN="$HITECH/bin"
export HITLIB="$HITECH/lib"
export HITINC="$HITECH/include"

# PATH에 추가 (중복 방지)
case ":$PATH:" in
    *":$HITBIN:"*) ;;
    *) export PATH="$HITBIN:$PATH" ;;
esac

# 에일리어스 (선택적)
alias zc='$HITBIN/zc'
alias zas='$HITBIN/zas'
alias zlink='$HITBIN/link'

echo "HI-TECH Z80 C Compiler v4.11 environment loaded."
echo "HITECH=$HITECH"
```

#### env/hitech-env.fish
```fish
# Fish shell용 환경 설정
set -gx HITECH /usr/local/hitech
set -gx HITBIN $HITECH/bin
set -gx HITLIB $HITECH/lib
set -gx HITINC $HITECH/include

fish_add_path $HITBIN

echo "HI-TECH Z80 C Compiler v4.11 environment loaded."
```

### 9.2 패키징 스크립트

#### scripts/package-tarball.sh
```bash
#!/bin/bash
# 소스/바이너리 타르볼 생성

set -e

VERSION="4.11-linux"
PKGNAME="hitech-z80-$VERSION"

# 빌드
make clean
make all

# 소스 타르볼
echo "Creating source tarball..."
git archive --prefix="$PKGNAME/" HEAD | gzip > "$PKGNAME-src.tar.gz"

# 바이너리 타르볼
echo "Creating binary tarball..."
STAGING=$(mktemp -d)
make DESTDIR="$STAGING" PREFIX="/usr/local/hitech" install

tar -czf "$PKGNAME-linux-x86_64.tar.gz" -C "$STAGING" usr/local/hitech

rm -rf "$STAGING"

echo "Done: $PKGNAME-src.tar.gz"
echo "Done: $PKGNAME-linux-x86_64.tar.gz"
```

#### scripts/package-deb.sh
```bash
#!/bin/bash
# Debian 패키지 생성

set -e

VERSION="4.11"
RELEASE="1"
PKGNAME="hitech-z80-c"
ARCH="amd64"

STAGING=$(mktemp -d)
PKGDIR="$STAGING/${PKGNAME}_${VERSION}-${RELEASE}_${ARCH}"

# 디렉토리 구조
mkdir -p "$PKGDIR/DEBIAN"
mkdir -p "$PKGDIR/usr/local/hitech"

# 빌드 및 설치
make DESTDIR="$PKGDIR" PREFIX="/usr/local/hitech" install

# 컨트롤 파일
cat > "$PKGDIR/DEBIAN/control" << EOF
Package: $PKGNAME
Version: $VERSION-$RELEASE
Section: devel
Priority: optional
Architecture: $ARCH
Depends: libc6 (>= 2.17)
Suggests: dosbox
Maintainer: Your Name <your@email.com>
Description: HI-TECH Z80 C Cross Compiler
 A C cross-compiler targeting the Z80 processor, originally
 developed by HI-TECH Software. This version has been ported
 to run natively on Linux x86_64.
EOF

# postinst 스크립트
cat > "$PKGDIR/DEBIAN/postinst" << 'EOF'
#!/bin/bash
echo "HI-TECH Z80 C Compiler installed to /usr/local/hitech"
echo "Run 'source /usr/local/hitech/hitech-env.sh' to set up your environment."
EOF
chmod 755 "$PKGDIR/DEBIAN/postinst"

# 패키지 빌드
dpkg-deb --build "$PKGDIR"

mv "$PKGDIR.deb" "${PKGNAME}_${VERSION}-${RELEASE}_${ARCH}.deb"
rm -rf "$STAGING"

echo "Created: ${PKGNAME}_${VERSION}-${RELEASE}_${ARCH}.deb"
```

### 9.3 Docker 이미지

#### Dockerfile
```dockerfile
# HI-TECH Z80 C Compiler Build Environment
FROM ubuntu:22.04

LABEL maintainer="your@email.com"
LABEL description="HI-TECH Z80 C Cross Compiler for Linux"

# 의존성 설치
RUN apt-get update && apt-get install -y \
    build-essential \
    git \
    dosbox \
    dos2unix \
    python3 \
    && rm -rf /var/lib/apt/lists/*

# 소스 복사
WORKDIR /src
COPY . .

# 빌드
RUN ./configure --prefix=/opt/hitech && make && make install

# 환경 설정
ENV HITECH=/opt/hitech
ENV PATH="/opt/hitech/bin:${PATH}"

# 작업 디렉토리
WORKDIR /work

# 기본 명령
CMD ["/bin/bash"]
```

#### docker-compose.yml
```yaml
version: '3'
services:
  hitech-z80:
    build: .
    volumes:
      - ./workspace:/work
    environment:
      - HITECH=/opt/hitech
```

---

## 10. Phase 5: 테스트 전략

### 10.1 테스트 디렉토리 구조

```
tests/
├── unit/
│   ├── test_zc.sh           # ZC 드라이버 테스트
│   ├── test_cpp.sh          # 전처리기 테스트
│   ├── test_zas.sh          # 어셈블러 테스트
│   ├── test_libr.sh         # 라이브러리 관리자 테스트
│   └── golden/              # 골든 파일 (예상 출력)
├── integration/
│   ├── compile/             # 컴파일 테스트
│   │   ├── hello.c
│   │   ├── stdio_test.c
│   │   └── float_test.c
│   ├── examples/            # 원본 예제 컴파일 테스트
│   └── cpm_run/             # CP/M 에뮬레이터 실행 테스트
├── regression/
│   ├── lib_symbols.sh       # 라이브러리 심볼 비교
│   └── expected/            # 예상 심볼 테이블
├── run_all.sh               # 전체 테스트 실행
└── Makefile
```

### 10.2 단위 테스트

#### tests/unit/test_zc.sh
```bash
#!/bin/bash
# ZC 드라이버 단위 테스트

set -e
source "$(dirname "$0")/../test_common.sh"

ZC="${HITBIN}/zc"

echo "=== ZC Driver Unit Tests ==="

# 테스트 1: 버전 출력
test_version() {
    echo -n "Test: Version output... "
    output=$("$ZC" -q 2>&1 || true)
    if echo "$output" | grep -q "HI-TECH C COMPILER"; then
        echo "PASS"
    else
        echo "FAIL"
        return 1
    fi
}

# 테스트 2: 도움말 (알 수 없는 옵션)
test_help() {
    echo -n "Test: Unknown option handling... "
    if "$ZC" --invalid-option 2>&1 | grep -q "Unknown flag"; then
        echo "PASS"
    else
        echo "FAIL"
        return 1
    fi
}

# 테스트 3: -CPM 옵션
test_cpm_option() {
    echo -n "Test: -CPM option... "
    # 임시 C 파일 생성
    echo 'int main() { return 0; }' > "$TMPDIR/test.c"

    if "$ZC" -CPM -C "$TMPDIR/test.c" 2>&1; then
        if [ -f "$TMPDIR/test.obj" ]; then
            echo "PASS"
            rm -f "$TMPDIR/test.obj"
        else
            echo "FAIL (no output)"
            return 1
        fi
    else
        echo "FAIL (compile error)"
        return 1
    fi
}

# 테스트 4: -S 옵션 (어셈블리 출력)
test_asm_output() {
    echo -n "Test: -S option (assembly output)... "
    echo 'int add(int a, int b) { return a + b; }' > "$TMPDIR/add.c"

    if "$ZC" -S "$TMPDIR/add.c" 2>&1; then
        if [ -f "$TMPDIR/add.as" ]; then
            echo "PASS"
            rm -f "$TMPDIR/add.as"
        else
            echo "FAIL (no .as output)"
            return 1
        fi
    else
        echo "FAIL"
        return 1
    fi
}

# 실행
run_tests test_version test_help test_cpm_option test_asm_output

report_results
```

#### tests/unit/test_zas.sh
```bash
#!/bin/bash
# Z80 어셈블러 단위 테스트

set -e
source "$(dirname "$0")/../test_common.sh"

ZAS="${HITBIN}/zas"

echo "=== ZAS Unit Tests ==="

# 테스트 1: 간단한 어셈블리
test_simple_asm() {
    echo -n "Test: Simple assembly... "

    cat > "$TMPDIR/simple.as" << 'EOF'
    psect   text
    global  _test

_test:
    ld      hl,0
    ret
EOF

    if "$ZAS" -o"$TMPDIR/simple.obj" "$TMPDIR/simple.as" 2>&1; then
        if [ -f "$TMPDIR/simple.obj" ]; then
            echo "PASS"
        else
            echo "FAIL (no output)"
            return 1
        fi
    else
        echo "FAIL"
        return 1
    fi
}

# 테스트 2: psect 지시어
test_psect() {
    echo -n "Test: psect directive... "

    cat > "$TMPDIR/psect.as" << 'EOF'
    psect   text
    psect   data
    psect   bss

    psect   text
_start:
    jp      _start

    psect   data
_data:
    defb    1,2,3

    psect   bss
_buffer:
    defs    16
EOF

    if "$ZAS" -o"$TMPDIR/psect.obj" "$TMPDIR/psect.as" 2>&1; then
        echo "PASS"
    else
        echo "FAIL"
        return 1
    fi
}

# 테스트 3: 매크로
test_macro() {
    echo -n "Test: Macro expansion... "

    cat > "$TMPDIR/macro.as" << 'EOF'
    psect   text

push_all macro
    push    af
    push    bc
    push    de
    push    hl
    endm

pop_all macro
    pop     hl
    pop     de
    pop     bc
    pop     af
    endm

_func:
    push_all
    ; do something
    pop_all
    ret
EOF

    if "$ZAS" -o"$TMPDIR/macro.obj" "$TMPDIR/macro.as" 2>&1; then
        echo "PASS"
    else
        echo "FAIL"
        return 1
    fi
}

run_tests test_simple_asm test_psect test_macro

report_results
```

### 10.3 통합 테스트

#### tests/integration/compile/hello.c
```c
/* Hello World 테스트 */
#include <stdio.h>

int main(void)
{
    printf("Hello, CP/M World!\n");
    return 0;
}
```

#### tests/integration/compile/math_test.c
```c
/* 수학 함수 테스트 */
#include <stdio.h>
#include <math.h>

int main(void)
{
    double x = 2.0;
    double y;

    y = sqrt(x);
    printf("sqrt(2) = %f\n", y);

    y = sin(3.14159 / 2);
    printf("sin(pi/2) = %f\n", y);

    return 0;
}
```

#### tests/integration/run_compile_tests.sh
```bash
#!/bin/bash
# 통합 컴파일 테스트

set -e
source "$(dirname "$0")/../test_common.sh"

echo "=== Integration Compile Tests ==="

TESTDIR="$(dirname "$0")/compile"
OUTDIR="$TMPDIR/compile_out"
mkdir -p "$OUTDIR"

for src in "$TESTDIR"/*.c; do
    name=$(basename "$src" .c)
    echo -n "Compiling $name.c... "

    if "$HITBIN/zc" -CPM -o"$OUTDIR/$name.com" "$src" 2>&1; then
        if [ -f "$OUTDIR/$name.com" ]; then
            echo "PASS"
        else
            echo "FAIL (no .com output)"
        fi
    else
        echo "FAIL"
    fi
done
```

### 10.4 CP/M 에뮬레이터 테스트

#### tests/integration/cpm_run/run_cpm_test.sh
```bash
#!/bin/bash
# CP/M에서 컴파일된 프로그램 실행 테스트

set -e
source "$(dirname "$0")/../../test_common.sh"

# ZXCC 또는 RunZ80 사용
if command -v zxcc &> /dev/null; then
    CPM_EMU="zxcc"
elif command -v runz80 &> /dev/null; then
    CPM_EMU="runz80"
else
    echo "No CP/M emulator found. Skipping runtime tests."
    exit 0
fi

echo "=== CP/M Runtime Tests (using $CPM_EMU) ==="

run_cpm_program() {
    local com_file="$1"
    local expected_output="$2"

    echo -n "Running $(basename "$com_file")... "

    output=$("$CPM_EMU" "$com_file" 2>&1 || true)

    if echo "$output" | grep -q "$expected_output"; then
        echo "PASS"
        return 0
    else
        echo "FAIL"
        echo "  Expected: $expected_output"
        echo "  Got: $output"
        return 1
    fi
}

# Hello World 테스트
if [ -f "$TMPDIR/compile_out/hello.com" ]; then
    run_cpm_program "$TMPDIR/compile_out/hello.com" "Hello"
fi

# 예제 프로그램 테스트
EXAMPLES_DIR="$(dirname "$0")/../../../diskB/EXAMPLES"

compile_and_run() {
    local src="$1"
    local expected="$2"
    local name=$(basename "$src" .C)
    name=$(echo "$name" | tr '[:upper:]' '[:lower:]')

    echo -n "Testing $name... "

    # 컴파일
    if ! "$HITBIN/zc" -CPM -o"$TMPDIR/$name.com" "$src" 2>/dev/null; then
        echo "FAIL (compile)"
        return 1
    fi

    # 실행
    output=$("$CPM_EMU" "$TMPDIR/$name.com" 2>&1 || true)

    if echo "$output" | grep -q "$expected"; then
        echo "PASS"
        return 0
    else
        echo "FAIL (runtime)"
        return 1
    fi
}

# ASCII.C 테스트 (ASCII 테이블 출력)
compile_and_run "$EXAMPLES_DIR/ASCII.C" "32"

report_results
```

### 10.5 회귀 테스트

#### tests/regression/lib_symbols.sh
```bash
#!/bin/bash
# 라이브러리 심볼 회귀 테스트
# 새로 빌드한 라이브러리가 원본과 동일한 심볼을 가지는지 확인

set -e
source "$(dirname "$0")/../test_common.sh"

echo "=== Library Symbol Regression Tests ==="

# 심볼 추출 함수 (libr 사용)
extract_symbols() {
    local lib="$1"
    "$HITBIN/libr" t "$lib" 2>/dev/null | sort
}

compare_libraries() {
    local new_lib="$1"
    local expected="$2"
    local name=$(basename "$new_lib")

    echo -n "Comparing $name... "

    new_symbols=$(extract_symbols "$new_lib")

    if [ -f "$expected" ]; then
        if diff -q <(echo "$new_symbols") "$expected" > /dev/null; then
            echo "PASS"
            return 0
        else
            echo "FAIL (symbol mismatch)"
            diff <(echo "$new_symbols") "$expected" || true
            return 1
        fi
    else
        echo "SKIP (no expected file)"
        # 최초 실행 시 expected 파일 생성
        echo "$new_symbols" > "$expected"
        return 0
    fi
}

EXPECTED_DIR="$(dirname "$0")/expected"
mkdir -p "$EXPECTED_DIR"

compare_libraries "$HITLIB/zlibc.lib" "$EXPECTED_DIR/zlibc.symbols"
compare_libraries "$HITLIB/zlibcpm.lib" "$EXPECTED_DIR/zlibcpm.symbols"
compare_libraries "$HITLIB/zlibf.lib" "$EXPECTED_DIR/zlibf.symbols"

report_results
```

### 10.6 테스트 공통 라이브러리

#### tests/test_common.sh
```bash
#!/bin/bash
# 테스트 공통 함수

# 색상 출력
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 환경 변수 기본값
export HITECH="${HITECH:-/usr/local/hitech}"
export HITBIN="${HITBIN:-$HITECH/bin}"
export HITLIB="${HITLIB:-$HITECH/lib}"
export TMPDIR="${TMPDIR:-/tmp}/hitech-test-$$"

mkdir -p "$TMPDIR"
trap "rm -rf $TMPDIR" EXIT

# 카운터
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_SKIPPED=0

# 테스트 실행 함수
run_tests() {
    for test_func in "$@"; do
        if $test_func; then
            ((TESTS_PASSED++))
        else
            ((TESTS_FAILED++))
        fi
    done
}

# 결과 보고
report_results() {
    echo ""
    echo "========================================"
    echo -e "Passed: ${GREEN}$TESTS_PASSED${NC}"
    echo -e "Failed: ${RED}$TESTS_FAILED${NC}"
    echo -e "Skipped: ${YELLOW}$TESTS_SKIPPED${NC}"
    echo "========================================"

    if [ $TESTS_FAILED -gt 0 ]; then
        exit 1
    fi
}

# 어설션 함수
assert_file_exists() {
    if [ -f "$1" ]; then
        return 0
    else
        echo "ASSERT FAILED: File not found: $1"
        return 1
    fi
}

assert_output_contains() {
    local output="$1"
    local expected="$2"

    if echo "$output" | grep -q "$expected"; then
        return 0
    else
        echo "ASSERT FAILED: Output does not contain '$expected'"
        echo "Output was: $output"
        return 1
    fi
}
```

### 10.7 테스트 Makefile

#### tests/Makefile
```makefile
# Test Suite Makefile

include ../config/paths.mk

.PHONY: all unit integration regression clean

all: unit integration regression

unit:
	@echo "Running unit tests..."
	./unit/test_zc.sh
	./unit/test_zas.sh
	./unit/test_cpp.sh
	./unit/test_libr.sh

integration:
	@echo "Running integration tests..."
	./integration/run_compile_tests.sh
	./integration/cpm_run/run_cpm_test.sh

regression:
	@echo "Running regression tests..."
	./regression/lib_symbols.sh

clean:
	rm -rf /tmp/hitech-test-*

# 빠른 테스트 (단위 테스트만)
quick: unit

# 전체 테스트
run: all
```

---

## 11. Phase 6: 릴리스 및 유지보수

### 11.1 버전 관리

#### CHANGELOG.md
```markdown
# Changelog

All notable changes to HI-TECH Z80 C Compiler Linux Port will be documented in this file.

## [4.11-linux-1.0.0] - YYYY-MM-DD

### Added
- Initial Linux x86_64 port
- Native zc compiler driver
- DOSBox wrappers for cpp, p1, cgen, optim, zas, link, objtohex, libr, cref
- Rebuilt runtime libraries (zlibc, zlibcpm, zlibf, zlibstdio)
- CP/M emulator integration testing

### Changed
- ZC.C converted from K&R to ANSI C
- Path handling for Unix filesystem
- Temporary file handling using mkstemp

### Fixed
- Deprecated function warnings (gets, mktemp)
- DOS-specific API calls removed

### Known Issues
- DOSBox wrappers are slower than native execution
- Some floating-point precision differences may exist
```

### 11.2 CI/CD 설정

#### .github/workflows/build.yml
```yaml
name: Build and Test

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main ]

jobs:
  build:
    runs-on: ubuntu-22.04

    steps:
    - uses: actions/checkout@v3
      with:
        submodules: recursive

    - name: Install dependencies
      run: |
        sudo apt-get update
        sudo apt-get install -y build-essential dosbox dos2unix

    - name: Configure
      run: ./configure --prefix=/opt/hitech

    - name: Build
      run: make

    - name: Run unit tests
      run: make -C tests unit

    - name: Install
      run: sudo make install

    - name: Run integration tests
      run: |
        source /opt/hitech/hitech-env.sh
        make -C tests integration

  package:
    needs: build
    runs-on: ubuntu-22.04
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'

    steps:
    - uses: actions/checkout@v3

    - name: Build package
      run: |
        ./configure
        make
        ./scripts/package-tarball.sh

    - name: Upload artifacts
      uses: actions/upload-artifact@v3
      with:
        name: hitech-z80-linux
        path: hitech-z80-*.tar.gz
```

### 11.3 문서화

#### docs/PORTING_NOTES.md
```markdown
# Porting Notes

## Overview

This document describes the changes made to port HI-TECH Z80 C Compiler v4.11 from MS-DOS to Linux.

## Source Code Changes

### ZC.C (Compiler Driver)

| Original | Modified | Reason |
|----------|----------|--------|
| K&R function definitions | ANSI prototypes | Modern compiler compatibility |
| `gets()` | `fgets()` | Security (buffer overflow) |
| `mktemp()` | `mkstemp()` | Security (race condition) |
| `spawnv()` | `fork()/execv()` | POSIX compatibility |
| `_getargs()` | Removed | DOS-specific interactive prompt |
| Backslash paths | Forward slash | Unix path convention |

### Path Handling

- Default installation: `/usr/local/hitech/`
- Environment variable: `HITECH` (replaces drive letters)
- Search order: `$HITBIN`, `$HITECH/bin`, hardcoded default

### Temporary Files

- Location: `$TMPDIR` or `/tmp`
- Naming: `hitech-XXXXXX` pattern with `mkstemp()`
- Cleanup: Automatic on exit via `atexit()` handler

## Binary Compatibility

### Object File Format

The `.OBJ` file format remains unchanged. Objects created on DOS can be linked on Linux and vice versa.

### Library Format

`.LIB` archives use the same format. Libraries can be shared between platforms.

### Executable Output

- `.COM` files: Binary identical to DOS-built versions
- `.HEX` files: Identical Intel HEX format

## Known Differences

1. **Line endings**: Source files normalized to LF (Unix). Original CRLF files work but may show warnings.

2. **Case sensitivity**: File names are case-sensitive on Linux. Headers are lowercase.

3. **Path length**: Linux allows longer paths than DOS 8.3 format.

4. **Floating-point**: Minor precision differences due to host FPU differences (within tolerance).
```

### 11.4 기여 가이드라인

#### CONTRIBUTING.md
```markdown
# Contributing to HI-TECH Z80 C Linux Port

## Getting Started

1. Fork the repository
2. Clone your fork: `git clone https://github.com/YOUR_USER/HI-TECH-Z80-C-Cross-Compiler.git`
3. Create a branch: `git checkout -b feature/your-feature`
4. Make changes
5. Run tests: `make check`
6. Submit a pull request

## Code Style

- Use ANSI C (C99 or later)
- Indent with tabs, width 8
- Line length: 80 characters preferred, 120 max
- Function names: lowercase with underscores
- Constants: UPPERCASE

## Commit Messages

Format:
```
component: Short description (50 chars max)

Longer description if needed. Wrap at 72 characters.

- Bullet points are okay
- Explain what and why, not how

Fixes #123
```

## Testing

All changes must pass:
- Unit tests: `make -C tests unit`
- Integration tests: `make -C tests integration`
- Regression tests: `make -C tests regression`

Add new tests for new features.

## License

By contributing, you agree that your contributions will be licensed under the same license as the project.
```

---

## 12. 디렉토리 구조 설계

### 12.1 최종 프로젝트 구조

```
HI-TECH-Z80-C-Cross-Compiler/
├── .github/
│   └── workflows/
│       └── build.yml
├── config/
│   ├── paths.mk
│   └── config.h
├── diskA/                      # 원본 (변경 없음)
├── diskB/                      # 원본 (변경 없음)
├── docs/
│   ├── spec-notes.md
│   ├── PORTING_NOTES.md
│   └── API.md
├── env/
│   ├── hitech-env.sh
│   └── hitech-env.fish
├── external/
│   └── hitech-v309/            # 서브모듈
├── lib/
│   ├── include/                # 정규화된 헤더
│   ├── runtime/
│   │   ├── cpm/
│   │   ├── gen/
│   │   ├── stdio/
│   │   ├── float/
│   │   └── romstdio/
│   └── prebuilt/               # 원본 라이브러리 참조용
├── manuals/                    # 원본 (변경 없음)
├── scripts/
│   ├── analyze-huf.py
│   ├── normalize-eol.sh
│   ├── package-deb.sh
│   ├── package-tarball.sh
│   └── verify-archive.sh
├── src/
│   └── host-tools/
│       ├── zc/
│       │   ├── Makefile
│       │   ├── zc.c
│       │   ├── hitech.h
│       │   ├── version.h
│       │   └── compat/
│       ├── cpp/
│       ├── p1/
│       ├── cgen/
│       ├── optim/
│       ├── zas/
│       ├── link/
│       ├── objtohex/
│       ├── libr/
│       ├── cref/
│       └── utils/
│           ├── dehuff/
│           ├── enhuff/
│           └── packup/
├── tests/
│   ├── unit/
│   ├── integration/
│   ├── regression/
│   ├── test_common.sh
│   ├── Makefile
│   └── run_all.sh
├── wrappers/
│   ├── dosbox-common.sh
│   ├── cpp.sh
│   ├── p1.sh
│   ├── cgen.sh
│   ├── optim.sh
│   ├── zas.sh
│   ├── link.sh
│   ├── objtohex.sh
│   ├── libr.sh
│   ├── cref.sh
│   └── Makefile
├── z80/                        # 원본 ZC.C
├── cpm/                        # 원본 소스
├── gen/                        # 원본 소스
├── stdio/                      # 원본 소스
├── float/                      # 원본 소스
├── romstdio/                   # 원본 소스
├── .editorconfig
├── .gitattributes
├── .gitignore
├── CHANGELOG.md
├── configure
├── CONTRIBUTING.md
├── Dockerfile
├── docker-compose.yml
├── LICENSE
├── Makefile
├── PLAN_PORTING.md
├── PLAN_PORTING_DETAILED.md
└── README.md
```

### 12.2 설치 후 구조

```
/usr/local/hitech/
├── bin/
│   ├── zc                      # 컴파일러 드라이버 (네이티브)
│   ├── cpp                     # C 전처리기 (래퍼 또는 네이티브)
│   ├── p1                      # 파서 (래퍼 또는 네이티브)
│   ├── cgen                    # 코드 생성기 (래퍼 또는 네이티브)
│   ├── optim                   # 옵티마이저 (래퍼 또는 네이티브)
│   ├── zas                     # 어셈블러 (래퍼 또는 네이티브)
│   ├── link                    # 링커 (래퍼 또는 네이티브)
│   ├── objtohex                # OBJ→HEX 변환기 (래퍼 또는 네이티브)
│   ├── libr                    # 라이브러리 관리자 (래퍼 또는 네이티브)
│   └── cref                    # 교차 참조 (래퍼 또는 네이티브)
├── lib/
│   ├── zlibc.lib               # 일반 C 라이브러리
│   ├── zlibcpm.lib             # CP/M 전용 라이브러리
│   ├── zlibf.lib               # 부동소수점 라이브러리
│   ├── zlibstdio.lib           # stdio 라이브러리
│   ├── zcrtcpm.obj             # CP/M 스타트업 코드
│   ├── zcrt.obj                # ROM 스타트업 코드
│   └── zcrti.obj               # 초기화 코드
├── include/
│   ├── assert.h
│   ├── conio.h
│   ├── cpm.h
│   ├── ctype.h
│   ├── float.h
│   ├── limits.h
│   ├── math.h
│   ├── setjmp.h
│   ├── signal.h
│   ├── stat.h
│   ├── stdarg.h
│   ├── stddef.h
│   ├── stdio.h
│   ├── stdlib.h
│   ├── string.h
│   ├── sys.h
│   ├── time.h
│   └── unixio.h
├── share/
│   └── doc/
│       └── hitech-z80/
│           ├── PORTING_NOTES.md
│           ├── CHANGELOG.md
│           └── LICENSE
├── dos/                        # DOSBox용 원본 DOS 파일 (래퍼 사용 시)
│   ├── CPP.EXE
│   ├── P1.EXE
│   ├── CGEN.EXE
│   ├── OPTIM.EXE
│   ├── ZAS.EXE
│   ├── LINK.EXE
│   ├── OBJTOHEX.EXE
│   ├── LIBR.EXE
│   └── CREF.EXE
├── etc/
│   └── dosbox.conf             # DOSBox 설정
└── hitech-env.sh               # 환경 설정 스크립트
```

---

## 13. 위험 요소 및 대응 방안

### 13.1 위험 매트릭스

| ID | 위험 요소 | 가능성 | 영향 | 위험도 | 대응 방안 |
|----|----------|--------|------|--------|----------|
| R1 | 핵심 도구 소스 없음 | 높음 | 치명적 | 높음 | DOSBox 래퍼로 부트스트랩, v3.09 소스 활용, 점진적 네이티브 전환 |
| R2 | v3.09/v4.11 비호환성 | 중간 | 높음 | 중간 | 상세 비교 분석, 차이점 문서화, 양방향 테스트 |
| R3 | 어셈블러 구문 불일치 | 중간 | 높음 | 중간 | 종합 회귀 테스트, 파서 조정, 문서화 |
| R4 | 레거시 C 컴파일 실패 | 중간 | 중간 | 중간 | ANSI C 변환, -Wall -Werror 활성화, 호환성 레이어 |
| R5 | COM 파일 동작 오류 | 낮음 | 높음 | 중간 | CP/M 에뮬레이터 테스트, DOS 참조 비교 |
| R6 | 라이선스 불확실성 | 낮음 | 높음 | 중간 | Microchip 라이선스 준수, 법적 검토, 명확한 문서화 |
| R7 | 커뮤니티 관심 부족 | 중간 | 낮음 | 낮음 | 명확한 문서, 쉬운 설치, 활성 유지보수 |

### 13.2 상세 대응 계획

#### R1: 핵심 도구 소스 없음

**상황**: cpp, p1, cgen, optim, zas, link, objtohex, libr, cref의 소스 코드가 없음

**대응 단계**:
1. **즉시**: DOSBox 래퍼 구현으로 기능 확보
2. **단기**: v3.09 소스 분석 및 호환성 평가
3. **중기**: v3.09 기반 네이티브 빌드 시도
4. **장기**: 필요시 clean-room 재구현

**검증 방법**:
- 원본 DOS 도구와 출력 비교
- 전체 라이브러리 재빌드 성공
- 예제 프로그램 CP/M 실행 성공

#### R2: v3.09/v4.11 비호환성

**상황**: v3.09 소스로 빌드한 도구가 v4.11과 호환되지 않을 수 있음

**대응 단계**:
1. 상세 기능 비교표 작성
2. 테스트 케이스로 차이점 검출
3. 패치 또는 설정으로 호환성 확보
4. 불가피한 차이점은 문서화

**검증 방법**:
- 동일 소스로 양쪽 빌드 후 바이너리 비교
- 라이브러리 심볼 비교
- CP/M 실행 결과 비교

---

## 14. 참고 자료

### 14.1 관련 프로젝트
- [HI-TECH Z80 C v3.09](https://github.com/agn453/HI-TECH-Z80-C) - 오픈 소스 버전
- [ZXCC](https://github.com/agn453/ZXCC) - CP/M 에뮬레이터
- [cpmtools](http://www.moria.de/~michael/cpmtools/) - CP/M 디스크 도구

### 14.2 문서
- Hi-Tech-Z80-V411.pdf - 공식 컴파일러 매뉴얼
- Z80DOC.pdf - Z80 명령어 참조

### 14.3 Z80 참조
- [Z80 CPU User Manual](http://www.zilog.com/docs/z80/um0080.pdf)
- [Z80 Instruction Set](https://clrhome.org/table/)

### 14.4 빌드 도구
- [GNU Make](https://www.gnu.org/software/make/)
- [DOSBox](https://www.dosbox.com/)
- [dosemu2](https://github.com/dosemu2/dosemu2)

---

## 부록 A: 체크리스트

### Phase 0 체크리스트
- [ ] SHA-256 체크섬 검증
- [ ] 아카이브 내용 비교
- [ ] docs/spec-notes.md 작성
- [ ] 줄바꿈 정규화 완료
- [ ] .editorconfig 설정

### Phase 1 체크리스트
- [ ] 디렉토리 구조 생성
- [ ] config/paths.mk 작성
- [ ] config/config.h 템플릿 작성
- [ ] configure 스크립트 작성
- [ ] 루트 Makefile 작성

### Phase 2 체크리스트
- [ ] ZC.C ANSI 변환
- [ ] ZC.C 경로 처리 수정
- [ ] ZC.C 임시 파일 처리 수정
- [ ] DOSBox 래퍼 구현 (cpp, p1, cgen, optim, zas, link, objtohex, libr, cref)
- [ ] 래퍼 테스트

### Phase 3 체크리스트
- [ ] 헤더 파일 정규화 및 복사
- [ ] cpm/ 빌드 성공
- [ ] gen/ 빌드 성공
- [ ] stdio/ 빌드 성공
- [ ] float/ 빌드 성공
- [ ] 라이브러리 생성 확인

### Phase 4 체크리스트
- [ ] hitech-env.sh 작성
- [ ] make install 동작
- [ ] 타르볼 패키징
- [ ] Debian 패키지 (선택)
- [ ] Docker 이미지 (선택)

### Phase 5 체크리스트
- [ ] 단위 테스트 통과
- [ ] 통합 테스트 통과
- [ ] CP/M 실행 테스트 통과
- [ ] 회귀 테스트 통과

### Phase 6 체크리스트
- [ ] CHANGELOG.md 작성
- [ ] PORTING_NOTES.md 작성
- [ ] CONTRIBUTING.md 작성
- [ ] CI 설정 완료
- [ ] 최초 릴리스 태그

---

*문서 버전: 1.0*
*최종 업데이트: 2025-01-04*
