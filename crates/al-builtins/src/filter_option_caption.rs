//! The captions an Option filter value may name, in the call shapes whose owner (al-vm `records/option_caption_filter.rs`)
//! lets them: SetFilter on an Option field with an OptionCaption reads a member's caption as that member
//! (record/filters/FilterNonMemberOptionEnum.al:172-174; corpus PR 1861). The parser asks [`member`] after the member names;
//! [`with_captions`] says which kind of match it made, so the owner decides what the match rests on.
//!
//! Entry points: `with_captions`, `member`.

use std::cell::{Cell, RefCell};
use std::sync::Arc;

/// What the parse matched by caption.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct CaptionMatches {
    /// A term named a member by its caption, spelled as the caption.
    pub exact: bool,
    /// A term named a member by its caption in another case.
    pub other_case: bool,
}

thread_local! {
    static CAPTIONS: RefCell<Option<Arc<[String]>>> = const { RefCell::new(None) };
    static MATCHES: Cell<CaptionMatches> = const { Cell::new(CaptionMatches { exact: false, other_case: false }) };
}

/// Runs `f` (a parse of one filter text) with the field's captions, one per member: the result, and what it matched by caption.
pub fn with_captions<R>(captions: Arc<[String]>, f: impl FnOnce() -> R) -> (R, CaptionMatches) {
    let old = CAPTIONS.with(|c| c.replace(Some(captions)));
    let old_matches = MATCHES.with(|m| m.replace(CaptionMatches::default()));
    let r = f();
    CAPTIONS.with(|c| *c.borrow_mut() = old);
    let matches = MATCHES.with(|m| m.replace(old_matches));
    (r, matches)
}

/// The member whose caption the term `text` names (blanks around it and the case aside; a blank caption is never named), when
/// a [`with_captions`] parse runs; `None` otherwise.
pub(crate) fn member(text: &str) -> Option<usize> {
    let text = text.trim();
    let i = CAPTIONS.with(|c| {
        c.borrow().as_ref().and_then(|captions| {
            captions
                .iter()
                .position(|x| !x.trim().is_empty() && x.trim().eq_ignore_ascii_case(text))
        })
    })?;
    let exact = CAPTIONS.with(|c| c.borrow().as_ref().is_some_and(|captions| captions[i].trim() == text));
    MATCHES.with(|m| {
        let mut now = m.get();
        if exact {
            now.exact = true;
        } else {
            now.other_case = true;
        }
        m.set(now);
    });
    Some(i)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_caption_names_its_member_only_inside_a_captions_parse() {
        assert_eq!(member("Closed Cap"), None);
        let captions: Arc<[String]> = vec![" ".to_string(), "Open Cap".into(), "Closed Cap".into()].into();
        let (found, matches) = with_captions(captions.clone(), || member("Closed Cap"));
        assert_eq!((found, matches.exact, matches.other_case), (Some(2), true, false));
        let (found, matches) = with_captions(captions.clone(), || member("closed cap"));
        assert_eq!((found, matches.exact, matches.other_case), (Some(2), false, true));
        let (found, _) = with_captions(captions, || member(" "));
        assert_eq!(found, None);
        assert_eq!(member("Closed Cap"), None);
    }
}
