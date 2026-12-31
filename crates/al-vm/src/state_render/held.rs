//! The second mode of [`Render`]: what the globals of one SingleInstance codeunit hold, as text two moments of one session
//! are compared by (`raise_watch/holder_watch.rs`). It leaves out what a read alone changes, because AL code cannot see it:
//! the stamps of session counters a record or a List carries, and the instance the first call of a codeunit variable or a
//! table procedure makes, while that instance still holds what it declares. Everything else is written by the rules of
//! `Render`.
//!
//! Everything AL code hands on by reference (a List, a Dictionary, a library value, a record buffer, a temporary table, an
//! instance) is a node: a place that holds it names it by a token, and its content is written once, from a work list, so
//! nothing is too deep. A node something outside the codeunit holds too names that share with the address: a value that
//! gains, loses or swaps an outside holder reads differently, although its content is equal. The form keeps the addresses
//! it names from being used again.
//!
//! Entry points: `Session::held_form`; for all SingleInstance codeunits of a session, `Session::held_singles` and
//! `Session::singles_changed_since` (al-testrun `runtime/second_login.rs`).

use super::{Out, Render};
use crate::Session;
use al_builtins::value::{Instance, TableGlobals, Value};
use al_ir::ObjKind;
use std::any::Any;
use std::cell::RefCell;
use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::rc::Rc;

/// The text of an instance of an object that nothing used yet, by object index; empty when it has no comparable form.
pub(crate) type Declared = BTreeMap<usize, Vec<String>>;

/// Stands on both sides of a node's index in a text. The debug format escapes it, so no content holds it.
const TOKEN: char = '\u{1}';

/// What the codeunit held at one moment.
pub(crate) struct HeldForm {
    pub(super) texts: Vec<String>,
    /// Weak handles onto what `texts` can name by address.
    _pins: Vec<Box<dyn Any>>,
}

impl PartialEq for HeldForm {
    fn eq(&self, other: &HeldForm) -> bool {
        self.texts == other.texts
    }
}

/// What is held by reference: the address of its allocation, or the id of a temporary table.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Debug)]
pub(super) enum Key {
    At(usize),
    TempTable(u64),
}

impl std::fmt::Display for Key {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Key::At(address) => write!(f, "at {address:#x}"),
            Key::TempTable(id) => write!(f, "temporary table {id}"),
        }
    }
}

/// How the renderer got the handle it reads the owners of.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Reach {
    /// It is the handle a place holds.
    Place,
    /// It is the renderer's own copy of the handle a place holds.
    Copied,
    /// It is the renderer's own, made from a weak one: no place holds it.
    Upgraded,
}

/// A holder set of something: what, and its strong owners apart from the renderer's.
type Share = (Key, usize);

#[derive(Default)]
struct Node {
    /// The node's own share, then those of what its text writes in place.
    shares: Vec<Share>,
    /// Its content; for an instance that is judged against its declared form, its globals.
    text: String,
    judged: Option<Judged>,
}

/// An instance of a codeunit, table or table extension.
struct Judged {
    object: usize,
    codeunit: bool,
    /// `false`: nothing ran in it yet, so it has no globals.
    initialized: bool,
    /// What the text says besides the globals.
    head: String,
}

impl Judged {
    /// The text of an instance that holds what it declares. The first call of a table procedure makes the instance, so
    /// one of a table reads as none.
    fn unused(&self) -> String {
        match self.codeunit {
            true => format!("unused codeunit {}", self.object),
            false => String::new(),
        }
    }
}

type Job<'a> = Box<dyn FnOnce(&mut Render<'a>) -> Out + 'a>;

/// What the mode knows besides the renderer's own state.
#[derive(Default)]
pub(super) struct Held<'a> {
    graph: Graph,
    numbers: HashMap<Key, usize>,
    /// The nodes seen and not yet written.
    jobs: Vec<(usize, Job<'a>)>,
    /// The node being written.
    current: usize,
}

/// All the codeunit holds. Node 0 is its globals.
#[derive(Default)]
struct Graph {
    nodes: Vec<Node>,
    /// How many places inside the codeunit hold each key.
    inside: HashMap<Key, usize>,
    /// Those of them that are the Rec or xRec of a table's instance.
    slots: HashMap<Key, usize>,
    pins: Vec<Box<dyn Any>>,
}

impl<'a> Render<'a> {
    /// The graph of what `root` writes in this mode. `Err`: something in it has no comparable form.
    fn graph(session: &'a Session, root: impl FnOnce(&mut Render<'a>) -> Out) -> Result<Graph, String> {
        let mut render = Render::new(session);
        let mut held = Held::default();
        held.graph.nodes.push(Node::default());
        render.held = Some(held);
        let text = root(&mut render)?;
        render.held_mode()?.graph.nodes[0].text = text;
        while let Some((node, job)) = render.held_mode()?.jobs.pop() {
            render.held_mode()?.current = node;
            let text = job(&mut render)?;
            render.held_mode()?.graph.nodes[node].text = text;
        }
        Ok(std::mem::take(&mut render.held_mode()?.graph))
    }

    fn held_mode(&mut self) -> Result<&mut Held<'a>, String> {
        self.held.as_mut().ok_or_else(|| "not the mode for held state".into())
    }

    /// A place that holds `key`, with its `owners`: its node, which `job` writes when it is new.
    fn held_node(&mut self, share: Share, reach: Reach, pin: Box<dyn Any>, job: Job<'a>) -> Result<usize, String> {
        let held = self.held_mode()?;
        let (key, owners) = share;
        if reach != Reach::Upgraded {
            *held.graph.inside.entry(key).or_default() += 1;
        }
        if let Some(n) = held.numbers.get(&key) {
            return Ok(*n);
        }
        let n = held.graph.nodes.len();
        held.numbers.insert(key, n);
        held.graph.nodes.push(Node {
            shares: vec![(key, owners - usize::from(reach != Reach::Place))],
            ..Node::default()
        });
        held.graph.pins.push(pin);
        held.jobs.push((n, job));
        Ok(n)
    }

    /// The token of the node behind `rc`.
    pub(super) fn held_handle<T: 'static>(
        &mut self,
        rc: &Rc<T>,
        reach: Reach,
        render: impl FnOnce(&mut Self, &Rc<T>) -> Out + 'a,
    ) -> Out {
        let (pin, own) = (Box::new(Rc::downgrade(rc)), rc.clone());
        // `own` is one owner more.
        let share = (Key::At(address(rc)), Rc::strong_count(rc) - 1);
        let n = self.held_node(share, reach, pin, Box::new(move |s| render(s, &own)))?;
        Ok(token(n))
    }

    /// The token of temporary table `id`, which `sharers` record states hold.
    pub(super) fn held_temp(&mut self, id: u64, sharers: usize) -> Out {
        let rows = move |s: &mut Self| {
            s.temp_tables.clear();
            s.temp_table(id);
            Ok(std::mem::take(&mut s.lines).join("; "))
        };
        let share = (Key::TempTable(id), sharers);
        // An id is never used again.
        (self.held_node(share, Reach::Place, Box::new(()), Box::new(rows))).map(token)
    }

    /// The node being written holds something its text writes in place, at `address` with `owners`.
    pub(super) fn held_in_place(&mut self, address: usize, owners: usize, pin: Box<dyn Any>) -> Result<(), String> {
        let held = self.held_mode()?;
        *held.graph.inside.entry(Key::At(address)).or_default() += 1;
        held.graph.nodes[held.current].shares.push((Key::At(address), owners));
        held.graph.pins.push(pin);
        Ok(())
    }

    /// The token of an instance. A SingleInstance codeunit by its id only: what it holds is judged on its own.
    pub(super) fn held_instance(&mut self, rc: &Rc<RefCell<Instance>>, reach: Reach) -> Out {
        let Ok(inst) = rc.try_borrow() else {
            return Err("Codeunit instance (in use)".into());
        };
        let object = inst.object as usize;
        let head = &self.session.engine.program.objects[object];
        let codeunit = head.kind == ObjKind::Codeunit;
        if codeunit && al_ir::ObjectFacts::of_properties(&head.properties).single_instance {
            return Ok(format!("single codeunit {}", head.id.unwrap_or(0)));
        }
        if !codeunit && !matches!(head.kind, ObjKind::Table | ObjKind::TableExtension) {
            return self.held_handle(rc, reach, |s, rc| match rc.try_borrow() {
                Ok(inst) => s.instance_content(&inst, 0),
                Err(_) => Err("instance (in use)".into()),
            });
        }
        let judged = Judged {
            object,
            codeunit,
            initialized: inst.initialized,
            head: format!("instance of object {object} born restricted {}", inst.born.0),
        };
        let own = rc.clone();
        let write = move |s: &mut Self| match own.try_borrow() {
            Ok(inst) if inst.unmeasured.is_some() => Err("instance: what it holds is not measured".into()),
            Ok(inst) => s.object_globals(object, &inst.globals),
            Err(_) => Err("instance (in use)".into()),
        };
        // `own` is one owner more.
        let share = (Key::At(address(rc)), Rc::strong_count(rc) - 1);
        let n = self.held_node(share, reach, Box::new(Rc::downgrade(rc)), Box::new(write))?;
        self.held_mode()?.graph.nodes[n].judged = Some(judged);
        Ok(token(n))
    }

    /// The globals of an instance of `object`. The Rec and xRec of a table's instance are the record that holds the
    /// instance: seen, not written.
    fn object_globals(&mut self, object: usize, globals: &[Value]) -> Out {
        let head = &self.session.engine.program.objects[object];
        let own = match head.kind == ObjKind::Codeunit {
            true => [None, None],
            false => [head.rec_slot, head.xrec_slot],
        };
        let mut texts = Vec::with_capacity(globals.len());
        for (k, global) in globals.iter().enumerate() {
            let text = self.value(global, 0)?;
            if !own.contains(&Some(k)) {
                texts.push(text);
            } else if let Value::Record(r) = global {
                *self.held_mode()?.graph.slots.entry(Key::At(address(r))).or_default() += 1;
            }
        }
        Ok(texts.join(", "))
    }

    /// The instances of a record's table globals and of its xRec's; an unused one leaves no text.
    pub(super) fn held_table_globals(&mut self, globals: &TableGlobals) -> Out {
        let mut text = String::new();
        let xrec = globals.made_xrec();
        // `made_xrec` gives a handle of its own.
        for (what, set, copies) in [(" globals ", Some(globals), 0), (" xRec globals ", xrec.as_ref(), 1)] {
            text.push_str(what);
            let Some(set) = set else { continue };
            if let (Some((address, owners)), Some(pin)) = (set.set_address(), set.set_pin()) {
                self.held_in_place(address, owners - copies, pin)?;
            }
            for (_, inst) in set.instances() {
                text.push_str(&self.held_instance(&inst, Reach::Copied)?);
            }
        }
        Ok(text)
    }
}

/// The address of what `rc` holds.
fn address<T>(rc: &Rc<T>) -> usize {
    Rc::as_ptr(rc) as usize
}

fn token(n: usize) -> String {
    format!("{TOKEN}{n}{TOKEN}")
}

/// A text with the nodes it names, each written once.
struct Walk {
    /// The text itself, then those of `nodes`.
    texts: Vec<String>,
    nodes: Vec<usize>,
    /// The nodes written in place.
    in_place: Vec<usize>,
}

impl Graph {
    /// `start`, then the nodes it names (`content`) with their numbers by first sight. `in_place`: the text of a node that
    /// is written where it is named and not entered.
    fn walk<'g>(
        &'g self,
        start: &'g str,
        in_place: impl Fn(&Node, usize) -> Option<String>,
        content: impl Fn(&'g Node, usize) -> std::borrow::Cow<'g, str>,
    ) -> Walk {
        let mut walk = Walk {
            texts: Vec::new(),
            nodes: Vec::new(),
            in_place: Vec::new(),
        };
        let mut numbers: HashMap<usize, usize> = HashMap::new();
        let mut text = std::borrow::Cow::Borrowed(start);
        loop {
            let mut out = String::new();
            for (i, piece) in text.split(TOKEN).enumerate() {
                let n = match piece.parse::<usize>() {
                    Ok(n) if i % 2 == 1 => n,
                    _ => {
                        out.push_str(piece);
                        continue;
                    }
                };
                if let Some(text) = in_place(&self.nodes[n], n) {
                    out.push_str(&text);
                    walk.in_place.push(n);
                    continue;
                }
                let number = *numbers.entry(n).or_insert_with(|| {
                    walk.nodes.push(n);
                    walk.nodes.len()
                });
                out.push_str(&format!("#{number}"));
            }
            walk.texts.push(out);
            let Some(&n) = walk.nodes.get(walk.texts.len() - 1) else {
                return walk;
            };
            text = content(&self.nodes[n], n);
        }
    }

    /// The globals `start` writes as compared with a declared form: without what nested instances hold.
    fn own_part<'g>(&'g self, start: &'g str) -> Walk {
        self.walk(
            start,
            |node, _| node.judged.as_ref().map(Judged::unused),
            |node, _| node.text.as_str().into(),
        )
    }

    /// How many owners of `share` are not in the codeunit.
    fn outside(&self, (key, owners): Share) -> usize {
        owners.saturating_sub(self.inside.get(&key).copied().unwrap_or(0))
    }

    /// Whether one place holds node `n` and nothing it holds in place is shared.
    fn private(&self, n: usize) -> bool {
        let shares = &self.nodes[n].shares;
        let places = |key: &Key| {
            let count = |of: &HashMap<Key, usize>| of.get(key).copied().unwrap_or(0);
            count(&self.inside) - count(&self.slots)
        };
        shares.first().is_some_and(|(key, _)| places(key) == 1) && shares.iter().all(|s| self.outside(*s) == 0)
    }

    /// Per node, whether it is an instance that holds what its object declares, with all it holds of its own.
    fn as_declared(&self, declared: &Declared) -> Vec<bool> {
        let mut yes = vec![false; self.nodes.len()];
        let mut holders: HashMap<usize, Vec<usize>> = HashMap::new();
        let mut used = Vec::new();
        for (n, node) in self.nodes.iter().enumerate() {
            let Some(judged) = &node.judged else { continue };
            let own = self.own_part(&node.text);
            let same = !judged.initialized || declared.get(&judged.object).is_some_and(|d| *d == own.texts);
            yes[n] = same && own.nodes.iter().all(|m| self.private(*m));
            for m in own.in_place {
                holders.entry(m).or_default().push(n);
            }
            if !(yes[n] && self.private(n)) {
                used.push(n);
            }
        }
        while let Some(m) = used.pop() {
            for &n in holders.get(&m).into_iter().flatten() {
                if std::mem::replace(&mut yes[n], false) {
                    used.push(n);
                }
            }
        }
        yes
    }

    fn form(self, declared: &Declared) -> HeldForm {
        let as_declared = self.as_declared(declared);
        let mut walk = self.walk(
            &self.nodes[0].text,
            |node, n| (node.judged.as_ref()).and_then(|j| (as_declared[n] && self.private(n)).then(|| j.unused())),
            |node, n| match &node.judged {
                Some(judged) if as_declared[n] => format!("as declared {}", judged.object).into(),
                Some(judged) => format!("{} [{}]", judged.head, node.text).into(),
                None => node.text.as_str().into(),
            },
        );
        for (at, &n) in std::iter::once(&0).chain(&walk.nodes).enumerate() {
            for (which, share) in self.nodes[n].shares.iter().enumerate() {
                let outside = self.outside(*share);
                if outside > 0 {
                    let line = format!(" share {which} held {outside} times outside: {}", share.0);
                    walk.texts[at].push_str(&line);
                }
            }
        }
        HeldForm {
            texts: walk.texts,
            _pins: self.pins,
        }
    }
}

impl Session {
    /// What `globals` hold, in this mode; `None`: something they hold has no comparable form. `declared` gains the
    /// declared forms the comparison needs.
    pub(crate) fn held_form(&mut self, globals: &[Value], declared: &mut Declared) -> Option<Rc<HeldForm>> {
        let root = |s: &mut Render<'_>| {
            let texts: Result<Vec<String>, String> = globals.iter().map(|v| s.value(v, 0)).collect();
            texts.map(|t| t.join("; "))
        };
        let graph = Render::graph(self, root).ok()?;
        for judged in graph.nodes.iter().filter_map(|n| n.judged.as_ref()) {
            declared.entry(judged.object).or_insert_with(|| {
                let values = self.declared_globals(judged.object);
                let made = Render::graph(self, |s| s.object_globals(judged.object, &values));
                let texts = made.map(|g| g.own_part(&g.nodes[0].text).texts);
                texts.unwrap_or_default()
            });
        }
        Some(Rc::new(graph.form(declared)))
    }

    /// The globals of an instance of `object` that nothing used.
    pub(crate) fn declared_globals(&mut self, object: usize) -> Vec<Value> {
        let engine = self.engine.clone();
        self.slot_defaults(&engine.program.objects[object].globals)
    }

    /// What the codeunit `object` holds now: its single instance's globals, or its declared values without one.
    pub(crate) fn holder_form(&mut self, object: usize, declared: &mut Declared) -> Option<Rc<HeldForm>> {
        match self.singletons.get(&object).cloned() {
            Some(inst) => {
                let inst = inst.try_borrow().ok()?;
                self.held_form(&inst.globals, declared)
            }
            None => self.declared_form(object, declared),
        }
    }

    /// What a new instance of `object` holds.
    pub(crate) fn declared_form(&mut self, object: usize, declared: &mut Declared) -> Option<Rc<HeldForm>> {
        let globals = self.declared_globals(object);
        self.held_form(&globals, declared)
    }

    /// What every SingleInstance codeunit of this session holds now.
    pub fn held_singles(&mut self) -> HeldSingles {
        let mut declared = Declared::new();
        let forms = (self.single_instances().into_iter())
            .map(|o| (o, self.holder_form(o, &mut declared)))
            .collect();
        HeldSingles { forms, declared }
    }

    /// The SingleInstance codeunits (object index) that hold other than at `before`, a moment of this same session; one
    /// with no comparable form counts as changed. `None`: one the session had no instance of then differs from a new one.
    pub fn singles_changed_since(&mut self, mut before: HeldSingles) -> Option<BTreeSet<usize>> {
        let mut changed = BTreeSet::new();
        for o in self.single_instances() {
            let now = self.holder_form(o, &mut before.declared);
            let then = match before.forms.get(&o) {
                Some(then) => then.clone(),
                None => self.declared_form(o, &mut before.declared),
            };
            if now.is_some() && then == now {
                continue;
            }
            if !before.forms.contains_key(&o) {
                return None;
            }
            changed.insert(o);
        }
        Some(changed)
    }
}

/// What the SingleInstance codeunits of a session held at one moment ([`Session::held_singles`]).
pub struct HeldSingles {
    forms: BTreeMap<usize, Option<Rc<HeldForm>>>,
    declared: Declared,
}

#[cfg(test)]
mod kind_tests;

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
    var L: List of [Integer]; N: Integer; Next: Codeunit Helper; Own: Record Row;
    procedure Look(): Integer begin exit(N + L.Count() + Own.Look()); end;
    procedure Deep(): Integer begin exit(Next.Look()); end;
    procedure Keep(P: List of [Integer]) begin L := P; end;
    procedure Bump() begin N += 1; end;
    procedure SetNext(P: Codeunit Helper) begin Next := P; end;
}
codeunit 50402 Other { SingleInstance = true; var N: Integer; procedure Bump() begin N += 1; end; }
codeunit 50404 Outside
{
    SingleInstance = true;
    var L: List of [Integer]; D: Dictionary of [Integer, Integer]; H: Codeunit Helper; T: Record Row temporary;
        R: RecordRef; B: TextBuilder; X: XmlElement; M: XmlNamespaceManager; Names: XmlNameTable; J: JsonObject;
    procedure Take(P: List of [Integer]) begin L := P; end;
    procedure Take(P: Dictionary of [Integer, Integer]) begin D := P; end;
    procedure Take(P: Codeunit Helper) begin H := P; end;
    procedure TakeTemp(var P: Record Row temporary) begin T.Copy(P, true); end;
    procedure Take(P: RecordRef) begin R := P; end;
    procedure Take(P: TextBuilder) begin B := P; end;
    procedure Take(P: XmlElement) begin X := P; end;
    procedure Take(P: JsonObject) begin J := P; end;
}
codeunit 50403 Memo
{
    SingleInstance = true;
    var H: Codeunit Helper; O: Codeunit Other; R: Record Row; T: Record Row temporary; L: List of [Integer];
        A: array[2] of Record Row; L1: List of [Integer]; L2: List of [Integer]; K: Codeunit Outside;
        D: Dictionary of [Integer, Integer]; Ref: RecordRef; B: TextBuilder; X: XmlElement; J: JsonObject;
        Deep: List of [List of [Integer]];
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
    procedure Chain()
    var Y: Codeunit Helper; I: Integer;
    begin for I := 1 to 1000 do begin Clear(Y); Y.SetNext(H); H := Y; end; end;
    procedure Ring() var Y: Codeunit Helper; begin Y.SetNext(H); H.SetNext(Y); end;
    procedure Fill() begin Ref.Open(50400); B.Append('b'); X := XmlElement.Create('e'); J.Add('k', 1); Deep.Add(L); end;
    procedure OutList() begin K.Take(L1); end;
    procedure OutOtherList() begin K.Take(L2); end;
    procedure OutInner() begin K.Take(Deep.Get(1)); end;
    procedure OutDictionary() begin K.Take(D); end;
    procedure OutInstance() begin K.Take(H); end;
    procedure OutTemp() begin K.TakeTemp(T); end;
    procedure OutRef() begin K.Take(Ref); end;
    procedure OutBuilder() begin K.Take(B); end;
    procedure OutXml() begin K.Take(X); end;
    procedure OutJson() begin K.Take(J); end;
}
"#;

    type Form = Option<Rc<HeldForm>>;

    /// Memo's form after `prepare`, and after `then` as well.
    fn forms(prepare: &[&str], then: &str) -> (Form, Form) {
        let l = al_testkit::compile(SRC);
        let engine = crate::Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let objects = &l.program.objects;
        let memo = objects.iter().position(|o| o.name == "Memo").unwrap();
        let mut s = Session::new(engine);
        let inst = s.codeunit_instance(memo);
        let call = |s: &mut Session, name: &str| {
            let routine = objects[memo].routines.iter().position(|r| r.name == name).unwrap();
            let ran = s.call(memo, routine, inst.clone(), vec![]);
            assert!(ran.is_ok(), "{name}: {:?}", ran.err());
        };
        let mut declared = Declared::new();
        prepare.iter().for_each(|name| call(&mut s, name));
        let before = s.held_form(&inst.borrow().globals, &mut declared);
        call(&mut s, then);
        let after = s.held_form(&inst.borrow().globals, &mut declared);
        (before, after)
    }

    fn texts(form: &Form) -> Option<&Vec<String>> {
        form.as_ref().map(|f| &f.texts)
    }

    // A holder that another app only reads, or that stands still while rows are committed elsewhere, holds what it held
    // (review round 4 of PR 12594), however deep its values lie (review round 5).
    #[test]
    fn a_read_changes_nothing() {
        for (prepare, then) in [
            (&[][..], "ReadAll"),
            (&[], "CommitElsewhere"),
            (&["FillTemp", "AddToList", "BumpHelper"], "ReadAll"),
            (&["FillTemp", "AddToList", "BumpHelper"], "CommitElsewhere"),
            // Other is SingleInstance: what it holds is judged on its own.
            (&["BumpOther"], "BumpOther"),
            (&["Chain"], "ReadAll"),
            (&["Ring", "BumpHelper"], "ReadAll"),
            (&["Fill", "OutList", "OutXml", "OutJson"], "ReadAll"),
        ] {
            let (before, after) = forms(prepare, then);
            let (before, after) = (texts(&before), texts(&after));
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

    // A holder with no comparable form (here: its instance is in use) counts as changed, although nothing ran in between.
    #[test]
    fn a_holder_without_a_form_counts_as_changed() {
        let l = al_testkit::compile(SRC);
        let engine = crate::Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let memo = l.program.objects.iter().position(|o| o.name == "Memo").unwrap();
        let mut s = Session::new(engine);
        let inst = s.codeunit_instance(memo);
        let held = s.held_singles();
        assert_eq!(s.singles_changed_since(held), Some(BTreeSet::new()));
        let held = s.held_singles();
        let in_use = inst.borrow_mut();
        assert_eq!(s.singles_changed_since(held), Some([memo].into()));
        drop(in_use);
    }

    // Helper keeps Memo's own empty List: it holds what a new Helper declares, but an Add through either is seen by both.
    #[test]
    fn a_list_an_unused_instance_shares_is_no_unchanged_state() {
        let (before, after) = forms(&["ReadAll"], "ShareList");
        assert!(before.is_some() && before != after, "{:?}", texts(&after));
    }

    // Another codeunit that keeps a value can change it later without a call into its holder (review round 5 of PR 12594).
    #[test]
    fn an_outside_owner_of_any_kind_is_seen() {
        for then in [
            "OutList",
            "OutInner",
            "OutDictionary",
            "OutInstance",
            "OutTemp",
            "OutRef",
            "OutBuilder",
            "OutXml",
            "OutJson",
        ] {
            let (before, after) = forms(&["Fill"], then);
            assert!(before.is_some() && after.is_some() && before != after, "{then}");
        }
        // The same number of outside owners, of another List with equal content.
        let (before, after) = forms(&["OutList"], "OutOtherList");
        assert!(before.is_some() && after.is_some() && before != after);
    }
}
