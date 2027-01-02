//! The placeholders `%1`, `%2` ... of a `SetFilter` text: which values it names, and in which order BC converts them.

/// The values a filter text names, by their index and in the order of their first place in the text: BC converts them in that
/// order and leaves a value the text does not name alone. `None`: a text with something else than placeholders `%1` to
/// `%<values>`, comparison signs, `..`, `|` and `&`. The probe of the assumption `fieldref-other-type-value` has each term with one
/// to ten values, and one or two terms with a hundred.
pub fn named_values(text: &str, values: usize) -> Option<Vec<usize>> {
    let mut named = Vec::new();
    if !text.contains('%') {
        return Some(named);
    }
    for term in text.split(['|', '&']) {
        let number = |placeholder: &str| {
            let n: usize = placeholder.strip_prefix('%')?.parse().ok()?;
            (1..=values)
                .contains(&n)
                .then(|| n - 1)
                .filter(|i| placeholder == format!("%{}", i + 1))
        };
        let placeholders = match term.split_once("..") {
            Some(("", to)) => vec![number(to)?],
            Some((from, "")) => vec![number(from)?],
            Some((from, to)) => vec![number(from)?, number(to)?],
            None => {
                let sign = ["<>", ">=", "<=", ">", "<"]
                    .into_iter()
                    .find(|sign| term.starts_with(sign));
                vec![number(&term[sign.map_or(0, str::len)..])?]
            }
        };
        for i in placeholders {
            if !named.contains(&i) {
                named.push(i);
            }
        }
    }
    Some(named)
}

/// Whether the filter text `text` names a value by two or more digits (`%10` is the tenth value, not `%1` and a `0`, and `%100` the
/// hundredth of a hundred). Measured in a text
/// [`named_values`] reads, for `SetFilter` of a FieldRef and a Record (the probe of the assumption `fieldref-other-type-value`).
pub fn names_tenth_value(text: &str, values: usize) -> bool {
    values > 9 && named_values(text, values).is_some_and(|named| named.iter().any(|i| *i > 8))
}

#[cfg(test)]
mod tests {
    use super::{named_values, names_tenth_value};

    #[test]
    fn a_text_of_placeholders_names_its_values_in_its_own_order() {
        for (text, values, want) in [
            ("%1", 3, &[0][..]),
            ("%3|%2|%1", 3, &[2, 1, 0]),
            ("%1|%1|%2", 3, &[0, 1]),
            (">=%1&<=%2&<>%3", 3, &[0, 1, 2]),
            ("..%1|%2..%3|%4..", 4, &[0, 1, 2, 3]),
            ("%10|%1", 10, &[9, 0]),
            ("4", 3, &[]),
        ] {
            assert_eq!(named_values(text, values).as_deref(), Some(want), "{text}");
        }
    }

    #[test]
    fn the_tenth_and_the_hundredth_value_are_named_by_all_their_digits() {
        assert!(names_tenth_value("%1|%10", 10));
        assert!(names_tenth_value("%100", 100));
        for (text, values) in [("%1|%10", 9), ("%10*", 10), ("%1|%2", 10)] {
            assert!(!names_tenth_value(text, values), "{text}");
        }
    }

    #[test]
    fn a_text_with_anything_else_is_not_read() {
        for text in [
            "%1|5",
            " %1 ",
            "%1*",
            "@%1",
            "(%1)",
            "%3",
            "%0",
            "%01",
            "%+1",
            "%1..%2..%1",
        ] {
            assert_eq!(named_values(text, 2), None, "{text}");
        }
    }
}
