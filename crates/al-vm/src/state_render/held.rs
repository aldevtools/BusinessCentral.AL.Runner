//! The second mode of [`Render`]: what the globals of one SingleInstance codeunit hold, as text two moments of one session
//! are compared by (`raise_watch/holder_watch.rs`). It leaves out what a read alone changes, because AL code cannot see it:
//! the stamps of session counters a record or a List carries, how many owners a handle has (a `var` parameter is one),
//! and the instance the first call of a codeunit variable or a table procedure makes, while that instance still holds what
//! it declares. Everything else is written by the rules of `Render`.
//!
//! A handle or an instance is written in place where it is first seen and by its number after that, so two variables that
//! hold one List read differently from two that hold equal ones. Entry points: `Render::of_held`, `Render::held_globals`.

use super::{Out, Render};
use crate::Session;
use al_builtins::value::{Instance, Value};
use std::collections::{BTreeMap, BTreeSet};

/// What the globals of an object hold in an instance nothing used (`Session::slot_defaults`), by object index.
pub(crate) type Declared = BTreeMap<usize, Vec<Value>>;

/// An instance that holds what it declares.
pub(super) const UNUSED: &str = "unused";

/// What the mode knows besides the renderer's own state.
pub(super) struct Held<'a> {
    declared: &'a Declared,
    /// An object whose declared values the rendering needed and `declared` does not have.
    missing: Option<usize>,
    /// What instances written as [`UNUSED`] hold, by address, and their temporary tables, by id.
    inside_unused: BTreeSet<usize>,
    temps_inside_unused: BTreeSet<u64>,
}

/// How much a renderer had seen and written at a point it can go back to.
struct Mark {
    temp_tables: usize,
    instances: usize,
    handles: usize,
    lines: usize,
}

impl<'a> Render<'a> {
    /// A renderer in this mode.
    pub(crate) fn of_held(session: &'a Session, declared: &'a Declared) -> Render<'a> {
        let held = Held {
            declared,
            missing: None,
            inside_unused: BTreeSet::new(),
            temps_inside_unused: BTreeSet::new(),
        };
        Render {
            held: Some(held),
            ..Render::new(session)
        }
    }

    /// One text per global, then the lines they refer to. `Err`: the object `declared` lacks, or `None` when something
    /// has no comparable form.
    pub(crate) fn held_globals(mut self, globals: &[Value]) -> Result<Vec<String>, Option<usize>> {
        let texts: Result<Vec<String>, String> = globals.iter().map(|v| self.value(v, 0)).collect();
        match texts {
            Ok(mut texts) => {
                texts.append(&mut self.lines);
                Ok(texts)
            }
            Err(_) => Err(self.held.and_then(|h| h.missing)),
        }
    }

    /// The handle at `address`: written in place at first sight, by its number after that.
    pub(super) fn held_handle(&mut self, address: usize, render: impl FnOnce(&mut Self) -> Out) -> Out {
        self.outside_unused(address)?;
        if let Some(n) = self.handles.iter().position(|a| *a == address) {
            return Ok(format!("shared {n}"));
        }
        self.handles.push(address);
        render(self)
    }

    /// `Err` when an instance written as unused holds what is at `address` too: that text does not show the share.
    pub(super) fn outside_unused(&self, address: usize) -> Result<(), String> {
        match self.held.as_ref().is_some_and(|h| h.inside_unused.contains(&address)) {
            true => Err("a value that an unused instance holds too".into()),
            false => Ok(()),
        }
    }

    /// The same for temporary table `id`.
    pub(super) fn temp_outside_unused(&self, id: u64) -> Result<(), String> {
        match (self.held.as_ref()).is_some_and(|h| h.temps_inside_unused.contains(&id)) {
            true => Err("a temporary table that an unused instance holds too".into()),
            false => Ok(()),
        }
    }

    /// The instance of a codeunit, table or table extension: [`UNUSED`] while its globals hold their declared values, else
    /// its globals. A SingleInstance codeunit by its id only: what it holds is judged on its own.
    /// `address`: of the instance, not seen before.
    pub(super) fn held_instance(&mut self, inst: &Instance, address: usize, depth: u8) -> Out {
        let object = inst.object as usize;
        let session = self.session;
        let head = &session.engine.program.objects[object];
        let id = head.id.unwrap_or(0);
        let codeunit = head.kind == al_ir::ObjKind::Codeunit;
        if codeunit && al_ir::ObjectFacts::of_properties(&head.properties).single_instance {
            return Ok(format!("single codeunit {id}"));
        }
        let before = self.mark();
        self.instances.push(address);
        if !inst.initialized {
            return Ok(UNUSED.into());
        }
        // The record of a table's instance is the one that holds the instance.
        let own = match codeunit {
            true => [None, None],
            false => [head.rec_slot, head.xrec_slot],
        };
        let inside = self.mark();
        let declared = self.declared_of(object)?;
        let fresh = self.instance_globals(id, declared, own, depth)?;
        let fresh_lines = self.lines.split_off(inside.lines);
        self.roll_back(&inside);
        let now = self.instance_globals(id, &inst.globals, own, depth)?;
        if now == fresh && self.lines[inside.lines..] == fresh_lines[..] {
            self.note_inside_unused(&inside);
            // A second codeunit variable can hold the instance, no second record can hold a table's.
            self.roll_back(if codeunit { &inside } else { &before });
            return Ok(UNUSED.into());
        }
        Ok(format!("{id} born restricted {} [{now}]", inst.born.0))
    }

    /// The declared values of `object`; without them, notes that they are missing.
    fn declared_of(&mut self, object: usize) -> Result<&'a [Value], String> {
        let held = self.held.as_mut().ok_or("not the mode for held state")?;
        match held.declared.get(&object) {
            Some(values) => Ok(values),
            None => {
                held.missing = Some(object);
                Err("declared values not made yet".into())
            }
        }
    }

    fn instance_globals(&mut self, id: u32, globals: &[Value], own: [Option<usize>; 2], depth: u8) -> Out {
        let texts = (globals.iter().enumerate())
            .filter(|(k, _)| !own.contains(&Some(*k)))
            .map(|(k, g)| {
                (self.value(g, depth + 1)).map_err(|why| format!("instance of object {id} global {k}: {why}"))
            })
            .collect::<Result<Vec<String>, String>>()?;
        Ok(texts.join(", "))
    }

    fn mark(&self) -> Mark {
        Mark {
            temp_tables: self.temp_tables.len(),
            instances: self.instances.len(),
            handles: self.handles.len(),
            lines: self.lines.len(),
        }
    }

    fn roll_back(&mut self, to: &Mark) {
        self.temp_tables.truncate(to.temp_tables);
        self.instances.truncate(to.instances);
        self.handles.truncate(to.handles);
        self.lines.truncate(to.lines);
    }

    /// Notes what was seen since `from`, which the text [`UNUSED`] is about to replace.
    fn note_inside_unused(&mut self, from: &Mark) {
        if let Some(held) = self.held.as_mut() {
            let seen = (self.instances[from.instances..].iter()).chain(&self.handles[from.handles..]);
            held.inside_unused.extend(seen);
            held.temps_inside_unused.extend(&self.temp_tables[from.temp_tables..]);
        }
    }
}

impl Session {
    /// What `globals` hold, in this mode; `None`: something they hold has no comparable form. `declared` gains the
    /// declared values the rendering needs.
    pub(crate) fn held_form(&mut self, globals: &[Value], declared: &mut Declared) -> Option<Vec<String>> {
        loop {
            match Render::of_held(self, declared).held_globals(globals) {
                Ok(form) => return Some(form),
                Err(None) => return None,
                Err(Some(object)) => self.declare(object, declared),
            }
        }
    }

    /// Makes the declared values of `object` for `declared`, once.
    pub(crate) fn declare(&mut self, object: usize, declared: &mut Declared) {
        if !declared.contains_key(&object) {
            let engine = self.engine.clone();
            declared.insert(object, self.slot_defaults(&engine.program.objects[object].globals));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const SRC: &str = r#"
table 50400 Row
{
    fields { field(1; Id; Integer) { } field(2; V; Integer) { } } keys { key(PK; Id) { } key(ByV; V) { } }
    var Calls: Integer;
    procedure Look(): Integer begin exit(Calls); end;
    procedure Mark() begin Calls += 1; end;
}
codeunit 50401 Helper
{
    var L: List of [Integer]; N: Integer; Next: Codeunit Helper;
    procedure Look(): Integer begin exit(N + L.Count()); end;
    procedure Deep(): Integer begin exit(Next.Look()); end;
    procedure Keep(P: List of [Integer]) begin L := P; end;
    procedure Bump() begin N += 1; end;
}
codeunit 50402 Other { SingleInstance = true; var N: Integer; procedure Bump() begin N += 1; end; }
codeunit 50403 Memo
{
    SingleInstance = true;
    var H: Codeunit Helper; O: Codeunit Other; R: Record Row; T: Record Row temporary; L: List of [Integer];
        A: array[2] of Record Row;
    procedure ReadAll() begin H.Look(); H.Deep(); R.Look(); T.IsEmpty(); ByVar(L); end;
    local procedure ByVar(var P: List of [Integer]) begin if P.Count() > 5 then Error('x'); end;
    procedure CommitElsewhere() var X: Record Row; begin X.Id := 7; X.Insert(); Commit(); end;
    procedure BumpOther() begin O.Bump(); end;
    procedure BumpHelper() begin H.Bump(); end;
    procedure BumpTable() begin R.Mark(); end;
    procedure KeyOfElement() begin A[2].SetCurrentKey(V); end;
    procedure OrderOfElement() begin A[2].Ascending(false); end;
    procedure FillTemp() begin T.Id := 1; T.Insert(); T.Init(); T.Id := 0; end;
    procedure AddToList() begin L.Add(1); end;
    procedure ShareList() begin H.Keep(L); end;
}
"#;

    /// Memo's form after `prepare`, and after `then` as well.
    fn forms(prepare: &[&str], then: &str) -> (Option<Vec<String>>, Option<Vec<String>>) {
        let l = al_testkit::compile(SRC);
        let engine = crate::Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let objects = &l.program.objects;
        let memo = objects.iter().position(|o| o.name == "Memo").unwrap();
        let mut s = Session::new(engine);
        let inst = s.codeunit_instance(memo);
        let call = |s: &mut Session, name: &str| {
            let routine = objects[memo].routines.iter().position(|r| r.name == name).unwrap();
            assert!(s.call(memo, routine, inst.clone(), vec![]).is_ok(), "{name}");
        };
        let mut declared = Declared::new();
        prepare.iter().for_each(|name| call(&mut s, name));
        let before = s.held_form(&inst.borrow().globals, &mut declared);
        call(&mut s, then);
        let after = s.held_form(&inst.borrow().globals, &mut declared);
        (before, after)
    }

    // A holder that another app only reads, or that stands still while rows are committed elsewhere, holds what it held
    // (review round 4 of PR 12594).
    #[test]
    fn a_read_changes_nothing() {
        for (prepare, then) in [
            (&[][..], "ReadAll"),
            (&[], "CommitElsewhere"),
            (&["FillTemp", "AddToList", "BumpHelper"], "ReadAll"),
            (&["FillTemp", "AddToList", "BumpHelper"], "CommitElsewhere"),
            // Other is SingleInstance: what it holds is judged on its own.
            (&["BumpOther"], "BumpOther"),
        ] {
            let (before, after) = forms(prepare, then);
            assert!(before.is_some() && before == after, "{then}: {before:?} {after:?}");
        }
    }

    #[test]
    fn a_change_at_any_depth_is_seen() {
        for then in [
            "BumpHelper",
            "BumpTable",
            "KeyOfElement",
            "OrderOfElement",
            "FillTemp",
            "AddToList",
        ] {
            let (before, after) = forms(&["ReadAll"], then);
            assert!(before.is_some() && after.is_some() && before != after, "{then}");
        }
    }

    // Helper keeps Memo's own empty List: it holds what a new Helper declares, but an Add through either is seen by both.
    #[test]
    fn a_list_an_unused_instance_shares_is_no_unchanged_state() {
        let (before, after) = forms(&["ReadAll"], "ShareList");
        assert!(before.is_some() && before != after, "{after:?}");
    }
}
