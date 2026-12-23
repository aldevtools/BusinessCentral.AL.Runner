//! A source path as a compiled package stores it: the compiler percent-encodes the entry name. BC orders the files of
//! an app by this text (assumption `table-extension-key-order`). Entry point: `package_entry_path`.

/// Percent-encodes, as UTF-8 bytes, every non-ASCII character and space `#` `%` `^` `` ` `` `{` `}`; `/` and every
/// other character stay. Read from the entry names of packages that the compiler wrote.
pub(super) fn package_entry_path(path: &str) -> String {
    let mut out = String::with_capacity(path.len());
    let mut buf = [0u8; 4];
    for c in path.chars() {
        if c.is_ascii() && !" #%^`{}".contains(c) {
            out.push(c);
        } else {
            for b in c.encode_utf8(&mut buf).bytes() {
                out.push_str(&format!("%{b:02X}"));
            }
        }
    }
    out
}
