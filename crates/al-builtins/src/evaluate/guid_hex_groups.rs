//! `Evaluate` into a Guid local or `var` parameter of the hex-group text .NET's `Guid.ToString("X")` writes,
//! `{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}` (corpus PR 1863,
//! format-evaluate/EvaluateGuidHexGroups.al:54-146, assumption `evaluate-guid-hex-groups`, al-runner issue 10049).
//!
//! Entry points: `read`, `NUMBERS`. It answers only the measured accepted shapes; every other text returns `None` and keeps
//! the readers of `evaluate.rs`, which reject it as BC does for the measured rejected shapes.

/// The format numbers the hex-group text was measured with, corpus PR 1863: none (0), 0, 1, 2 and 10
/// (format-evaluate/EvaluateGuidHexGroupsBlanks.al:120-127), 9 (EvaluateGuidHexGroups.al:69-70, EvaluateGuidHexGroupsBlanks.al:129).
pub(super) const NUMBERS: [i64; 5] = [0, 1, 2, 9, 10];

/// The Guid a hex-group text gives, for the shapes BC accepted in the probe: `{`, three groups, `,{`, eight bytes, `}}`, each
/// part prefixed `0x` or `0X` (mixed: `mixed 0x 0X`), hex digits in either case (`lower digits`). A blank anywhere is dropped
/// (EvaluateGuidHexGroupsBlanks.al:56-85: around the text, after either brace, before and after a comma, two blanks,
/// before and between the closing braces, inside a part and after `0x`), and so is a tab right after a comma (:96).
/// The first group has 1 to 8 digits (`short first group`; 9 is rejected: `long first group`), or 9 of which the first is
/// `0` (:102); the second and the third 1 to 4, or 5 of which the first is dropped (`long second group`: `0x18D4A` reads
/// `8D4A`; :99-100), or 6 that start with `00` (:98, :101); each byte 1 or 2 (`short byte digits`; 3 is rejected:
/// `long byte`), or 3 that start with `0` (:103). A short part is zero-padded. Another whitespace character, a tab
/// elsewhere and every other length are not measured and give `None`.
pub(super) fn read(text: &str) -> Option<[u8; 16]> {
    let mut compact = String::with_capacity(text.len());
    let mut previous = None;
    for c in text.chars() {
        match c {
            ' ' => {}
            '\t' if previous == Some(',') => {}
            c if c.is_whitespace() => return None,
            c => compact.push(c),
        }
        previous = Some(c);
    }
    let inner = compact.strip_prefix('{')?.strip_suffix("}}")?;
    let (groups, bytes) = inner.split_once(",{")?;
    let groups: Vec<&str> = groups.split(',').collect();
    let bytes: Vec<&str> = bytes.split(',').collect();
    let [first, second, third] = groups.as_slice() else {
        return None;
    };
    if bytes.len() != 8 {
        return None;
    }
    let mut hex = String::with_capacity(32);
    hex.push_str(&padded(longer(part(first)?, 8, "0")?, 8)?);
    for group in [second, third] {
        let digits = part(group)?;
        let digits = if digits.len() == 5 {
            &digits[1..]
        } else {
            longer(digits, 4, "00")?
        };
        hex.push_str(&padded(digits, 4)?);
    }
    for b in &bytes {
        hex.push_str(&padded(longer(part(b)?, 2, "0")?, 2)?);
    }
    let mut out = [0u8; 16];
    for (i, b) in out.iter_mut().enumerate() {
        *b = u8::from_str_radix(&hex[i * 2..i * 2 + 2], 16).ok()?;
    }
    Some(out)
}

/// `digits` when it has at most `width` digits; when it is longer by the length of `zeros` and starts with them, the digits
/// after them; else `None`.
fn longer<'a>(digits: &'a str, width: usize, zeros: &str) -> Option<&'a str> {
    match digits.len() {
        n if n <= width => Some(digits),
        n if n == width + zeros.len() => digits.strip_prefix(zeros),
        _ => None,
    }
}

/// The digits of one part: `0x` or `0X`, then hex digits.
fn part(p: &str) -> Option<&str> {
    let digits = p.strip_prefix("0x").or_else(|| p.strip_prefix("0X"))?;
    digits.bytes().all(|b| b.is_ascii_hexdigit()).then_some(digits)
}

/// `digits`, 1 to `width` of them, zero-padded to `width`.
fn padded(digits: &str, width: usize) -> Option<String> {
    (1..=width)
        .contains(&digits.len())
        .then(|| format!("{digits:0>width$}"))
}

#[cfg(test)]
mod tests {
    use super::read;

    fn text(g: [u8; 16]) -> String {
        g.iter().map(|b| format!("{b:02X}")).collect()
    }

    #[test]
    fn the_measured_accepted_shapes() {
        let full = "6B1F3C2E8D4A4F6B9A1E91550C0DE001";
        for t in [
            "{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0X6b1f3c2e,0X8d4a,0X4f6b,{0X9a,0X1e,0X91,0X55,0X0c,0X0d,0Xe0,0X01}}",
            "{0x6B1F3C2E, 0x8D4A, 0x4F6B, {0x9A, 0x1E, 0x91, 0x55, 0x0C, 0x0D, 0xE0, 0x01}}",
            " {0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}} ",
            "{0x6B1F3C2E,0x18D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            // EvaluateGuidHexGroupsBlanks.al:60-72, :96-103.
            "{ 0x6B1F3C2E,0x8D4A,0x4F6B,{ 0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E, 0x8D4A,0x4F6B,{0x9A, 0x1E,0x91,0x55, 0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,  0x8D4A,0x4F6B ,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01 } }",
            "{0x 6B1F 3C2E,0x8D4A,0x4F6B, {0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,\t0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x06B1F3C2E,0x008D4A,0x04F6B,{0x09A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,0x8D4A,0x14F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,0x8D4A,0x004F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
        ] {
            assert_eq!(read(t).map(text).as_deref(), Some(full), "{t}");
        }
        assert_eq!(
            read("{0x1,0x2,0x3,{0x4,0x5,0x6,0x7,0x8,0x9,0xA,0xB}}")
                .map(text)
                .as_deref(),
            Some("00000001000200030405060708090A0B")
        );
    }

    #[test]
    fn the_measured_rejected_shapes_are_left_to_the_plain_reader() {
        for t in [
            "{6B1F3C2E,8D4A,4F6B,{9A,1E,91,55,0C,0D,E0,01}}",
            "{0x6B1F3C2E,8D4A,0x4F6B,{9A,1E,91,55,0C,0D,E0,01}}",
            "{0x6B1F3C2E,0x8D4A,0x4F6B,0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}",
            "(0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01})",
            "{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0}}",
            "{0x6B1F3C2E,0x8D4A,0x4F6B,0x1234,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x16B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,0x8D4A,0x4F6B,{0x19A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2G,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E;0x8D4A;0x4F6B;{0x9A;0x1E;0x91;0x55;0x0C;0x0D;0xE0;0x01}}",
            "{}",
            "",
            // Not measured: a tab after a brace, a line feed, 6 digits in a group not starting with 00, 4 in a byte.
            "{\t0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,\n0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            // A tab after a blank after a comma, two tabs after a comma: only a tab right after a comma was measured (:96).
            "{0x6B1F3C2E, \t0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,\t\t0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,0x108D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,0x8D4A,0x4F6B,{0x009A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
        ] {
            assert_eq!(read(t), None, "{t}");
        }
    }
}
