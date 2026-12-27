---
name: code-owner-lookup
description: Use before you open any source file of this repository, to find which module owns a behavior and to read only the part you need. Maps a word or a path to its code map line (docs/codemap.md, docs/codemap/) and the file's //! header.
---
# Find the code owner, read ranges only

1. Find the owner module. By word, or by path of a changed file:
   ```
   tools/codemap-owner.py "filter"                       # codemap lines that contain the word
   tools/codemap-owner.py crates/al-vm/src/interp.rs --header 30   # owner line and the //! header
   ```
   Or `grep -rn -i "<word>" docs/codemap.md docs/codemap/`. Call chains of the main flows: `grep -n -A12 "<flow>" docs/flows.md`.
2. Read the file's `//!` header (it says what the file owns and which corpus case pins it): `sed -n 1,40p <file>`.
3. Find the function: `grep -n "fn <name>" <file>`, then `sed -n 'A,Bp' <file>` around it.

Do not read a whole file over about 300 lines and do not walk the directory tree. A path with no codemap entry:
read the `mod.rs` or `lib.rs` header of its directory. One behavior has one owner: change the owner, do not add a
second copy of the rule elsewhere (`CLAUDE.md`, "Priorities").
