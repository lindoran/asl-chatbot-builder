#!/usr/bin/env bash
set -euo pipefail

REPOSITORY=${ASL_REPOSITORY:-https://github.com/Macroassembler-AS/asl-releases.git}
REF=${ASL_REF:-upstream}
OUTPUT_DIR=${OUTPUT_DIR:-"$(pwd)/dist"}

if [[ "$(uname -s)" != Linux || "$(uname -m)" != x86_64 ]]; then
    printf 'This project builds Linux x86-64 bundles only.\n' >&2
    exit 1
fi

for tool in git make cc zip pdflatex makeindex dvips; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        printf 'Required tool not found: %s\n' "$tool" >&2
        exit 1
    fi
done

if [[ ! "$REF" =~ ^[A-Za-z0-9._/-]+$ ]]; then
    printf 'ASL_REF may contain only letters, digits, dot, underscore, slash, and hyphen.\n' >&2
    exit 1
fi

PROJECT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT
SOURCE_DIR="$WORK_DIR/asl"
BUNDLE_DIR="$WORK_DIR/asl-linux-x86_64"
ZIP_PATH="$OUTPUT_DIR/asl-linux-x86_64.zip"

mkdir -p "$OUTPUT_DIR"
# main contains repository tools and build configuration.
git clone --quiet --depth 1 --branch main "$REPOSITORY" "$SOURCE_DIR"
cp "$SOURCE_DIR/Makefile.def" "$WORK_DIR/Makefile.def"
# upstream contains the buildable ASL source release.
git -C "$SOURCE_DIR" fetch --quiet --depth 1 origin "$REF"
git -C "$SOURCE_DIR" checkout --quiet --detach FETCH_HEAD
SOURCE_COMMIT=$(git -C "$SOURCE_DIR" rev-parse HEAD)

if [[ ! -f "$SOURCE_DIR/Makefile.def" ]]; then
    cp "$WORK_DIR/Makefile.def" "$SOURCE_DIR/Makefile.def"
fi
make -C "$SOURCE_DIR" binaries
make -C "$SOURCE_DIR" docs

mkdir -p "$BUNDLE_DIR/bin"
cat > "$WORK_DIR/print-binaries.mk" <<'EOF'
print-binaries:
	@printf '%s\n' $(ALLTARGETS)
EOF

ASL_BINARIES=()
while IFS= read -r binary; do
    if [[ -f "$SOURCE_DIR/$binary" && -x "$SOURCE_DIR/$binary" ]]; then
        cp "$SOURCE_DIR/$binary" "$BUNDLE_DIR/bin/$binary"
        ASL_BINARIES+=("$binary")
    fi
done < <(make -C "$SOURCE_DIR" -f Makefile -f "$WORK_DIR/print-binaries.mk" --silent print-binaries)

if [[ ${#ASL_BINARIES[@]} -eq 0 ]]; then
    printf 'No built runtime binaries were found in ALLTARGETS.\n' >&2
    exit 1
fi

mkdir -p "$BUNDLE_DIR/include/asl"
cp -R "$SOURCE_DIR/include/." "$BUNDLE_DIR/include/asl/"
cp "$SOURCE_DIR/COPYING" "$BUNDLE_DIR/COPYING"
cp "$PROJECT_DIR/CHATBOT.md" "$BUNDLE_DIR/CHATBOT.md"

cat > "$BUNDLE_DIR/MANIFEST.json" <<EOF
{
  "name": "ASL Macroassembler",
  "source_repository": "$REPOSITORY",
  "source_ref": "$REF",
  "source_commit": "$SOURCE_COMMIT",
  "platform": "linux-x86_64",
  "entrypoint": "bin/asl",
  "binaries": [
$(for binary in "${ASL_BINARIES[@]}"; do printf '    "bin/%s",\n' "$binary"; done | sed '$ s/,$//')
  ],
  "include_directory": "include/asl",
  "test_suite": "not-run"
}
EOF

rm -f "$ZIP_PATH"
(cd "$BUNDLE_DIR" && zip -qr "$ZIP_PATH" .)
printf 'Created %s\n' "$ZIP_PATH"

MANUAL_BUNDLE_DIR="$WORK_DIR/asl-manual"
MANUAL_ZIP_PATH="$OUTPUT_DIR/asl-manual.zip"
mkdir -p "$MANUAL_BUNDLE_DIR"

for language in EN DE COM; do
    source_docs="$SOURCE_DIR/doc_$language"
    if [[ -d "$source_docs" ]]; then
        mkdir -p "$MANUAL_BUNDLE_DIR/doc_$language"
        cp -R "$source_docs/." "$MANUAL_BUNDLE_DIR/doc_$language/"
    fi
done
cp "$SOURCE_DIR/COPYING" "$MANUAL_BUNDLE_DIR/COPYING"

for required_manual in \
    "$MANUAL_BUNDLE_DIR/doc_EN/as.pdf" \
    "$MANUAL_BUNDLE_DIR/doc_EN/as.doc" \
    "$MANUAL_BUNDLE_DIR/doc_EN/as.html" \
    "$MANUAL_BUNDLE_DIR/doc_DE/as.pdf" \
    "$MANUAL_BUNDLE_DIR/doc_DE/as.doc" \
    "$MANUAL_BUNDLE_DIR/doc_DE/as.html"; do
    if [[ ! -f "$required_manual" ]]; then
        printf 'Expected generated manual not found: %s\n' "$required_manual" >&2
        exit 1
    fi
done

cat > "$MANUAL_BUNDLE_DIR/MANIFEST.json" <<EOF
{
  "name": "ASL Macroassembler Manual",
  "source_repository": "$REPOSITORY",
  "source_ref": "$REF",
  "source_commit": "$SOURCE_COMMIT",
  "formats": ["pdf", "html", "plain-text"],
  "languages": ["English", "German"],
  "test_suite": "not-run"
}
EOF

rm -f "$MANUAL_ZIP_PATH"
(cd "$MANUAL_BUNDLE_DIR" && zip -qr "$MANUAL_ZIP_PATH" .)
printf 'Created %s\n' "$MANUAL_ZIP_PATH"
