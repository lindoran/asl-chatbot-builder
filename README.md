# ASL Chatbot Bundle Builder

This standalone project creates a Linux x86-64 ASL bundle in `dist/` without
running ASL's upstream test suite.

It uses `main` for the repository's build configuration and fetches buildable
ASL source from `upstream`. The repository's upstream test suite is not invoked.

## Requirements

- Linux x86-64
- Git, GNU Make, a C compiler, `zip`, LaTeX (`pdflatex`), `makeindex`, and `dvips`
- Network access to GitHub

## Build

```sh
./build.sh
```

The outputs are:

- `dist/asl-linux-x86_64.zip`: every executable found in ASL's `ALLTARGETS` list,
  processor includes, license, usage notes, and source manifest.
- `dist/asl-manual.zip`: generated English and German manuals in PDF, HTML, and
  plain-text formats, plus the license and manual manifest.

Optional overrides:

```sh
ASL_REF=upstream ASL_REPOSITORY=https://github.com/Macroassembler-AS/asl-releases.git \
OUTPUT_DIR=/tmp/asl-output ./build.sh
```
