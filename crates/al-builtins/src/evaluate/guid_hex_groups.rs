//! `Evaluate` into a Guid local or `var` parameter of the hex-group text .NET's `Guid.ToString("X")` writes,
//! `{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}` (corpus PR 1863,
//! format-evaluate/EvaluateGuidHexGroups.al:54-146, assumption `evaluate-guid-hex-groups`, al-runner issue 10049).
//!
//! Entry point: `read`. It answers only the measured accepted shapes; every other text returns `None` and keeps the
//! readers of `evaluate.rs`, which reject it as BC does for the measured rejected shapes.

/// The Guid a hex-group text gives, for the shapes BC accepted in the probe: blanks around the text dropped, `{`, three
/// groups, `,{`, eight bytes, `}}`, each part prefixed `0x` or `0X` (mixed: `mixed 0x 0X`), hex digits in either case
/// (`lower digits`), one blank after every comma (`with spaces`) or no blank at all inside. The first group has 1 to 8 digits
/// (`short first group`, `short all groups`; 9 is rejected: `long first group`), the second 1 to 4, or 5 of which the first
/// is dropped (`long second group`: `0x18D4A` reads `8D4A`), the third 1 to 4, each byte 1 or 2 (`short byte digits`; 3 is
/// rejected: `long byte`). A short part is zero-padded. A blank after only some commas, two blanks after a comma and a blank
/// anywhere else are not measured and give `None`.
pub(super) fn read(text: &str) -> Option<[u8; 16]> {
    let inner = text.trim_matches(' ').strip_prefix('{')?.strip_suffix("}}")?;
    let spaced = inner.matches(", ").count();
    let unspaced = inner.replace(", ", ",");
    if !((spaced == 0 || spaced == inner.matches(',').count()) && !unspaced.contains(' ')) {
        return None;
    }
    let (groups, bytes) = unspaced.split_once(",{")?;
    let groups: Vec<&str> = groups.split(',').collect();
    let bytes: Vec<&str> = bytes.split(',').collect();
    let [first, second, third] = groups.as_slice() else {
        return None;
    };
    if bytes.len() != 8 {
        return None;
    }
    let mut hex = String::with_capacity(32);
    hex.push_str(&padded(part(first)?, 1..=8, 8)?);
    let second = part(second)?;
    let second = if second.len() == 5 { &second[1..] } else { second };
    hex.push_str(&padded(second, 1..=4, 4)?);
    hex.push_str(&padded(part(third)?, 1..=4, 4)?);
    for b in &bytes {
        hex.push_str(&padded(part(b)?, 1..=2, 2)?);
    }
    let mut out = [0u8; 16];
    for (i, b) in out.iter_mut().enumerate() {
        *b = u8::from_str_radix(&hex[i * 2..i * 2 + 2], 16).ok()?;
    }
    Some(out)
}

/// The digits of one part: `0x` or `0X`, then hex digits.
fn part(p: &str) -> Option<&str> {
    let digits = p.strip_prefix("0x").or_else(|| p.strip_prefix("0X"))?;
    digits.bytes().all(|b| b.is_ascii_hexdigit()).then_some(digits)
}

fn padded(digits: &str, lengths: std::ops::RangeInclusive<usize>, width: usize) -> Option<String> {
    lengths.contains(&digits.len()).then(|| format!("{digits:0>width$}"))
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
            // Blanks the probe did not measure: after the inner brace, after some commas only, two after a comma.
            "{0x6B1F3C2E,0x8D4A,0x4F6B,{ 0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E, 0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}",
            "{0x6B1F3C2E,  0x8D4A,  0x4F6B,  {0x9A,  0x1E,  0x91,  0x55,  0x0C,  0x0D,  0xE0,  0x01}}",
            "{ 0x6B1F3C2E, 0x8D4A, 0x4F6B, {0x9A, 0x1E, 0x91, 0x55, 0x0C, 0x0D, 0xE0, 0x01}}",
        ] {
            assert_eq!(read(t), None, "{t}");
        }
    }
}
