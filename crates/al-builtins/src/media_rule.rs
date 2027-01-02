//! Where the answers of the media store differ from the answers without the release rule (al-vm
//! `records/media_release.rs`): a read asks here first, and only one that differs rests on the assumption
//! `media-released-after-delete-events` (al-runner issue 12828).
//!
//! The store is the one source of what Tenant Media holds. Both answers are the same unless the rule itself made them
//! differ, and only the rule writes that down: `BeforeRule::taken` and `BeforeRule::kept`. Each says something about one
//! state of the store, so a write that changes the store makes it void without knowing of it.
//! The facts are part of the transaction: a rollback puts back those of the last Commit, as it does with the rows.

use crate::assumptions::{Assumption, assume};
use crate::media::{Id, MediaObject, MediaStore};
use std::collections::{HashMap, HashSet};

/// What the release rule made of one media that a write let go of.
#[derive(Debug, Clone, Copy, Default, PartialEq)]
pub struct BeforeRule {
    /// Says something only while the media is stored: without the rule a write took it out.
    taken: bool,
    /// Says something only while the media is not stored: without the rule it still is.
    kept: bool,
    /// The rule served a Delete of a row whose MediaSet with this item another row held: refused without the rule.
    pub refused: bool,
    /// A write the rule does not serve dropped it: later writes let go of it without the rule too.
    pub unserved: bool,
}

#[derive(Debug, Clone, Default)]
struct Facts {
    media: HashMap<Id, BeforeRule>,
    /// Sets whose items the rule let go of, out of the membership too. Says something only while the set is empty.
    emptied_sets: HashSet<Id>,
}

/// The facts of the open transaction, those of the last Commit, and the emptied sets of the test runner's checkpoint.
#[derive(Debug, Clone, Default)]
pub struct RuleState {
    now: Facts,
    committed: Facts,
    checkpoint_sets: HashSet<Id>,
}

/// Who takes a media out of Tenant Media.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum TakenBy {
    /// The release rule alone.
    Rule,
    /// A write that takes it out without the rule too.
    AnyWrite,
}

impl MediaStore {
    /// Every read of the members of `set` asks here first.
    pub fn note_members_read(&self, set: Id) {
        let emptied = self.rule.borrow().now.emptied_sets.contains(&set);
        if emptied && self.sets.borrow().get(&set).is_none_or(Vec::is_empty) {
            assume(Assumption::MediaReleasedAfterDeleteEvents);
        }
    }

    /// Every read of the media object `id` asks here first.
    pub fn note_read(&self, id: Id) {
        if self.differs(&id, &self.rule_mark(id)) {
            assume(Assumption::MediaReleasedAfterDeleteEvents);
        }
    }

    /// Every read of the Tenant Media table asks here first.
    pub fn note_table_read(&self) {
        if self.rule.borrow().now.media.iter().any(|(id, m)| self.differs(id, m)) {
            assume(Assumption::MediaReleasedAfterDeleteEvents);
        }
    }

    fn differs(&self, id: &Id, mark: &BeforeRule) -> bool {
        if self.objects.borrow().contains_key(id) {
            mark.taken
        } else {
            mark.kept
        }
    }

    /// The mark of the media `id`; one without a mark has the default.
    pub fn rule_mark(&self, id: Id) -> BeforeRule {
        self.rule.borrow().now.media.get(&id).copied().unwrap_or_default()
    }

    /// Changes the mark of the media `id`, a new one when it has none. A media that is not stored gets none.
    pub fn change_rule_mark(&self, id: Id, change: impl FnOnce(&mut BeforeRule)) {
        let mut rule = self.rule.borrow_mut();
        if self.objects.borrow().contains_key(&id) {
            change(rule.now.media.entry(id).or_default());
        } else if let Some(mark) = rule.now.media.get_mut(&id) {
            change(mark);
        }
    }

    /// A write lets go of the media `id`, which the rule takes out later if at all: whether the answer without the rule
    /// takes it out now. A media that stays gets a mark too, since a later release by the rule then differs.
    pub fn note_without_rule(&self, id: Id, takes_out: bool) {
        let stored = self.objects.borrow().contains_key(&id);
        self.change_rule_mark(id, |mark| {
            mark.taken |= takes_out && stored;
            mark.kept &= !takes_out;
        });
    }

    /// The one way a media leaves Tenant Media. A media without a mark leaves without the rule too.
    pub fn take_out(&self, id: Id, by: TakenBy) -> Option<MediaObject> {
        let object = self.objects.borrow_mut().remove(&id);
        if object.is_some() {
            self.removed.borrow_mut().insert(id);
        }
        if let Some(mark) = self.rule.borrow_mut().now.media.get_mut(&id) {
            match by {
                TakenBy::Rule if object.is_some() => mark.kept = !mark.taken,
                TakenBy::Rule => {}
                TakenBy::AnyWrite => mark.kept = false,
            }
            mark.taken = false;
        }
        object
    }

    /// The rule let go of the items of `set`, out of the membership too.
    pub fn note_set_emptied(&self, set: Id) {
        self.rule.borrow_mut().now.emptied_sets.insert(set);
    }

    /// A Commit: a rollback goes back to these facts.
    pub fn commit_rule(&self) {
        let rule = &mut *self.rule.borrow_mut();
        rule.committed.clone_from(&rule.now);
    }

    /// A rollback: the rows are as at the last Commit, and the facts with them.
    pub fn roll_back_rule(&self) {
        let rule = &mut *self.rule.borrow_mut();
        rule.now.clone_from(&rule.committed);
    }

    /// The test runner took a checkpoint of the committed data.
    pub fn checkpoint_rule(&self) {
        let rule = &mut *self.rule.borrow_mut();
        rule.checkpoint_sets.clone_from(&rule.committed.emptied_sets);
    }

    /// The test runner went back to its checkpoint. No media keeps a mark: one mark flags every read of the whole table.
    pub fn restore_rule_checkpoint(&self) {
        let rule = &mut *self.rule.borrow_mut();
        rule.committed = Facts {
            media: HashMap::new(),
            emptied_sets: rule.checkpoint_sets.clone(),
        };
        rule.now.clone_from(&rule.committed);
    }
}
