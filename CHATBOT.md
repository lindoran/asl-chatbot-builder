# ASL Chatbot Bundle

This bundle contains the ASL macroassembler toolset built for Linux x86-64,
processor include files under `include/asl`, and the upstream license. The
source revision, platform, test policy, and packaged binaries are recorded in
`MANIFEST.json`.

## Included binaries

- `bin/asl`: assemble source code
- `bin/plist`: list generated code files
- `bin/alink`: linker companion for relocatable object files
- `bin/pbind`: recombine generated output files
- `bin/p2hex`: convert code files to HEX formats
- `bin/p2bin`: convert code files to binary images

The companion `asl-manual.zip` contains the generated English and German manuals
in PDF, HTML, and plain-text formats.

## Assemble a source file

Run the assembler from the bundle directory:

```sh
./bin/asl -i include/asl path/to/source.asm
```

ASL supports many processor families. Use the processor directive and
assembler options required by the input source. Run tools with `-help` or
`-version` for their command-line interface.
