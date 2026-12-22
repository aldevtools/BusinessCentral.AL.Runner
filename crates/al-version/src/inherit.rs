//! The one resolver of the per-version value tables (ADR-015 3.4 point 2, amendment of 2026-12-01).
//!
//! A table is a list of (span of measured versions, value). A target inside a span has the value measured
//! ([`Source::Measured`]). A target no span holds inherits the value of the nearest measured version at or below it
//! ([`Source::Inherited`]); one older than every span inherits the oldest. The answer is never "none" for a known target:
//! an unmeasured version runs with measured values and the caller marks the pass as flagged
//! (`al_builtins::assumptions::inherited_in`).
//!
//! Entry points: `Key`, `Span`, `Source`, `Resolved`, `resolve`, `resolve_for`.

use crate::Target;
use std::fmt;

/// A version as a table keys it: application major and minor, and the platform build where a table follows it (0 where it
/// does not, or where the build is not known). Ordered by (major, minor, build).
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct Key {
    pub major: u16,
    pub minor: u16,
    pub build: u32,
}

impl Key {
    pub const fn new(major: u16, minor: u16, build: u32) -> Key {
        Key { major, minor, build }
    }

    /// The key of `target` with the platform `build` a table that follows it reads (0: none).
    pub fn of(target: &Target, build: u32) -> Key {
        Key::new(target.bc.major, target.bc.minor, build)
    }
}

impl fmt::Display for Key {
    /// `29.1`, `29.1 (platform build 58337)`, and `27` where the span measured a whole major.
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        if self.minor == u16::MAX {
            return write!(f, "{}", self.major);
        }
        write!(f, "{}.{}", self.major, self.minor)?;
        if self.build != 0 && self.build != u32::MAX {
            write!(f, " (platform build {})", self.build)?;
        }
        Ok(())
    }
}

/// The versions one row of a table was measured on, both ends included.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Span {
    first: Key,
    last: Key,
}

impl Span {
    /// Every version of `major`.
    pub const fn major(major: u16) -> Span {
        Span::minors(major, 0, u16::MAX)
    }

    /// The minors `from` to `to` of `major`, every platform build.
    pub const fn minors(major: u16, from: u16, to: u16) -> Span {
        Span {
            first: Key::new(major, from, 0),
            last: Key::new(major, to, u32::MAX),
        }
    }

    /// The minor of `major`, every platform build.
    pub const fn minor(major: u16, minor: u16) -> Span {
        Span::minors(major, minor, minor)
    }

    /// One platform build of one minor.
    pub const fn build(major: u16, minor: u16, build: u32) -> Span {
        Span {
            first: Key::new(major, minor, build),
            last: Key::new(major, minor, build),
        }
    }

    fn holds(&self, at: Key) -> bool {
        self.first <= at && at <= self.last
    }
}

/// Where a resolved value comes from.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Source {
    /// The target is inside a span the value was measured on.
    Measured,
    /// The target was not measured; the value is the nearest measured version's (`from`).
    Inherited { from: Key },
}

impl Source {
    pub fn is_inherited(&self) -> bool {
        matches!(self, Source::Inherited { .. })
    }
}

/// A table's value for a target, and whether it was measured there.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Resolved<T> {
    pub value: T,
    pub source: Source,
}

impl<T> Resolved<T> {
    fn measured(value: T) -> Self {
        Resolved {
            value,
            source: Source::Measured,
        }
    }

    /// The same source around another value.
    pub fn map<U>(self, f: impl FnOnce(T) -> U) -> Resolved<U> {
        Resolved {
            value: f(self.value),
            source: self.source,
        }
    }
}

/// The value of `table` for `at`. `table` lists the measured versions, no two spans overlapping, and is not empty.
pub fn resolve<T: Copy>(table: &[(Span, T)], at: Key) -> Resolved<T> {
    if let Some((_, v)) = table.iter().find(|(s, _)| s.holds(at)) {
        return Resolved::measured(*v);
    }
    let below = table.iter().filter(|(s, _)| s.last < at).max_by_key(|(s, _)| s.last);
    let (from, v) = match below {
        Some((s, v)) => (s.last, v),
        None => {
            let (s, v) = table
                .iter()
                .min_by_key(|(s, _)| s.first)
                .expect("a per-version table lists at least one measured version");
            (s.first, v)
        }
    };
    Resolved {
        value: *v,
        source: Source::Inherited { from },
    }
}

/// [`resolve`] for a run that may have no target: none means the newest behavior, the newest row, measured (as
/// `crate::has` does).
pub fn resolve_for<T: Copy>(table: &[(Span, T)], target: Option<&Target>, build: u32) -> Resolved<T> {
    match target {
        Some(t) => resolve(table, Key::of(t, build)),
        None => {
            let (_, v) = table
                .iter()
                .max_by_key(|(s, _)| s.last)
                .expect("a per-version table lists at least one measured version");
            Resolved::measured(*v)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const T: &[(Span, char)] = &[
        (Span::minor(27, 0), 'a'),
        (Span::minors(27, 3, 5), 'b'),
        (Span::major(28), 'c'),
        (Span::build(29, 1, 57943), 'd'),
        (Span::build(29, 1, 58337), 'e'),
    ];

    fn at(major: u16, minor: u16, build: u32) -> Resolved<char> {
        resolve(T, Key::new(major, minor, build))
    }

    #[test]
    fn a_version_inside_a_span_is_measured() {
        for (k, v) in [
            ((27, 0, 7), 'a'),
            ((27, 4, 0), 'b'),
            ((28, 6, 0), 'c'),
            ((29, 1, 58337), 'e'),
        ] {
            let r = at(k.0, k.1, k.2);
            assert_eq!((r.value, r.source), (v, Source::Measured), "{k:?}");
        }
    }

    #[test]
    fn an_unmeasured_version_inherits_the_nearest_below() {
        assert_eq!(at(27, 2, 0).value, 'a');
        assert_eq!(at(27, 6, 0).value, 'b');
        assert_eq!(at(29, 0, 0).value, 'c');
        assert_eq!(at(29, 1, 57000).value, 'c');
        assert_eq!(at(29, 1, 58000).value, 'd');
        let r = at(29, 1, 59180);
        assert_eq!(r.value, 'e');
        assert_eq!(
            r.source,
            Source::Inherited {
                from: Key::new(29, 1, 58337)
            }
        );
        assert_eq!(at(30, 0, 0).value, 'e');
    }

    #[test]
    fn a_version_older_than_every_span_inherits_the_oldest() {
        let r = at(26, 5, 0);
        assert_eq!(
            (r.value, r.source),
            (
                'a',
                Source::Inherited {
                    from: Key::new(27, 0, 0)
                }
            )
        );
    }

    #[test]
    fn no_target_is_the_newest_row_measured() {
        let r = resolve_for(T, None, 0);
        assert_eq!((r.value, r.source), ('e', Source::Measured));
    }

    #[test]
    fn a_key_names_the_measured_version_it_stands_for() {
        assert_eq!(Key::new(29, 1, 58337).to_string(), "29.1 (platform build 58337)");
        assert_eq!(Key::new(27, 5, u32::MAX).to_string(), "27.5");
        assert_eq!(Key::new(28, u16::MAX, u32::MAX).to_string(), "28");
    }
}
