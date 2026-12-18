//! What a record buffer remembers of an xRec shared through a var parameter (assumption `xrec-var-param-alias`, al-vm
//! `records/write_call_xrec.rs` `Session::write_call_var_param_xrec`): a procedure on Rec that gets the xRec of a trigger bound
//! to a var parameter shares it as its own, so a write through the parameter shows in the procedure's xRec (corpus PR 1912
//! XRecParam*.al).
//!
//! Main has two buffers there: the trigger's xRec, which is the var parameter (one handle), and the procedure's own xRec, a copy
//! of the call's fields. BC and this runner have one. The answers differ from main's on one route only: a value that crosses it,
//! by the name `xRec` (a field read or write at the place of the xRec slot) or by a handle (the parameter, the trigger's xRec
//! after the procedure, a copy, a sink). Writes through the parameter and every read of it after such writes are main's answer.
//!
//! The mark is one list on the buffer ([`SharedXrecWatch`]): the fields a write by name put there. A read through a handle of
//! the buffer while one of them is still in it marks the id; a read by name marks it where the buffer differs from the copy main
//! gives that read; a copy of the buffer, and the trigger's xRec after the procedure, carry the mark.

use crate::value::{RecordState, Value};
use crate::view_same::XrecView;

/// The alias state of a record buffer ([`crate::value::RecordState::alias_watch`]).
///
/// A plain `clone()` of the buffer keeps a [`SharedXrecWatch::Window`] as it is, and that is safe: every reader judges the
/// clone from what it holds (`handle_differs`, `name_read_differs`, `live_at` compare the buffer's fields with the by-name
/// writes and with main's copy), so a clone that holds a by-name value flags a read exactly as the original does, and one that
/// does not hold it flags nothing. The `alias_copied` calls at the copy sites (a page, a filter page builder, a by-value
/// parameter) make the copy a `Carried` one, which flags every read of a value that was there at the copy even after the
/// copy changes; a copy site that misses it keeps the `Window`, which judges by the fields it holds at the read.
#[derive(Clone, Debug, Default)]
pub enum SharedXrecWatch {
    /// No alias: the buffer is not a shared xRec and holds nothing a write by name put there.
    #[default]
    None,
    /// The buffer is an xRec a procedure on Rec shares while it runs.
    Window(Box<Window>),
    /// The buffer is a copy, or the trigger's xRec after the procedure, that holds a value a write by name put there. `view`:
    /// its view (filters, sorting, marks) differs from main's, not only a field value: a reader of the view flags
    /// ([`SharedXrecWatch::view_differs`]). `key`: a primary key field holds a value that differs from main's, or a copy site did
    /// not decide it (then `true`): `Page.Run` shows the stored row of the key, so only a key value reaches it
    /// ([`SharedXrecWatch::live_at`], [`SharedXrecWatch::for_page`]).
    Carried { view: bool, key: bool },
}

/// A shared xRec while the procedure runs.
#[derive(Clone, Debug)]
pub struct Window {
    /// What the procedure's own xRec holds on main: the call's fields, with the fields written by name.
    copy: Vec<Value>,
    /// The fields code wrote by the name `xRec` into the buffer.
    named: Vec<NameWrite>,
    /// The fields that held another value than the copy when code handed the buffer on by the name `xRec`: a copy taken from it
    /// holds a value main hands differently (main hands the copy); the trigger's own xRec does not (it is the parameter there too).
    handed: Vec<NameWrite>,
    /// The view the buffer had when the procedure started: main's copy has it, so code that hands the buffer on by the name
    /// `xRec` after the procedure changed it (a `SetRange` through the parameter) hands a view main does not.
    start: XrecView,
    /// The buffer held a value an earlier procedure of the same call wrote by name, when this one started.
    carried: bool,
    /// The buffer held a view that differs from main's, by name, when this one started (or when code first reached it by name).
    carried_view: bool,
    /// The buffer when code reached it by name other than a field read or write (`xRec.SetRange`, `Format(xRec)`, `xRec := R`):
    /// a view or a field that differs from it afterwards counts as written by name.
    escaped: Option<Escape>,
}

#[derive(Clone, Debug)]
struct NameWrite {
    pos: usize,
    wrote: Value,
}

impl NameWrite {
    /// Whether the buffer still holds the value.
    fn holds(&self, r: &RecordState) -> bool {
        r.fields.get(self.pos).is_some_and(|v| v.identical(&self.wrote))
    }
}

#[derive(Clone, Debug)]
struct Escape {
    fields: Vec<Value>,
    view: XrecView,
}

impl SharedXrecWatch {
    /// The state of an xRec a procedure starts to share: `copy` the call's fields, `before` the state the buffer had (a
    /// [`SharedXrecWatch::Carried`] one holds a value written by name already).
    pub fn window(copy: Vec<Value>, before: &SharedXrecWatch, r: &RecordState) -> SharedXrecWatch {
        SharedXrecWatch::Window(Box::new(Window {
            copy,
            start: XrecView::of(r),
            named: Vec::new(),
            handed: Vec::new(),
            carried: before.is_carried(),
            carried_view: before.view_carried(),
            escaped: None,
        }))
    }

    /// Whether a value a write by name put into the buffer is still in it: what the trigger's xRec keeps after the procedure.
    pub fn live(&self, r: &RecordState) -> bool {
        match self {
            SharedXrecWatch::None => false,
            SharedXrecWatch::Carried { .. } => true,
            SharedXrecWatch::Window(w) => {
                w.carried || w.named.iter().any(|n| n.holds(r)) || w.escaped.as_ref().is_some_and(|e| !e.same(r, None))
            }
        }
    }

    /// Whether a read through a handle of the buffer while the procedure runs shows a value main answers differently: a value
    /// written by name, or one the buffer held when code handed it on by the name `xRec` (the callee reads the buffer itself).
    pub fn handle_differs(&self, r: &RecordState) -> bool {
        self.live(r) || matches!(self, SharedXrecWatch::Window(w) if w.handed.iter().any(|n| n.holds(r)))
    }

    /// [`Self::live`] for the fields at `positions` (the primary key): `Page.Run` shows the row of the key. A copy that holds
    /// such a value no longer knows which fields changed: it counts as written.
    pub fn live_at(&self, r: &RecordState, positions: &[usize]) -> bool {
        match self {
            SharedXrecWatch::None => false,
            SharedXrecWatch::Carried { key, .. } => *key,
            SharedXrecWatch::Window(w) => {
                w.carried
                    || w.named
                        .iter()
                        .chain(&w.handed)
                        .any(|n| positions.contains(&n.pos) && n.holds(r))
                    || w.escaped.as_ref().is_some_and(|e| !e.same(r, Some(positions)))
            }
        }
    }

    /// Whether the view of the buffer (filters, sorting, marks, current key) is one main's copy does not have: code set it by the
    /// name `xRec`, or handed the buffer on by that name after the view changed. A reader of the view (a page, a filter page
    /// builder, a report) flags then; a field value written by name changes no view.
    pub fn view_differs(&self, r: &RecordState) -> bool {
        match self {
            SharedXrecWatch::None => false,
            SharedXrecWatch::Carried { view, .. } => *view,
            SharedXrecWatch::Window(w) => {
                w.carried_view || w.escaped.as_ref().is_some_and(|e| !XrecView::of(r).same(&e.view))
            }
        }
    }

    /// Whether a read by name of field `pos` sees a value other than the copy main gives it.
    pub fn name_read_differs(&self, r: &RecordState, pos: usize) -> bool {
        match self {
            SharedXrecWatch::Window(w) => {
                !matches!((w.copy.get(pos), r.fields.get(pos)), (Some(a), Some(b)) if a.identical(b))
            }
            _ => false,
        }
    }

    /// Code wrote `v` into field `pos` by the name `xRec`: on main that writes the procedure's own xRec.
    pub fn name_write(&mut self, pos: usize, v: Value) {
        let SharedXrecWatch::Window(w) = self else {
            return;
        };
        if let Some(c) = w.copy.get_mut(pos) {
            *c = v.clone();
        }
        match w.named.iter_mut().find(|n| n.pos == pos) {
            Some(n) => n.wrote = v,
            None => w.named.push(NameWrite { pos, wrote: v }),
        }
    }

    /// The state of a copy of the buffer `r` carries: [`SharedXrecWatch::Carried`] when `r` shows a value main answers
    /// differently now, else none.
    pub fn copied(&self, r: &RecordState) -> SharedXrecWatch {
        if self.handle_differs(r) {
            SharedXrecWatch::Carried {
                view: self.view_differs(r),
                key: true,
            }
        } else {
            SharedXrecWatch::None
        }
    }

    /// The state the trigger's xRec keeps when the procedure ends: [`SharedXrecWatch::Carried`] while a value a write by name put
    /// there is in it.
    pub fn kept(&self, r: &RecordState) -> SharedXrecWatch {
        if self.live(r) {
            SharedXrecWatch::Carried {
                view: self.view_differs(r),
                key: true,
            }
        } else {
            SharedXrecWatch::None
        }
    }

    /// A copy or an assignment into a buffer with this state brings `copied` (from [`SharedXrecWatch::copied`]): a shared xRec
    /// keeps watching its own fields; every other buffer takes the copy's answer.
    pub fn take_over(&mut self, copied: SharedXrecWatch) {
        if !matches!(self, SharedXrecWatch::Window(_)) {
            *self = copied;
        }
    }

    /// Some of the fields of a buffer with state `copied` (from [`SharedXrecWatch::copied`]) went into this one: it holds such a
    /// value from now on, whatever it held before.
    pub fn add_fields_from(&mut self, copied: SharedXrecWatch) {
        if !matches!(copied, SharedXrecWatch::None) && !matches!(self, SharedXrecWatch::Window(_)) {
            let view = copied.view_carried() || self.view_carried();
            let key = copied.key_carried() || self.key_carried();
            *self = SharedXrecWatch::Carried { view, key };
        }
    }

    /// Whether this is a shared xRec while its procedure runs.
    pub fn is_window(&self) -> bool {
        matches!(self, SharedXrecWatch::Window(_))
    }

    /// Whether this is [`SharedXrecWatch::Carried`].
    pub fn is_carried(&self) -> bool {
        matches!(self, SharedXrecWatch::Carried { .. })
    }

    /// Whether this is [`SharedXrecWatch::Carried`] with a view main does not have.
    pub fn view_carried(&self) -> bool {
        matches!(self, SharedXrecWatch::Carried { view: true, .. })
    }

    /// Whether this is [`SharedXrecWatch::Carried`] with a key value main does not have (or not decided).
    pub fn key_carried(&self) -> bool {
        matches!(self, SharedXrecWatch::Carried { key: true, .. })
    }

    /// [`SharedXrecWatch::copied`] for a copy a page keeps (`Page.SetRecord`): a page opened on it shows the stored row of the
    /// key `key` (`Page.Run`), so the copy holds a key value only where the buffer does ([`SharedXrecWatch::live_at`]); a read
    /// of its fields before the page opens still sees every value.
    pub fn for_page(&self, r: &RecordState, key: &[usize]) -> SharedXrecWatch {
        match self.copied(r) {
            SharedXrecWatch::Carried { view, .. } => SharedXrecWatch::Carried {
                view,
                key: self.live_at(r, key),
            },
            other => other,
        }
    }

    /// The state of the copy a page keeps for `Page.SetTableView`: the view of `r` alone reaches the page, no field value and no
    /// key.
    pub fn view_only(&self, r: &RecordState) -> SharedXrecWatch {
        match self.view_differs(r) {
            true => SharedXrecWatch::Carried { view: true, key: false },
            false => SharedXrecWatch::None,
        }
    }
}

/// Code reached the shared xRec `r` by its name other than as a field read or write: it hands the buffer on by that name
/// (`Format(xRec)`, `Cu.P(xRec)`, `xRec.SetRange`, `xRec := R`), where main hands the procedure's own copy. A field that holds
/// another value than the copy makes a copy taken from the buffer one that main answers differently (until a write through a
/// handle changes it again); a field or a view that differs afterwards from what `r` holds at the first such access counts as
/// written by name.
pub fn note_escape(r: &mut RecordState) {
    let view = XrecView::of(r);
    let SharedXrecWatch::Window(w) = &mut r.alias_watch else {
        return;
    };
    // A view that differs from the one the procedure started with is one main's copy does not have: it counts as written by name.
    if !view.same(&w.start) {
        w.carried = true;
        w.carried_view = true;
    }
    w.handed = (w.copy.iter().zip(r.fields.iter()).enumerate())
        .filter(|(_, (c, f))| !c.identical(f))
        .map(|(pos, (_, f))| NameWrite { pos, wrote: f.clone() })
        .collect();
    if w.escaped.is_none() {
        let escaped = Escape {
            fields: r.fields.to_vec(),
            view: XrecView::of(r),
        };
        if let SharedXrecWatch::Window(w) = &mut r.alias_watch {
            w.escaped = Some(escaped);
        }
    }
}

impl Escape {
    /// Whether `r` still holds the fields (those at `positions`, all when none) and the view of the escape.
    fn same(&self, r: &RecordState, positions: Option<&[usize]>) -> bool {
        let fields = |i: usize| matches!((self.fields.get(i), r.fields.get(i)), (Some(a), Some(b)) if a.identical(b));
        match positions {
            Some(p) => p.iter().all(|&i| fields(i)),
            None => {
                self.fields.len() == r.fields.len()
                    && (0..r.fields.len()).all(fields)
                    && XrecView::of(r).same(&self.view)
            }
        }
    }
}
