# HI-TECH Z80 C Compiler 사용법 (Linux)

이 문서는 Linux에서 HI-TECH Z80 C Cross Compiler v4.11을 사용하는 방법을 설명합니다.

## 목차

1. [설치](#설치)
2. [환경 설정](#환경-설정)
3. [기본 사용법](#기본-사용법)
4. [컴파일 예제](#컴파일-예제)
5. [컴파일 옵션](#컴파일-옵션)
6. [라이브러리 사용](#라이브러리-사용)
7. [CP/M 프로그램 실행](#cpm-프로그램-실행)
8. [문제 해결](#문제-해결)

---

## 설치

### 필수 요구사항

```bash
# Ubuntu/Debian
sudo apt update
sudo apt install build-essential dosbox

# Fedora
sudo dnf install gcc make dosbox

# Arch Linux
sudo pacman -S base-devel dosbox
```

### 빌드 및 설치

```bash
# 소스 디렉토리로 이동
cd HI-TECH-Z80-C-Cross-Compiler

# 설정 (기본 경로: /usr/local/hitech)
./configure

# 또는 사용자 지정 경로
./configure --prefix=$HOME/hitech

# 빌드
make

# 테스트 (선택사항)
make check

# 설치
sudo make install
```

---

## 환경 설정

### 방법 1: 환경 스크립트 사용 (권장)

```bash
# 설치된 환경 스크립트 실행
source /usr/local/hitech/hitech-env.sh

# 또는 .bashrc에 추가
echo 'source /usr/local/hitech/hitech-env.sh' >> ~/.bashrc
```

### 방법 2: 수동 설정

```bash
export HITECH=/usr/local/hitech
export HITECH_DOS=$HITECH/dos
export PATH=$HITECH/bin:$PATH
```

### 설치 확인

```bash
# DOSBox 확인
which dosbox

# 컴파일러 도구 확인
which cpp
which zas
which link
```

---

## 기본 사용법

### Hello World 예제

```c
/* hello.c */
#include <stdio.h>

int main(void) {
    printf("Hello, CP/M World!\n");
    return 0;
}
```

### 단계별 컴파일

HI-TECH C는 여러 단계를 거쳐 컴파일됩니다:

```bash
# 1. 전처리 (Preprocessing)
cpp hello.c hello.i

# 2. 구문 분석 (Parsing)
p1 hello.i hello.p1

# 3. 코드 생성 (Code Generation)
cgen hello.p1 hello.as

# 4. 최적화 (Optimization)
optim hello.as hello.opt

# 5. 어셈블리 (Assembly)
zas hello.opt -ohello.obj

# 6. 링크 (Linking)
link -Z -Ptext=0,data,bss -ohello.lnk ZCRTCPM.OBJ hello.obj ZLIBC.LIB

# 7. COM 파일 생성
objtohex -R -B100H hello.lnk hello.com
```

### 한 번에 컴파일 (스크립트 사용)

편의를 위해 컴파일 스크립트를 만들 수 있습니다:

```bash
#!/bin/bash
# compile.sh - CP/M COM 파일 컴파일 스크립트

NAME="${1%.c}"
LIBDIR="${HITECH_DOS:-/usr/local/hitech/dos}"

cpp "$NAME.c" "$NAME.i" && \
p1 "$NAME.i" "$NAME.p1" && \
cgen "$NAME.p1" "$NAME.as" && \
optim "$NAME.as" "$NAME.opt" && \
zas "$NAME.opt" -o"$NAME.obj" && \
link -Z -Ptext=0,data,bss -o"$NAME.lnk" \
    "$LIBDIR/ZCRTCPM.OBJ" "$NAME.obj" "$LIBDIR/ZLIBC.LIB" && \
objtohex -R -B100H "$NAME.lnk" "$NAME.com" && \
echo "Created: $NAME.com" && \
rm -f "$NAME.i" "$NAME.p1" "$NAME.as" "$NAME.opt" "$NAME.obj" "$NAME.lnk"
```

사용법:
```bash
chmod +x compile.sh
./compile.sh hello.c
```

---

## 컴파일 예제

### 예제 1: 간단한 계산기

```c
/* calc.c */
#include <stdio.h>

int add(int a, int b) {
    return a + b;
}

int multiply(int a, int b) {
    return a * b;
}

int main(void) {
    int x = 10, y = 5;

    printf("x = %d, y = %d\n", x, y);
    printf("x + y = %d\n", add(x, y));
    printf("x * y = %d\n", multiply(x, y));

    return 0;
}
```

### 예제 2: 부동 소수점 사용

부동 소수점을 사용하려면 `ZLIBF.LIB`를 링크해야 합니다:

```c
/* float_example.c */
#include <stdio.h>
#include <math.h>

int main(void) {
    double x = 3.14159;
    double y = sin(x);

    printf("sin(%.5f) = %.5f\n", x, y);

    return 0;
}
```

컴파일 (부동 소수점 라이브러리 포함):
```bash
# ... 전처리부터 어셈블리까지 동일 ...

# 링크 시 ZLIBF.LIB를 ZLIBC.LIB 앞에 추가
link -Z -Ptext=0,data,bss -ofloat_example.lnk \
    ZCRTCPM.OBJ float_example.obj ZLIBF.LIB ZLIBC.LIB

objtohex -R -B100H float_example.lnk float_example.com
```

### 예제 3: 여러 소스 파일

```c
/* main.c */
extern int helper_add(int a, int b);
extern int helper_mul(int a, int b);

int main(void) {
    int result = helper_add(10, helper_mul(3, 4));
    return result;
}
```

```c
/* helper.c */
int helper_add(int a, int b) {
    return a + b;
}

int helper_mul(int a, int b) {
    return a * b;
}
```

컴파일:
```bash
# 각 파일 개별 컴파일
cpp main.c main.i && p1 main.i main.p1 && cgen main.p1 main.as && \
optim main.as main.opt && zas main.opt -omain.obj

cpp helper.c helper.i && p1 helper.i helper.p1 && cgen helper.p1 helper.as && \
optim helper.as helper.opt && zas helper.opt -ohelper.obj

# 함께 링크
link -Z -Ptext=0,data,bss -oprogram.lnk \
    ZCRTCPM.OBJ main.obj helper.obj ZLIBC.LIB

objtohex -R -B100H program.lnk program.com
```

---

## 컴파일 옵션

### 전처리기 (cpp) 옵션

| 옵션 | 설명 |
|------|------|
| `-I<path>` | 헤더 파일 검색 경로 추가 |
| `-D<name>` | 매크로 정의 |
| `-D<name>=<value>` | 값이 있는 매크로 정의 |

예:
```bash
cpp -I./include -DDEBUG -DVERSION=100 source.c source.i
```

### 어셈블러 (zas) 옵션

| 옵션 | 설명 |
|------|------|
| `-o<file>` | 출력 파일 지정 |
| `-l` | 리스팅 파일 생성 |

### 링커 (link) 옵션

| 옵션 | 설명 |
|------|------|
| `-o<file>` | 출력 파일 지정 |
| `-Z` | Z80 모드 |
| `-P<spec>` | 섹션 배치 지정 |
| `-M` | 맵 파일 생성 |

예:
```bash
# 맵 파일 생성
link -Z -M -Ptext=0,data,bss -oprogram.lnk ZCRTCPM.OBJ program.obj ZLIBC.LIB
```

### objtohex 옵션

| 옵션 | 설명 |
|------|------|
| `-R` | Raw 바이너리 출력 (COM 파일용) |
| `-B<addr>` | 베이스 주소 지정 (CP/M은 100H) |

---

## 라이브러리 사용

### 표준 라이브러리

| 라이브러리 | 설명 | 링크 순서 |
|-----------|------|----------|
| `ZCRTCPM.OBJ` | CP/M 런타임 시작 코드 | 항상 첫 번째 |
| `ZLIBC.LIB` | 표준 C 라이브러리 | 마지막 |
| `ZLIBF.LIB` | 부동 소수점 라이브러리 | ZLIBC.LIB 앞 |
| `ZLIBIO.LIB` | 표준 I/O 라이브러리 | ZLIBC.LIB 앞 |

### 라이브러리 링크 순서

**중요**: 라이브러리 순서가 중요합니다!

```bash
# 올바른 순서 (부동 소수점 사용 시)
link -Z -Ptext=0,data,bss -o output.lnk \
    ZCRTCPM.OBJ your_code.obj ZLIBF.LIB ZLIBC.LIB

# 잘못된 순서 - 심볼 해결 오류 발생
link -Z -Ptext=0,data,bss -o output.lnk \
    ZCRTCPM.OBJ your_code.obj ZLIBC.LIB ZLIBF.LIB  # 오류!
```

### 사용자 라이브러리 생성

```bash
# 객체 파일 생성
zas module1.as -omodule1.obj
zas module2.as -omodule2.obj

# 라이브러리 생성
libr r mylib.lib module1.obj module2.obj

# 라이브러리 내용 확인
libr l mylib.lib
```

---

## CP/M 프로그램 실행

### zxcc 에뮬레이터 사용 (권장)

```bash
# 설치
sudo apt install zxcc

# 실행
zxcc hello
```

### 다른 CP/M 에뮬레이터

- **RunCPM**: https://github.com/MockbaTheBorg/RunCPM
- **z80pack**: https://github.com/udo-munk/z80pack
- **YAZE-AG**: https://github.com/AberShee);

### 실제 CP/M 하드웨어

생성된 `.com` 파일을 CP/M 시스템으로 전송하여 실행할 수 있습니다:
- RC2014
- SC126
- Z80-MBC2
- 기타 Z80 기반 컴퓨터

---

## 문제 해결

### 일반적인 오류

#### "DOSBox not found"
```bash
# DOSBox 설치
sudo apt install dosbox
```

#### "HITECH_DOS not set"
```bash
# 환경 변수 설정
export HITECH_DOS=/usr/local/hitech/dos
```

#### 링크 오류: "undefined symbol"
- 라이브러리 순서 확인 (ZLIBF.LIB는 ZLIBC.LIB 앞에)
- 필요한 라이브러리가 모두 포함되었는지 확인

#### 컴파일된 COM 파일이 비어있음
- 링크 단계에서 오류 확인
- ZCRTCPM.OBJ가 링크에 포함되었는지 확인

### 디버깅 팁

```bash
# 상세 출력 활성화
export WRAPPER_VERBOSE=1

# 중간 파일 확인
ls -la *.i *.p1 *.as *.opt *.obj *.lnk

# 링크 맵 파일 생성
link -Z -M -Ptext=0,data,bss -o output.lnk ...
```

### 파일 크기 제한

- CP/M COM 파일 최대 크기: 약 60KB (TPA 영역)
- 소스 파일 이름: 8.3 형식 권장 (DOS 호환성)

---

## 참고 자료

- [HI-TECH Z80 C Compiler Manual](manuals/Hi-Tech-Z80-V411.pdf)
- [Z80 CPU Documentation](manuals/Z80DOC.pdf)
- [CP/M Operating System Manual](http://www.cpm.z80.de/)

---

## 빠른 참조

### 최소 컴파일 명령어

```bash
# 전체 파이프라인
cpp hello.c hello.i && \
p1 hello.i hello.p1 && \
cgen hello.p1 hello.as && \
optim hello.as hello.opt && \
zas hello.opt -ohello.obj && \
link -Z -Ptext=0,data,bss -ohello.lnk ZCRTCPM.OBJ hello.obj ZLIBC.LIB && \
objtohex -R -B100H hello.lnk hello.com
```

### 환경 변수

| 변수 | 설명 | 기본값 |
|------|------|--------|
| `HITECH` | 설치 경로 | `/usr/local/hitech` |
| `HITECH_DOS` | DOS 도구 경로 | `$HITECH/dos` |
| `WRAPPER_VERBOSE` | 상세 출력 | (미설정) |
