# Contributing to HI-TECH Z80 C Compiler Linux Port

Thank you for your interest in contributing to this project!

## Getting Started

1. Fork the repository
2. Clone your fork locally
3. Run `./configure && make` to build
4. Run `make test-all` to verify everything works

## Development Setup

### Prerequisites

- Linux (x86_64 recommended)
- GCC or Clang
- GNU Make
- DOSBox
- Bash 4.0+

### Optional

- `zxcc` - For CP/M emulator tests
- `shellcheck` - For linting shell scripts

## Code Style

### C Code

- Use ANSI C (C89/C90) for maximum portability
- 4-space indentation (no tabs)
- Opening braces on same line
- Maximum line length: 100 characters

```c
int function_name(int arg1, int arg2) {
    if (condition) {
        do_something();
    } else {
        do_other();
    }
    return result;
}
```

### Shell Scripts

- Use `#!/bin/bash` shebang
- Quote all variable expansions: `"$variable"`
- Use `$()` instead of backticks for command substitution
- Add comments for non-obvious logic

```bash
#!/bin/bash
# Description of what the script does

VARIABLE="value"

if [ -f "$VARIABLE" ]; then
    process_file "$VARIABLE"
fi
```

### Commit Messages

- Use present tense: "Add feature" not "Added feature"
- First line: 50 characters or less, capitalized
- Blank line after first line if body needed
- Body: wrap at 72 characters

```
Add DOS 8.3 filename handling to cpp wrapper

The wrapper now properly truncates long filenames to 8.3 format
before passing them to DOSBox. This fixes compilation failures
when source files have names longer than 8 characters.
```

## Testing

### Running Tests

```bash
# Basic tests
make check

# All tests
make test-all

# Specific test suites
make test-pipeline
make test-unit
make test-golden
make test-regression
make test-cpm
```

### Adding Tests

1. Unit tests go in `tests/unit/`
2. Integration tests go in `tests/integration/`
3. Golden files go in `tests/golden/files/`

Test scripts should:
- Be executable (`chmod +x`)
- Use LF line endings (not CRLF)
- Return 0 on success, non-zero on failure
- Output clear pass/fail messages

## Pull Request Process

1. Create a feature branch from `master`
2. Make your changes
3. Run `make test-all` and ensure all tests pass
4. Update documentation if needed
5. Submit a pull request

### PR Checklist

- [ ] Code follows the style guidelines
- [ ] Tests added for new functionality
- [ ] All tests pass
- [ ] Documentation updated
- [ ] CHANGELOG.md updated (for significant changes)

## Areas for Contribution

### High Priority

1. **Native Tool Ports**: Help port core tools (cpp, p1, cgen, optim, zas, link) to native Linux
2. **Performance**: Reduce DOSBox overhead
3. **Testing**: Add more test cases

### Medium Priority

1. **Documentation**: Improve user guides and API docs
2. **Compatibility**: Test on other platforms (macOS, ARM Linux)
3. **Error Messages**: Improve error handling and messages

### Low Priority

1. **Code Cleanup**: Refactor legacy code
2. **Build System**: Improve build performance
3. **Packaging**: Create distribution packages (deb, rpm)

## Licensing

- All contributions must be compatible with the existing license
- The original HI-TECH code is under Microchip license
- New code should use a compatible open-source license

## Questions?

Open an issue for:
- Bug reports
- Feature requests
- Questions about the codebase

## Code of Conduct

- Be respectful and inclusive
- Focus on constructive feedback
- Help newcomers learn
