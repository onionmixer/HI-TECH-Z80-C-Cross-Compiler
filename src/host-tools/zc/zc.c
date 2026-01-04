/*
 * HI-TECH Z80 C Compiler Driver
 * Linux Port
 *
 * Original: Copyright (C) 1984-1988 HI-TECH SOFTWARE
 * Linux Port: 2025
 *
 * This is the compiler driver that orchestrates the compilation pipeline:
 * cpp -> p1 -> cgen -> optim -> zas -> link -> objtohex
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <stdarg.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <sys/stat.h>
#include <errno.h>

#include "config.h"

/* ===========================================================================
 * Constants
 * =========================================================================== */

#define VERSION     "4.11-linux"
#define MAXLIST     60      /* max arg list */
#define BIGLIST     120     /* room for much more */

#define LIBSUFF     ".lib"  /* library suffix */
#define OBJSUFF     ".obj"  /* object suffix */

/* ===========================================================================
 * Type Definitions
 * =========================================================================== */

typedef unsigned char uchar;
typedef int BOOL;

#define TRUE    1
#define FALSE   0

/* ===========================================================================
 * Global Variables
 * =========================================================================== */

static char keep;           /* retain .obj files, don't link */
static char keepas;         /* retain .as files, don't assemble */
static char verbose;        /* verbose - echo all commands */
static char optimize;       /* invoke optimizer */
static char xref;           /* generate cross reference listing */
static char profile;        /* execution profiling */
static char cpm;            /* produce CP/M com file */
static char avocet;         /* produce avocet assembler code */
static char symdb;          /* symbolic debugging */
static char nolocal;        /* strip local symbols */
static char quiet;          /* quiet mode */

static char *iuds[MAXLIST];     /* -[IUD] args to preprocessor */
static char *objs[MAXLIST];     /* .obj files and others for linker */
static char *flgs[BIGLIST];     /* flags etc for linker */
static char *libs[MAXLIST];     /* .lib files for linker */
static char *c_as[MAXLIST];     /* .c files to compile or .as to assemble */

static uchar iud_idx;       /* index into iuds[] */
static uchar obj_idx;       /* index into objs[] */
static uchar flg_idx;       /* index into flgs[] */
static uchar lib_idx;       /* index into libs[] */
static uchar c_as_idx;      /* index into c_as[] */

static unsigned code_adr;   /* start of rom */
static unsigned ram_adr;    /* start of ram */
static unsigned ram_size;   /* size of ram */

static char *warn_lev;      /* warning level */
static short nfiles;        /* number of source or object files seen */
static char *outfile;       /* output file name */
static short nerrs;         /* errors from passes */
static char *xrname;        /* cross reference name */

/* Tool paths - will be set in init_paths() */
static char *hitech_dir;
static char *bin_dir;
static char *lib_dir;
static char *inc_dir;
static char *tmp_dir;

static char *linker;
static char *objto;
static char *cgen_path;
static char *optim_path;
static char *cpp_path;
static char *assem;
static char *libpath;
static char *pass1;
static char *strtoff;
static char *cref_path;
static char *romstrtoff;

/* Temp files */
static char *tmpf1;
static char *tmpf2;
static char *tmpf3;
static char *l_dot_obj;
static char *crtmp;

static char *cppdef[] = { "-DHI_TECH_C", "-Dz80" };
static char *cpppath;

static char tmpbuf[256];
static char single[64];

/* ===========================================================================
 * Function Prototypes
 * =========================================================================== */

static void init_paths(void);
static void cleanup(void);
static void error(const char *fmt, ...);
static void print(const char *s);
static void rm(const char *file);
static char *xalloc(size_t size);
static char *path_join(const char *dir, const char *file);
static char *make_temp(const char *prefix);
static void setout(const char *s);
static void addobj(const char *s);
static void addlib(const char *s);
static void doit(void);
static void compile(char *s);
static void assemble(char *s);
static BOOL doexec(const char *name, char **vec);
static void show_usage(void);

/* ===========================================================================
 * Path Initialization
 * =========================================================================== */

static void init_paths(void)
{
    char *env;

    /* Get HITECH directory from environment or use default */
    env = getenv(ENV_HITECH);
    if (env && *env) {
        hitech_dir = xalloc(strlen(env) + 1);
        strcpy(hitech_dir, env);
    } else {
        hitech_dir = xalloc(strlen(HITECH_PREFIX) + 1);
        strcpy(hitech_dir, HITECH_PREFIX);
    }

    /* Derive other directories */
    bin_dir = path_join(hitech_dir, "bin");
    lib_dir = path_join(hitech_dir, "lib");
    inc_dir = path_join(hitech_dir, "include");

    /* Temp directory */
    env = getenv(ENV_TMPDIR);
    if (env && *env) {
        tmp_dir = xalloc(strlen(env) + 1);
        strcpy(tmp_dir, env);
    } else {
        tmp_dir = xalloc(strlen(DEFAULT_TMPDIR) + 1);
        strcpy(tmp_dir, DEFAULT_TMPDIR);
    }

    /* Tool paths */
    linker = path_join(bin_dir, "link");
    objto = path_join(bin_dir, "objtohex");
    cgen_path = path_join(bin_dir, "cgen");
    optim_path = path_join(bin_dir, "optim");
    cpp_path = path_join(bin_dir, "cpp");
    assem = path_join(bin_dir, "zas");
    pass1 = path_join(bin_dir, "p1");
    cref_path = path_join(bin_dir, "cref");

    /* Library paths */
    libpath = path_join(lib_dir, "zlib");
    strtoff = path_join(lib_dir, "zcrtcpm.obj");
    romstrtoff = path_join(lib_dir, "zcrt.obj");

    /* Include path for cpp */
    cpppath = xalloc(strlen(inc_dir) + 3);
    strcpy(cpppath, "-I");
    strcat(cpppath, inc_dir);

    /* Create temp files */
    tmpf1 = make_temp("zc1");
    tmpf2 = make_temp("zc2");
    tmpf3 = make_temp("zc3");
    l_dot_obj = make_temp("l");
    crtmp = make_temp("crf");
}

static void cleanup(void)
{
    /* Remove temp files */
    if (tmpf1) unlink(tmpf1);
    if (tmpf2) unlink(tmpf2);
    if (tmpf3) unlink(tmpf3);
    if (l_dot_obj) unlink(l_dot_obj);
    if (crtmp) unlink(crtmp);
}

/* ===========================================================================
 * Utility Functions
 * =========================================================================== */

static void error(const char *fmt, ...)
{
    va_list ap;
    fprintf(stderr, "zc: error: ");
    va_start(ap, fmt);
    vfprintf(stderr, fmt, ap);
    va_end(ap);
    fprintf(stderr, "\n");
    cleanup();
    exit(1);
}

static void print(const char *s)
{
    fprintf(stderr, "%s\n", s);
}

static void rm(const char *file)
{
    if (verbose) {
        fprintf(stderr, "rm %s\n", file);
    }
    unlink(file);
}

static char *xalloc(size_t size)
{
    char *p = malloc(size);
    if (!p) {
        error("Out of memory");
    }
    return p;
}

static char *path_join(const char *dir, const char *file)
{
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

static char *make_temp(const char *prefix)
{
    char *path = xalloc(strlen(tmp_dir) + strlen(prefix) + 16);
    sprintf(path, "%s/%s_XXXXXX", tmp_dir, prefix);

    int fd = mkstemp(path);
    if (fd < 0) {
        error("Cannot create temp file: %s", strerror(errno));
    }
    close(fd);
    return path;
}

/* ===========================================================================
 * Output File Handling
 * =========================================================================== */

static void setout(const char *s)
{
    char *cp, *xp;
    size_t len = strlen(s);

    cp = xalloc(len + 8);  /* room for extension */
    strcpy(cp, s);

    /* Find extension */
    xp = strrchr(cp, '.');
    if (xp) {
        *xp = '\0';
    }

    /* Add appropriate extension */
    if (cpm) {
        strcat(cp, ".com");
    } else {
        strcat(cp, ".hex");
    }

    outfile = cp;
}

static void addobj(const char *s)
{
    char *cp;

    if (!outfile) {
        setout(s);
    }

    cp = xalloc(strlen(s) + 1);
    strcpy(cp, s);
    objs[obj_idx++] = cp;
}

static void addlib(const char *s)
{
    char *cp;
    size_t len;

    len = strlen(libpath) + strlen(s) + strlen(LIBSUFF) + 1;
    cp = xalloc(len);
    strcpy(cp, libpath);
    strcat(cp, s);
    strcat(cp, LIBSUFF);
    libs[lib_idx++] = cp;
}

/* ===========================================================================
 * Process Execution
 * =========================================================================== */

static BOOL doexec(const char *name, char **vec)
{
    pid_t pid;
    int status;
    char **pvec;

    if (verbose) {
        fprintf(stderr, "%s", name);
        for (pvec = vec; *pvec; pvec++) {
            fprintf(stderr, " %s", *pvec);
        }
        fprintf(stderr, "\n");
    }

    pid = fork();
    if (pid == 0) {
        /* Child process */
        execv(name, vec);
        perror(name);
        _exit(127);
    } else if (pid < 0) {
        perror("fork");
        error("Failed to execute %s", name);
    }

    /* Parent - wait for child */
    while (waitpid(pid, &status, 0) < 0) {
        if (errno != EINTR) {
            perror("waitpid");
            break;
        }
    }

    if (WIFEXITED(status)) {
        int ret = WEXITSTATUS(status);
        if (ret != 0) {
            nerrs++;
            return FALSE;
        }
        return TRUE;
    }

    nerrs++;
    return FALSE;
}

/* ===========================================================================
 * Compilation Pipeline
 * =========================================================================== */

static void assemble(char *s)
{
    char *vec[16];
    char buf[256];
    char *cp;
    int i;

    if (c_as_idx > 1) {
        print(s);
    }

    i = 0;
    if (optimize) {
        vec[i++] = "-j";
    }
    if (nolocal) {
        vec[i++] = "-x";
    }

    /* Get base name */
    cp = strrchr(s, PATH_SEPARATOR);
    if (cp) {
        cp++;
    } else {
        cp = s;
    }

    sprintf(buf, "-O%.*s.obj", (int)(strrchr(cp, '.') - cp), cp);
    vec[i++] = buf;
    vec[i++] = s;
    vec[i] = NULL;

    doexec(assem, vec);
}

static void compile(char *s)
{
    char *cp;
    char *vec[MAXLIST];
    int i, j;
    char cbuf[256];
    char asbuf[256];
    char objbuf[256];

    if (c_as_idx > 1) {
        print(s);
    }

    /* CPP phase */
    for (j = 0; j < iud_idx; j++) {
        vec[j] = iuds[j];
    }
    vec[j++] = s;
    vec[j++] = tmpf1;
    vec[j] = NULL;

    if (!doexec(cpp_path, vec)) {
        return;
    }

    /* Get base name for output files */
    cp = strrchr(s, PATH_SEPARATOR);
    if (cp) {
        cp++;
    } else {
        cp = s;
    }
    {
        char *dot = strrchr(cp, '.');
        size_t len = dot ? (size_t)(dot - cp) : strlen(cp);
        strncpy(cbuf, cp, len);
        cbuf[len] = '\0';
    }

    /* P1 phase */
    i = 0;
    vec[i++] = "-QP,port";  /* for port variables */
    if (warn_lev) {
        vec[i++] = warn_lev;
    }
    if (keepas) {
        vec[i++] = "-S";
    }
    if (xref) {
        char xbuf[256];
        sprintf(xbuf, "-c%s", crtmp);
        vec[i++] = strdup(xbuf);
    }
    vec[i++] = tmpf1;
    vec[i++] = tmpf2;
    vec[i++] = tmpf3;
    vec[i] = NULL;

    if (!doexec(pass1, vec)) {
        return;
    }

    /* CGEN phase */
    i = 0;
    if (warn_lev) {
        vec[i++] = warn_lev;
    }
    if (avocet) {
        vec[i++] = "-M2";
    }
    if (symdb) {
        vec[i++] = "-D";
    }
    vec[i++] = tmpf2;

    if (keepas && (!optimize || symdb)) {
        sprintf(asbuf, "%s.as", cbuf);
        vec[i++] = asbuf;
    } else {
        vec[i++] = tmpf1;
    }
    vec[i] = NULL;

    if (!doexec(cgen_path, vec)) {
        return;
    }

    if (keepas && (!optimize || symdb)) {
        return;
    }

    /* OPTIM phase (optional) */
    cp = tmpf1;
    if (optimize && !symdb) {
        i = 0;
        vec[i++] = tmpf1;

        if (keepas) {
            sprintf(asbuf, "%s.as", cbuf);
            vec[i++] = asbuf;
        } else {
            vec[i++] = tmpf2;
        }
        vec[i] = NULL;

        if (!doexec(optim_path, vec)) {
            return;
        }

        if (keepas) {
            return;
        }
        cp = tmpf2;
    }

    /* ZAS phase */
    i = 0;
    if (nolocal) {
        vec[i++] = "-x";
    }
    if (optimize) {
        vec[i++] = "-j";
    }
    vec[i++] = "-n";

    sprintf(objbuf, "-o%s.obj", cbuf);
    vec[i++] = objbuf;
    vec[i++] = cp;
    vec[i] = NULL;

    doexec(assem, vec);
}

static void doit(void)
{
    int i;
    char psbuf[128];

    if (symdb && optimize) {
        fprintf(stderr, "Warning: -g used with -O: partial optimization only\n");
    }

    if (xref) {
        int fd = open(crtmp, O_CREAT | O_TRUNC | O_WRONLY, 0600);
        if (fd >= 0) close(fd);
    }

    /* Add include path to preprocessor args */
    iuds[iud_idx++] = cpppath;

    /* Compile/assemble all source files */
    for (i = 0; i < c_as_idx; i++) {
        char *cp = strrchr(c_as[i], '.');

        if (cp && strcmp(cp, ".c") == 0) {
            compile(c_as[i]);
        } else if (keepas) {
            fprintf(stderr, "-S option used: %s ignored\n", c_as[i]);
        } else {
            assemble(c_as[i]);
        }
    }

    rm(tmpf1);
    rm(tmpf2);
    rm(tmpf3);

    /* Link phase */
    if (!(keep || nerrs)) {
        if (cpm) {
            sprintf(psbuf, "-ptext=0,data,bss");
        } else {
            if (code_adr == 0 && ram_adr == 0) {
                fprintf(stderr, "\nWarning: No memory addresses specified.\n");
                fprintf(stderr, "Use -Arom,ram,size option (e.g., -A8000,6000,2000)\n");
                fprintf(stderr, "Using defaults: -A0,8000,800\n");
                code_adr = 0;
                ram_adr = 0x8000;
                ram_size = 0x800;
            }
            if (ram_size == 0) {
                ram_size = 0x800;
            }
            sprintf(psbuf, "-ptext=0%xh,data,bss=0%xh,stack=0%xh",
                    code_adr, ram_adr, ram_adr + ram_size);
        }

        flgs[flg_idx++] = psbuf;

        {
            char obuf[64];
            sprintf(obuf, "-o%s", l_dot_obj);
            flgs[flg_idx++] = strdup(obuf);
        }

        for (i = 0; i < obj_idx; i++) {
            flgs[flg_idx++] = objs[i];
        }

        addlib("c");  /* standard C library */

        for (i = 0; i < lib_idx; i++) {
            flgs[flg_idx++] = libs[i];
        }

        flgs[flg_idx] = NULL;

        if (doexec(linker, flgs)) {
            char *vec[8];
            int vi = 0;
            char *cp;

            /* OBJTOHEX phase */
            if (cpm || ((cp = strrchr(outfile, '.')) &&
                       (strcmp(cp, ".bin") == 0 || strcmp(cp, ".BIN") == 0))) {
                vec[vi++] = "-B";
                vec[vi++] = "-F";
            }

            vec[vi++] = l_dot_obj;
            vec[vi++] = outfile;
            vec[vi] = NULL;

            doexec(objto, vec);

            if (c_as_idx == 1 && nfiles == 1) {
                rm(single);
            }
        }

        rm(l_dot_obj);
    }

    /* Cross reference */
    if (xref && xrname) {
        char *vec[8];
        char hbuf[256];
        char *cp;

        vec[0] = xrname;

        sprintf(hbuf, "-h%s", outfile);
        if ((cp = strrchr(hbuf, '.'))) {
            strcpy(cp, ".crf");
        } else {
            strcat(hbuf, ".crf");
        }
        vec[1] = hbuf;
        vec[2] = crtmp;
        vec[3] = NULL;

        doexec(cref_path, vec);
        rm(crtmp);
    } else if (xref) {
        fprintf(stderr, "Cross reference info left in %s\n", crtmp);
    }
}

/* ===========================================================================
 * Usage
 * =========================================================================== */

static void show_usage(void)
{
    fprintf(stderr, "Usage: zc [options] files...\n");
    fprintf(stderr, "\n");
    fprintf(stderr, "Options:\n");
    fprintf(stderr, "  -q          Quiet mode (no banner)\n");
    fprintf(stderr, "  -v          Verbose mode\n");
    fprintf(stderr, "  -O          Enable optimizer\n");
    fprintf(stderr, "  -C          Compile only, produce .obj files\n");
    fprintf(stderr, "  -S          Produce assembly output (.as)\n");
    fprintf(stderr, "  -CPM        Generate CP/M COM file\n");
    fprintf(stderr, "  -Arom,ram,size  Memory addresses (hex)\n");
    fprintf(stderr, "  -Dname      Define preprocessor macro\n");
    fprintf(stderr, "  -Uname      Undefine preprocessor macro\n");
    fprintf(stderr, "  -Ipath      Add include path\n");
    fprintf(stderr, "  -Lname      Link library\n");
    fprintf(stderr, "  -Ofile      Output file name\n");
    fprintf(stderr, "  -W[n]       Warning level\n");
    fprintf(stderr, "  -M          Generate map file\n");
    fprintf(stderr, "  -X          Strip local symbols\n");
    fprintf(stderr, "  -G          Symbolic debugging\n");
    fprintf(stderr, "\n");
    exit(1);
}

/* ===========================================================================
 * Main
 * =========================================================================== */

int main(int argc, char **argv)
{
    char *cp, *xp;
    int i;

    /* Initialize paths */
    init_paths();

    /* Register cleanup */
    atexit(cleanup);

    /* Check for quiet mode first */
    if (argc > 1 && strcmp(argv[1], "-q") == 0) {
        quiet = 1;
        argv++;
        argc--;
    }

    /* Print banner */
    if (!quiet) {
        fprintf(stderr, "HI-TECH C COMPILER (Z80) V%s\n", VERSION);
        fprintf(stderr, "Copyright (C) 1984-1989 HI-TECH SOFTWARE\n");
        fprintf(stderr, "Linux port - 2025\n");
    }

    if (argc == 1) {
        show_usage();
    }

    /* Initialize default startup code */
    objs[0] = romstrtoff;
    obj_idx = 1;
    flgs[0] = "-z";  /* remove unused functions */
    flg_idx = 1;

    /* Default preprocessor definitions */
    for (i = 0; i < (int)(sizeof(cppdef)/sizeof(cppdef[0])); i++) {
        iuds[i] = cppdef[i];
    }
    iud_idx = i;

    /* Parse arguments */
    while (*++argv) {
        if (argv[0][0] == '-') {
            char opt = argv[0][1];

            if (islower(opt)) {
                opt = toupper(opt);
            }

            switch (opt) {
            case 'A':
                if (sscanf(argv[0]+2, "%x,%x,%x",
                          &code_adr, &ram_adr, &ram_size) < 3) {
                    error("Malformed -A option (use -Arom,ram,size)");
                }
                break;

            case 'V':
                verbose = 1;
                break;

            case 'T':
                avocet = 1;
                break;

            case 'S':
                keepas = 1;
                /* fall through */

            case 'C':
                if (strcmp(argv[0], "-Cpm") == 0 ||
                    strcmp(argv[0], "-CPM") == 0) {
                    cpm = 1;
                    break;
                }
                if (argv[0][2] == 'r' || argv[0][2] == 'R') {
                    xref = 1;
                    if (argv[0][3]) {
                        xrname = &argv[0][1];
                        xrname[0] = '-';
                        xrname[1] = 'o';
                    } else {
                        xrname = NULL;
                    }
                } else {
                    keep = 1;
                }
                break;

            case 'O':
                if (argv[0][2]) {
                    setout(argv[0]+2);
                } else {
                    optimize = 1;
                }
                break;

            case 'I':
            case 'U':
            case 'D':
                iuds[iud_idx++] = argv[0];
                break;

            case 'L':
                addlib(&argv[0][2]);
                break;

            case 'F':
                argv[0][1] = 'D';
                flgs[flg_idx++] = argv[0];
                break;

            case 'G':
                symdb = 1;
                argv[0][1] = 'H';
                /* fall through */

            case 'H':
                flgs[flg_idx++] = argv[0];
                break;

            case 'P':
                profile = 1;
                break;

            case 'W':
                warn_lev = argv[0];
                break;

            case 'X':
                nolocal = 1;
                /* fall through */

            case 'M':
                flgs[flg_idx++] = argv[0];
                break;

            case 'Q':
                /* Already handled */
                break;

            default:
                fprintf(stderr, "Unknown flag %s\n", argv[0]);
                exit(1);
            }
            continue;
        }

        /* Input file */
        nfiles++;
        cp = strrchr(argv[0], '.');

        if (cp && (strcmp(cp, ".c") == 0 || strcmp(cp, ".as") == 0 ||
                   strcmp(cp, ".C") == 0 || strcmp(cp, ".AS") == 0)) {
            c_as[c_as_idx++] = argv[0];

            /* Get base name for object file */
            xp = strrchr(argv[0], PATH_SEPARATOR);
            if (xp) {
                xp++;
            } else {
                xp = argv[0];
            }

            *cp = '\0';
            sprintf(tmpbuf, "%s.obj", xp);
            addobj(tmpbuf);
            strcpy(single, tmpbuf);
            *cp = '.';
        } else {
            addobj(argv[0]);
        }
    }

    /* Switch to CP/M startup if needed */
    if (cpm) {
        objs[0] = strtoff;
        iuds[iud_idx++] = "-DCPM";
        iuds[iud_idx++] = "-D_HOSTED";
    }

    /* Do the work */
    doit();

    return nerrs != 0;
}
