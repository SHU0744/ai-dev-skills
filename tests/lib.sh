# Shared helpers for the test scripts. Works on macOS (BSD) and Linux (GNU).

# In-place sed that works with both GNU and BSD sed
sedi() {
  if sed --version >/dev/null 2>&1; then sed -i "$@"; else sed -i '' "$@"; fi
}

# Content hash of a file (no md5/md5sum differences)
filehash() { git hash-object "$1"; }

export -f sedi filehash
