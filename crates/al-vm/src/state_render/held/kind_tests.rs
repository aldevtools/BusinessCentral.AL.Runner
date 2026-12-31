//! Outside owners of the kinds the tests in `held.rs` do not share: each one changes the holder's form, so the holder
//! counts as changed and the second run keeps the refusal.

use super::{Declared, HeldForm};
use crate::Session;
use al_builtins::value::{DotNetKind, DotNetObject, LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;

const SRC: &str = r#"
table 50400 Row
{
    fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { } }
}
query 50401 Rows
{
    elements { dataitem(Row; Row) { column(Id; Id) { } } }
}
codeunit 50402 Outside
{
    SingleInstance = true;
    var Names: XmlNameTable; H: HttpHeaders;
    procedure TakeNames(P: XmlNamespaceManager) begin Names := P.NameTable(); end;
    procedure TakeHeaders(var P: HttpContent) begin P.GetHeaders(H); end;
}
codeunit 50403 Memo
{
    SingleInstance = true;
    var M: XmlNamespaceManager; C: HttpContent; Q: Query Rows; R: Record Row; K: Codeunit Outside;
    procedure Fill() begin M.AddNamespace('a', 'urn:a'); C.WriteFrom('x'); R.Id := 1; end;
    procedure OutNames() begin K.TakeNames(M); end;
    procedure OutHeaders() begin K.TakeHeaders(C); end;
}
"#;

struct Memo {
    session: Session,
    object: usize,
    instance: Rc<RefCell<al_builtins::value::Instance>>,
}

impl Memo {
    fn new() -> Memo {
        let l = al_testkit::compile(SRC);
        let engine = crate::Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let object = (l.program.objects.iter()).position(|o| o.name == "Memo").unwrap();
        let mut session = Session::new(engine);
        let instance = session.codeunit_instance(object);
        let mut memo = Memo {
            session,
            object,
            instance,
        };
        memo.call("Fill");
        memo
    }

    fn call(&mut self, name: &str) {
        let routines = &self.session.engine.program.objects[self.object].routines;
        let routine = routines.iter().position(|r| r.name == name).unwrap();
        let ran = self.session.call(self.object, routine, self.instance.clone(), vec![]);
        assert!(ran.is_ok(), "{name}: {:?}", ran.err());
    }

    fn form(&mut self, globals: Option<&[Value]>) -> Rc<HeldForm> {
        let instance = self.instance.borrow();
        let globals = globals.unwrap_or(&instance.globals);
        let form = self.session.held_form(globals, &mut Declared::new());
        form.expect("the holder has a form")
    }

    fn global(&self, wanted: fn(&Value) -> bool) -> Value {
        let instance = self.instance.borrow();
        let found = instance.globals.iter().find(|v| wanted(v));
        let all = &instance.globals;
        found.unwrap_or_else(|| panic!("no such global: {all:?}")).clone()
    }
}

// The XmlNameTable of a manager and the headers of an HttpContent are handles of their own, which another codeunit can
// keep without keeping the variable.
#[test]
fn an_outside_owner_of_a_handle_inside_a_value_is_seen() {
    for then in ["OutNames", "OutHeaders"] {
        let mut memo = Memo::new();
        let before = memo.form(None);
        assert!(before == memo.form(None), "{then}: a read is no change");
        memo.call(then);
        assert!(before != memo.form(None), "{then}");
    }
}

#[test]
fn an_outside_owner_of_a_query_or_http_content_is_seen() {
    for (kind, wanted) in [
        ("Query", (|v| matches!(v, Value::Query(_))) as fn(&Value) -> bool),
        (
            "HttpContent",
            |v| matches!(v, Value::Library(_, c) if matches!(*c.borrow(), LibraryValue::HttpContent(_))),
        ),
    ] {
        let mut memo = Memo::new();
        let before = memo.form(None);
        let outside = memo.global(wanted);
        assert!(before != memo.form(None), "{kind}");
        drop(outside);
        assert!(before == memo.form(None), "{kind}: the owner is gone");
    }
}

#[test]
fn an_outside_owner_of_a_blob_field_is_seen() {
    let mut memo = Memo::new();
    let before = memo.form(None);
    let Value::Record(record) = memo.global(|v| matches!(v, Value::Record(_))) else {
        panic!("Memo has a record");
    };
    let outside = (record.borrow().fields.iter())
        .find(|v| matches!(v, Value::Blob(_)))
        .expect("the record has a Blob field")
        .clone();
    drop(record);
    assert!(before != memo.form(None));
    drop(outside);
    assert!(before == memo.form(None), "the owner is gone");
}

// AL gives no way here to keep these, so the values are made by hand.
#[test]
fn an_outside_owner_of_an_array_a_blob_or_a_dotnet_state_is_seen() {
    let internal = DotNetKind::Internal {
        type_name: "System.Collections.Generic.Queue".into(),
        state: RefCell::new(vec![Value::Integer(1)]),
    };
    for value in [
        Value::Array(Rc::new(RefCell::new(vec![Value::Integer(1)]))),
        Value::Blob(Default::default()),
        Value::DotNet(Rc::new(DotNetObject::new(internal))),
    ] {
        let mut memo = Memo::new();
        let globals = [value];
        let before = memo.form(Some(&globals));
        let outside = globals[0].clone();
        assert!(before != memo.form(Some(&globals)), "{outside:?}");
    }
}
