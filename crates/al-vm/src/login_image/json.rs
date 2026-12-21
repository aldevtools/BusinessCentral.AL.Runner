//! A JSON tree (al-builtins `json.rs`: JsonObject, JsonArray, JsonToken and JsonValue are handles onto one node tree) in
//! the arena: each node of the tree is a library node, its children by node, its parent (a `Weak`) by node when it is
//! alive. A login that leaves a JsonObject in a SingleInstance global (corpus PR 1869, LoginA.al:139 `Json.Add('k', 1)`
//! in the holder its login fills) is imaged. One cell reached under two kinds, or both as a child of a tree and as a
//! value of its own (a token taken out of a tree that is held too), is deferred: the arena gives a node one kind.
//! Entry points: `Walker::json`, `Walker::json_kind`, `Maker::json`.

use super::NotImaged;
use super::arena::{Frozen, Node, NodeId};
use super::plain::Plain;
use super::freeze::{Holder, Walker, deferred};
use super::thaw::Maker;
use al_builtins::json::{Handle, JsonCell, JsonNode, Scalar};
use al_builtins::library_kind::LibraryKind;
use al_builtins::value::LibraryValue;
use std::collections::HashMap;
use std::mem::size_of;
use std::rc::Rc;

/// A JSON cell's content: its node with the children by node, its live parent by node, and its two marks.
#[derive(Debug)]
pub(crate) struct JsonFrozen {
    shape: Shape,
    parent: Option<NodeId>,
    unpinned: Option<&'static str>,
    unassigned_null: bool,
}

impl JsonFrozen {
    /// A tree node of `how` (`"object"` or `"array"`: its children are `kids`) under `parent`, for an image whose own JSON
    /// links are broken.
    #[cfg(test)]
    pub(super) fn plant(how: &str, kids: Vec<NodeId>, parent: Option<NodeId>) -> Self {
        let shape = match how {
            "object" => Shape::Object(kids.into_iter().map(|id| ("k".to_string(), id)).collect()),
            _ => Shape::Array(kids),
        };
        JsonFrozen {
            shape,
            parent,
            unpinned: None,
            unassigned_null: false,
        }
    }
}

#[derive(Debug)]
enum Shape {
    Object(Vec<(String, NodeId)>),
    Array(Vec<NodeId>),
    /// A typed AL value (`Scalar::Val`).
    Value(Frozen),
    Null,
    Undefined,
    Raw(String),
    Infinite {
        negative: bool,
    },
}

/// How the walk reached each JSON cell, by address: as a value of a kind (`Some`), or as a child of a tree (`None`).
pub(crate) type JsonKinds = HashMap<usize, Option<LibraryKind>>;

pub(crate) fn is_json(kind: &LibraryKind) -> bool {
    matches!(
        kind,
        LibraryKind::JsonObject | LibraryKind::JsonArray | LibraryKind::JsonToken | LibraryKind::JsonValue
    )
}

impl Walker<'_> {
    /// Notes that `cell` was reached as a value of `kind` (`Some`) or as a child of a tree (`None`); a cell of a JSON
    /// kind reached two ways is deferred (the module comment). A cell of another kind is not noted.
    pub(crate) fn json_kind(&mut self, kind: Option<&LibraryKind>, cell: &Handle, path: &str) -> Result<(), NotImaged> {
        if kind.is_some_and(|k| !is_json(k)) {
            return Ok(());
        }
        let key = Rc::as_ptr(cell) as usize;
        let now = kind.cloned();
        match self.json_kinds.insert(key, now.clone()) {
            Some(before) if before != now => Err(deferred(
                path,
                "JSON value reached as two kinds or both in a tree and on its own",
            )),
            _ => Ok(()),
        }
    }

    /// The content of a JSON cell; its children and its live parent are nodes.
    pub(crate) fn json(&mut self, c: &JsonCell, path: &str) -> Result<JsonFrozen, NotImaged> {
        let child = |w: &mut Self, h: &Handle, at: String| -> Result<NodeId, NotImaged> {
            w.json_kind(None, h, &at)?;
            Ok(w.handle(Holder::Library(LibraryKind::JsonToken, h.clone()), 1, at))
        };
        let shape = match &c.node {
            JsonNode::Object(entries) => {
                let mut out = Vec::with_capacity(entries.len());
                for (k, h) in entries {
                    out.push((k.clone(), child(self, h, format!("{path}, key {k}"))?));
                }
                Shape::Object(out)
            }
            JsonNode::Array(items) => {
                let mut out = Vec::with_capacity(items.len());
                for (i, h) in items.iter().enumerate() {
                    out.push(child(self, h, format!("{path}, item [{i}]"))?);
                }
                Shape::Array(out)
            }
            JsonNode::Scalar(Scalar::Val(v)) => Shape::Value(self.value(v, path)?),
            JsonNode::Scalar(Scalar::Null) => Shape::Null,
            JsonNode::Scalar(Scalar::Undefined) => Shape::Undefined,
            JsonNode::Scalar(Scalar::Raw(r)) => Shape::Raw(r.clone()),
            JsonNode::Scalar(Scalar::Infinite { negative }) => Shape::Infinite { negative: *negative },
        };
        // A `Weak` sight: no strong reference, and no kind (the parent's own sight gives it).
        let parent = (c.parent.as_ref().and_then(std::rc::Weak::upgrade))
            .map(|p| self.handle(Holder::Library(LibraryKind::JsonToken, p), 0, format!("{path}, parent")));
        Ok(JsonFrozen {
            shape,
            parent,
            unpinned: c.unpinned,
            unassigned_null: c.unassigned_null,
        })
    }

    /// Gives each JSON node reached as a value the kind it was reached as: a node is numbered on its first sight, which
    /// may have been as a child or a parent.
    pub(crate) fn json_node_kinds(&mut self) {
        for (&addr, kind) in &self.json_kinds {
            let (Some(kind), Some(&id)) = (kind, self.seen.get(&(Self::LIBRARY_SEEN, addr))) else {
                continue;
            };
            if let Node::Library(k, _) = &mut self.arena.nodes[id.0 as usize] {
                *k = kind.clone();
            }
        }
    }
}

impl JsonFrozen {
    /// The heap behind the node, for the image's size estimate (`size.rs`).
    pub(crate) fn heap_bytes(&self) -> usize {
        size_of::<JsonFrozen>()
            + match &self.shape {
                Shape::Object(entries) => entries
                    .iter()
                    .map(|(k, _)| size_of::<(String, NodeId)>() + k.len())
                    .sum(),
                Shape::Array(items) => items.len() * size_of::<NodeId>(),
                Shape::Value(v) => super::size::all(std::slice::from_ref(v)),
                Shape::Raw(r) => r.len(),
                Shape::Null | Shape::Undefined | Shape::Infinite { .. } => 0,
            }
    }
}

impl JsonFrozen {
    /// The nodes this node holds as children.
    fn children(&self) -> Vec<NodeId> {
        match &self.shape {
            Shape::Object(entries) => entries.iter().map(|&(_, id)| id).collect(),
            Shape::Array(items) => items.clone(),
            _ => Vec::new(),
        }
    }
}

/// `Some(what)` when the JSON links of `arena` are not a forest: a child link or a parent link that leads back to its own
/// node. A walk of a live session never writes one; a broken image does, and the JSON writer recurses over the children
/// and `Path()` over the parents without end (reviewer bot, PR 9497, round 5). The two directions are checked apart: a
/// node may be a child of its parent and name that parent as its own parent.
pub(super) fn cycle(arena: &super::arena::Arena) -> Option<&'static str> {
    let json = |id: NodeId| match arena.nodes.get(id.0 as usize) {
        Some(Node::Library(_, super::library::LibraryNode::Json(j))) => Some(j),
        _ => None,
    };
    type Direction = (&'static str, fn(&JsonFrozen) -> Vec<NodeId>);
    let directions: [Direction; 2] = [
        ("a JSON child link leads back to its own node", JsonFrozen::children),
        ("a JSON parent link leads back to its own node", |j| {
            j.parent.into_iter().collect()
        }),
    ];
    for (what, next) in directions {
        // 0 = not seen, 1 = on the current path, 2 = done; an explicit stack, as the cycle must not overflow ours.
        let mut state = vec![0u8; arena.nodes.len()];
        for start in 0..arena.nodes.len() {
            if json(NodeId(start as u32)).is_none() || state[start] != 0 {
                continue;
            }
            state[start] = 1;
            let mut stack = vec![(start, next(json(NodeId(start as u32)).unwrap()).into_iter())];
            while let Some((at, kids)) = stack.last_mut() {
                let at = *at;
                match kids.next() {
                    None => {
                        state[at] = 2;
                        stack.pop();
                    }
                    Some(kid) => {
                        let Some(j) = json(kid) else { continue };
                        match state[kid.0 as usize] {
                            1 => return Some(what),
                            0 => {
                                state[kid.0 as usize] = 1;
                                stack.push((kid.0 as usize, next(j).into_iter()));
                            }
                            _ => {}
                        }
                    }
                }
            }
        }
    }
    None
}

impl Maker<'_> {
    /// The JSON cell of `j`, every handle it names made already.
    pub(crate) fn json(&self, j: &JsonFrozen) -> LibraryValue {
        let node = match &j.shape {
            Shape::Object(entries) => JsonNode::Object(
                entries
                    .iter()
                    .map(|(k, id)| (k.clone(), self.json_handle(*id)))
                    .collect(),
            ),
            Shape::Array(items) => JsonNode::Array(items.iter().map(|id| self.json_handle(*id)).collect()),
            Shape::Value(v) => JsonNode::Scalar(Scalar::Val(self.value(v))),
            Shape::Null => JsonNode::Scalar(Scalar::Null),
            Shape::Undefined => JsonNode::Scalar(Scalar::Undefined),
            Shape::Raw(r) => JsonNode::Scalar(Scalar::Raw(r.clone())),
            Shape::Infinite { negative } => JsonNode::Scalar(Scalar::Infinite { negative: *negative }),
        };
        LibraryValue::Json(JsonCell {
            node,
            parent: j.parent.map(|id| Rc::downgrade(&self.json_handle(id))),
            unpinned: j.unpinned,
            unassigned_null: j.unassigned_null,
        })
    }
}

#[cfg(test)]
mod tests {
    use crate::login_image::NotImaged;
    use crate::{Engine, Session};

    const SRC: &str = r#"
codeunit 50120 JKeeper
{
    SingleInstance = true;
    var
        J: JsonObject; J2: JsonObject; T: JsonToken;

    procedure Fill()
    var Inner: JsonObject; Arr: JsonArray;
    begin
        J.Add('a', 1);
        Arr.Add('x'); Arr.Add(2.5);
        Inner.Add('arr', Arr);
        J.Add('o', Inner);
    end;
    procedure Share() begin J2 := J; end;
    procedure TakeToken() begin J.Get('o', T); end;
    procedure Read(): Text
    var Tok: JsonToken; Txt: Text;
    begin
        J.WriteTo(Txt);
        J.SelectToken('$.o.arr[1]', Tok);
        exit(Txt + '|' + Tok.Path() + '|' + Format(Tok.AsValue().AsDecimal()));
    end;
    procedure AddViaJ2() begin J2.Add('b', true); end;
    procedure Keys(): Text begin exit(Format(J.Keys().Count())); end;
}
"#;

    fn session() -> (Session, usize) {
        let l = al_testkit::compile(SRC);
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let at = engine.program.objects.iter().position(|o| o.name == "JKeeper").unwrap();
        (Session::new(engine), at)
    }

    fn call(s: &mut Session, at: usize, routine: &str) -> String {
        let ri = s.engine.program.objects[at]
            .routines
            .iter()
            .position(|r| r.name == routine)
            .unwrap();
        let inst = s.codeunit_instance(at);
        let (v, _) = s
            .call(at, ri, inst, vec![])
            .unwrap_or_else(|e| panic!("{routine}: {e:?}"));
        format!("{v:?}")
    }

    fn image(s: &mut Session) -> Result<crate::LoginImage, NotImaged> {
        s.commit_transaction();
        s.login_image(&crate::LoginBase::before_everything())
    }

    fn thaw(s: &Session, image: &crate::LoginImage) -> Session {
        let mut twin = Session::new(s.engine.clone());
        twin.thaw_login_image(image).expect("a new session takes the image");
        twin
    }

    #[test]
    fn a_json_tree_a_login_left_round_trips_with_its_paths() {
        let (mut s, at) = session();
        call(&mut s, at, "Fill");
        let image = image(&mut s).unwrap_or_else(|why| panic!("no image: {}", why.reason()));
        let ours = s.state_lines();
        let mut twin = thaw(&s, &image);
        assert_eq!(ours, twin.state_lines());
        assert_eq!(call(&mut s, at, "Read"), call(&mut twin, at, "Read"));
    }

    #[test]
    fn two_globals_holding_one_json_object_thaw_as_one_object() {
        let (mut s, at) = session();
        call(&mut s, at, "Fill");
        call(&mut s, at, "Share");
        let image = image(&mut s).unwrap_or_else(|why| panic!("no image: {}", why.reason()));
        let mut twin = thaw(&s, &image);
        let before = call(&mut twin, at, "Keys");
        call(&mut twin, at, "AddViaJ2");
        call(&mut s, at, "AddViaJ2");
        let after = call(&mut twin, at, "Keys");
        assert_ne!(before, after, "an Add through J2 is seen through J");
        assert_eq!(after, call(&mut s, at, "Keys"));
    }

    #[test]
    fn a_token_held_beside_the_tree_it_is_in_is_deferred() {
        let (mut s, at) = session();
        call(&mut s, at, "Fill");
        call(&mut s, at, "TakeToken");
        match image(&mut s) {
            Err(NotImaged::Value { what, .. }) => assert!(what.contains("(deferred)"), "{what}"),
            other => panic!("{:?}", other.map(|_| ()).map_err(|w| w.reason())),
        }
    }
}

impl super::LoginImage {
    /// Whether every JSON tree of the image is the shape a login's SingleInstance holder was measured with, read by a test
    /// of a later codeunit: a JsonObject with no parent whose children are Integer values (corpus:"ML T Hub
    /// Disabled"/T01_LoginAHolder#'json' reads `Json.Add('k', 1)` of the login, LoginA.al:139, with `Json.Contains('k')`:
    /// Yes, also corpus:"ML T Hub Function"/T01_LoginAHolder#'json', corpus:"ML T WS Function"/T01_LoginAHolder#'json',
    /// corpus:"ML T WS Disabled"/T01_LoginAHolder#'json'). A tree of another kind or shape, or an array, a token, a value
    /// of its own or a nested tree, is not.
    pub(crate) fn json_as_measured(&self) -> bool {
        use super::library::LibraryNode;
        let json = |id: NodeId| match self.arena.nodes.get(id.0 as usize) {
            Some(Node::Library(kind, LibraryNode::Json(j))) => Some((kind, j)),
            _ => None,
        };
        let integer = |id: NodeId| {
            json(id).is_some_and(|(_, j)| {
                j.parent.is_some() && matches!(&j.shape, Shape::Value(Frozen::Plain(Plain::Integer(_))))
            })
        };
        self.arena.nodes.iter().all(|n| match n {
            Node::Library(kind, LibraryNode::Json(j)) => match (&j.parent, &j.shape) {
                (None, Shape::Object(entries)) => {
                    *kind == LibraryKind::JsonObject && entries.iter().all(|&(_, id)| integer(id))
                }
                (Some(_), shape) => matches!(shape, Shape::Value(Frozen::Plain(Plain::Integer(_)))),
                _ => false,
            },
            _ => true,
        })
    }
}
