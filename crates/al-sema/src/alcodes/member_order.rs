//! The order of the members of an object body (al-runner issue 10375): AL0926 for a metadata section out of its place,
//! the three AL0104 of a table whose body does not start with `fields`, and the diagnostics of a property in a body
//! that takes no property or after a member that is not a property. Each major's own compiler is the evidence (AL 16.4
//! on BC 27, AL 17.0 on BC 28, AL 18.0 on BC 29). They give other codes only where a section is out of its place; BC
//! 27's AL0107 text is shorter, so the cases that run on it hold the start they share (4396, 4915).
//!
//! Sections (pinned must-not-compile 1376, and 1500, whose `@expect` stops before the message's last sentence; corpus PR
//! 1982 cases 4200-4320, every pair of a kind's list in the wrong order and every section twice in 4257-4305):
//! - After the properties, an object's metadata sections come in the order of its kind's list ([`ORDER`]), each at most
//!   once, before any `var`, `protected var`, trigger or procedure. The metadata part ends at the first of those code
//!   members, or at the first listed section that is not later in the list than the one before it (4200 actions before
//!   layout, 4206 layout twice, 4208 sections after var). From there every listed section is AL0926 at its keyword, in
//!   order or not (4209 layout and actions after a trigger, 4213 actions, layout, views). The keyword is matched in any
//!   case and named lowercase (4218).
//! - A request page of a report, report extension or xmlport has its own list, `layout, actions`, checked on its own
//!   when the request page itself is in its place (4229-4232, 4235, 4238). A request page that is AL0926 has its inner
//!   order left unchecked (4306 after var, 4308 after rendering, 4309 twice, 4310 after a procedure).
//! - A table body whose first member after the properties is not `fields` gives `'fields' expected`, `'{' expected` and
//!   `'}' expected` at that member, the `[` of an attributed procedure (4247); the member then takes its own place in the
//!   order (4241 fieldgroups, 4242 and 4249 keys, 4243 var, 4244 trigger, 1376 procedure). A body with no member after the
//!   properties gives the first two at its `}` and the third at the token after it, or at the end of the file (4245
//!   empty, 4246 properties only, 4307 the next object's keyword). A table extension needs no `fields` (4251-4253).
//! - AL0926 is BC 29's ([`al_version::section_order_al0926`]). On BC 27 and 28 the first section out of its place ends
//!   the object with AL0104 `'}' expected` and [`AL0198`] at its keyword instead (4780-4885, the twins of 4200-4310).
//!   Right after a var section those compilers read the section as a variable declaration, and every major's reads
//!   `fieldgroups` so ([`var_recovery`], 4930-5046; [`Walk::section_ends_object`]); AL0926 stays where that reading
//!   is not served. BC 27's compiler does not know `analysisviews` ([`al_version::analysisviews_is_a_section`]): first
//!   among the members it is a property it does not know, AL0124 (4256, 4311-4320, 5014, 5047-5049;
//!   [`Walk::analysisviews_as_property`]), after a section the pair (4255).
//!
//! Properties (corpus PR 1992 cases 4330-4658), in the object kinds of [`OBJECTS`], in the object's body and in the
//! bodies nested in it. The object body follows the member list of its kind ([`OBJECTS`]); each nested body follows the
//! [`Grammar`] measured for its keyword in its [`Context`]: the object kind, and whether it lies in the request page,
//! in a view or in neither ([`BODIES`]):
//! - A `no_properties` body takes no property: a property anywhere in it is AL0104 `'}' expected` and [`AL0198`] at
//!   its name (the pair), first (4422 layout, 4430 actions, 4436 views, ...) or late (4421, 4429, 4435, ...).
//! - The object body and a `properties_first` body take properties before their other members: a property after a
//!   member its list names is the pair (4330-4368 and 4632-4639 the object bodies, 4342 a quoted name, 4363 after an
//!   attributed procedure, 4369-4380, 4421-4513 and 4530-4595 the nested bodies, 4606-4616 a keyword under a second
//!   parent), each member one a case puts before a late property there.
//! - After the pair alc skips to the next object keyword, so it judges nothing more in the object: no later section,
//!   property or nested body (4337, 4343, 4344, 4411), and no property it skips is AL0124, AL0169, AL0335, AL0365 or
//!   a `Permissions` error ([`Unread`]: 4641-4644 the object's, 4654 an xmlport table element's `AutoCalcField`, 4655
//!   a query data item's `OrderBy` and `DataItemLink`, 4656 an action's value, 4658 a key's and an enum value's, 4657 an xmlport text attribute). The next object is judged as usual (4420, a second pair in a codeunit after it). Skipped
//!   text that only holds strings, comments and names gives the pair only (4527, 4528, 4529). Skipped text with a name
//!   that is an object keyword (`RunObject = page ...`, a `Codeunit` variable) gives more, which is not served, so the
//!   walk gives nothing more for the object.
//! - In a kind whose list names `Var`, a property right after the object body's var section, with only such
//!   properties between, is read as a variable declaration, and the body goes on (4402 two properties, 4405 protected
//!   var, 4406 an empty var, 4408 AL0926 after it, 4409 a pair after it, 4412-4419 the other kinds, 4640 and
//!   4645-4653 a var section after each listed member and a second var section; a trigger or a procedure between
//!   the var section and the property is the pair, 4632-4640 and 4645-4653). It is no property for AL0124, AL0169 or the `Permissions` check ([`Unread`], 4641-4644, 4656, 4658).
//!   What it gives depends on its value ([`read_as_variable`]): a literal gives AL0104 `':' expected`, AL0107 and
//!   AL0104 `';' expected` at its `=` (4396-4401); names give the same three, then AL0104 `':' expected` and AL0107 at
//!   its `;` (4514-4517, 4520-4523, 4526, 4596-4603); a text with a `Comment` or `Locked` (true or false) gives the
//!   three at each `=` (4518, 4519, 4524, 4525, 4604, 4605). Every one of these values gives the same in each other
//!   kind that lists `Var` (4624-4631, all 13 values in each). A name is any identifier but [`PARAM_NAME_KEYWORDS`],
//!   the access modifiers ([`MODIFIERS`]) and the object keywords ([`OBJECT_KEYWORDS`]). Every other keyword of the
//!   compiler's table reads as a name alone, first, in the middle and last in a list: 4620 holds each of those 110
//!   words alone, 4621 first, 4622 in the middle and 4623 last, every property after the one var section (4596-4603
//!   and 4617-4619 hold single words).
//! - After an AL0926 in a body, no property in the rest of that body or in a body nested there is judged, a property
//!   right after var included (4381-4389, 4392, 4395); an AL0926 in a request page leaves the report's own members
//!   judged (4393, 4394). The table AL0104 of a missing `fields` leave them judged (4356).
//! - The first trigger of an enum, an enum extension, a permission set or a permission set extension gives the pair at
//!   its keyword and ends the object (5505, 5506, 5508, 5509). A procedure or a var section ends it too: not served.
//!
//! [`Unread::stops_before`] is what the checks of triggers, ids and enum values ask: whether alc still reads there.
//!
//! Every other shape is not measured, and the walk gives nothing more for it and for the rest of its object, as before
//! this check: a late property in the object body after a member its kind's list does not name (a page's
//! analysisviews, a var section in an enum, an interface or a page customization, ...), a property after a member in
//! a nested body its context does not list (a key, a part, a column, an enum value's body, a rendering's layout, a
//! modify in a view's layout, a page customization view's layout, ...), a late property in a nested body after a
//! member its entry does not list (a part in a group, a modify in a page extension's layout, ...), any body nested in
//! one of those, a property after a
//! var section in a nested body, and any other value after the var section (a word alc reads otherwise, a text with
//! both a `Comment` and `Locked`, a permission set, a sorting, a date, a negative decimal, ...). Such a property stays
//! a property for the other checks. Sections a list does not name are left alone, and so are object kinds without a
//! row (profile, permission set, entitlement, dotnet). Like every check here, the position is one of the parsed text,
//! which is off after a report's dataset column (al-runner issue 8083).

use super::trigger_names::NO_TRIGGERS;
use super::{IDENTIFIER_EXPECTED, PARAM_NAME_KEYWORDS, push, var_recovery};
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::{SyntaxKind, SyntaxNode, SyntaxToken, ast};
use std::ops::ControlFlow;

/// The section order of each object kind the probes measured, by the keyword alc names in the message. Not
/// `ObjKind`: it has no page customization, and the word must be the keyword.
const ORDER: &[(&str, &[&str])] = &[
    ("page", PAGE),
    ("pageextension", PAGE),
    ("pagecustomization", PAGE),
    ("report", REPORT),
    ("reportextension", REPORT),
    ("table", TABLE),
    ("tableextension", TABLE),
    ("xmlport", &["schema", "requestpage"]),
    ("query", &["elements"]),
];
const PAGE: &[&str] = &["layout", "actions", "views", "analysisviews"];
const REPORT: &[&str] = &["dataset", "requestpage", "rendering", "labels"];
const TABLE: &[&str] = &["fields", "keys", "fieldgroups"];
const REQUEST_PAGE: &[&str] = &["layout", "actions"];

/// A member of a body that is not a property: a section by its keyword, a var section (`protected var` included), a
/// trigger or a procedure.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Member<'k> {
    Section(&'k str),
    Var,
    Trigger,
    Procedure,
}
use Member::{Procedure, Section, Trigger, Var};

/// The object kinds the probes measured and, for each, the members a case puts before a late property in its object
/// body; any other member there ends the walk with nothing given. `Var` listed means a property right after the var
/// section is read as a variable declaration, after each other listed member before the var section too, and that a
/// trigger, a procedure or a second var section between the var section and a property is measured as well.
const OBJECTS: &[(&str, &[Member<'static>])] = &[
    // layout 4330, actions 4331, views 4332, trigger 4333, procedure 4334. Var: right after it 4396-4408 (4405
    // protected), 4514-4526, 4596-4605, 4617-4623; after layout 4404, after actions, views, a trigger or a second var
    // 4645, after a procedure 4410; a procedure between 4409, a trigger between 4645. analysisviews: no case.
    (
        "page",
        &[
            Section("layout"),
            Section("actions"),
            Section("views"),
            Trigger,
            Procedure,
            Var,
        ],
    ),
    // layout 4345; actions, views, trigger, procedure 4632. Var: right after it 4417, 4629; after a procedure and a
    // procedure between 4632; after layout, actions, views, a trigger or a second var, a trigger between, protected
    // 4646.
    (
        "pageextension",
        &[
            Section("layout"),
            Section("actions"),
            Section("views"),
            Trigger,
            Procedure,
            Var,
        ],
    ),
    // layout 4346; actions, views 4633.
    (
        "pagecustomization",
        &[Section("layout"), Section("actions"), Section("views")],
    ),
    // dataset 4347, labels 4348, rendering 4350; requestpage, trigger, procedure 4634. Var: right after it 4414, 4626;
    // after a procedure and a procedure between 4634; after requestpage, rendering, labels, a trigger or a second
    // var, a trigger between, protected 4647.
    (
        "report",
        &[
            Section("dataset"),
            Section("requestpage"),
            Section("rendering"),
            Section("labels"),
            Trigger,
            Procedure,
            Var,
        ],
    ),
    // dataset 4351; requestpage, rendering, labels, trigger, procedure 4635. Var: right after it 4418, 4630; after a
    // procedure and a procedure between 4635; after dataset, requestpage, rendering, labels, a trigger or a second
    // var, a trigger between, protected 4648.
    (
        "reportextension",
        &[
            Section("dataset"),
            Section("requestpage"),
            Section("rendering"),
            Section("labels"),
            Trigger,
            Procedure,
            Var,
        ],
    ),
    // fields 4354, keys 4353, procedure 4355; fieldgroups, trigger 4636. Var: right after it (after fields) 4413,
    // 4625; after a procedure and a procedure between 4636; after keys, fieldgroups, a trigger or a second var, a
    // trigger between, protected 4649.
    (
        "table",
        &[
            Section("fields"),
            Section("keys"),
            Section("fieldgroups"),
            Trigger,
            Procedure,
            Var,
        ],
    ),
    // fields 4357; keys, fieldgroups, trigger, procedure 4637. Var: right after it 4416, 4628; after a procedure and
    // a procedure between 4637; after fields, keys, fieldgroups, a trigger or a second var, a trigger between,
    // protected 4650.
    (
        "tableextension",
        &[
            Section("fields"),
            Section("keys"),
            Section("fieldgroups"),
            Trigger,
            Procedure,
            Var,
        ],
    ),
    // schema 4358; requestpage, trigger, procedure 4638. Var: right after it (after schema) 4419, 4631; after a
    // procedure and a procedure between 4638; after requestpage, a trigger or a second var, a trigger between,
    // protected 4651.
    (
        "xmlport",
        &[Section("schema"), Section("requestpage"), Trigger, Procedure, Var],
    ),
    // elements 4360; trigger, procedure 4639. Var: right after it (after elements) 4415, 4627; after a procedure and
    // a procedure between 4639; after a trigger or a second var, a trigger between, protected 4652.
    ("query", &[Section("elements"), Trigger, Procedure, Var]),
    // procedure 4361 (attributed 4363), trigger 4362. Var: right after it 4412, 4624; after a procedure and a
    // procedure between 4640; after a trigger or a second var, a trigger between, protected 4653.
    ("codeunit", &[Trigger, Procedure, Var]),
    // value 4364.
    ("enum", &[Section("value")]),
    // value 4365.
    ("enumextension", &[Section("value")]),
    // procedure 4366; trigger: 6359 of corpus PR 2960.
    ("interface", &[Procedure, Trigger]),
    // The first trigger ends these two ([`NO_TRIGGERS`]); no other member is measured before a late property.
    ("permissionset", &[]),
    ("permissionsetextension", &[]),
    // event 4367, procedure 4368.
    ("controladdin", &[Section("event"), Procedure]),
];

/// The part of an object a nested body lies in. A request page and a view each hold their own grammar: their
/// `layout` is another one than the object's.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Part {
    /// Outside any request page or view.
    Object,
    /// In the object's request page.
    RequestPage,
    /// In a view of a page, page extension or page customization.
    View,
}

/// Where a nested body lies: the object kind and the part of the object.
#[derive(Clone, Copy, PartialEq, Eq)]
struct Context<'k> {
    kind: &'k str,
    part: Part,
}

/// A body keyword and the members a case puts before a late property in its body.
type Entry = (&'static str, &'static [Member<'static>]);

/// The nested bodies the probes measured in one context.
struct Bodies {
    context: Context<'static>,
    /// The keywords whose body takes no property, first or late.
    no_properties: &'static [Entry],
    /// The keywords whose body takes properties before its other members.
    properties_first: &'static [Entry],
}

/// The members of a request page measured before a late property, the same in a report, a report extension and an
/// xmlport: a trigger, actions, and a var section with a trigger after it are 6356-6358 of corpus PR 2960.
const REQUEST_PAGE_MEMBERS: &[Member<'static>] = &[Section("layout"), Section("actions"), Trigger, Var];

/// Every measured context. Each entry cites its cases: the property late after each member it lists, and for
/// `no_properties` also first (`first`), in a body of that keyword at any depth of the context. The parent is not part
/// of the context: a body under a parent is a chain of two measured steps, the parent's body and its own, which rule 3
/// of CLAUDE.md counts as measured; each keyword measured under a second parent gives the same there (4512, 4513,
/// 4606-4616). A keyword a context does not list, or a member an entry does not list before a late property, is not
/// measured there, and neither is any body nested in an unmeasured one (a `field` under a page extension's `grid`).
const BODIES: &[Bodies] = &[
    Bodies {
        context: Context {
            kind: "page",
            part: Part::Object,
        },
        // layout: area 4421, first 4422; actions: area 4429, action 4512 (a cuegroup's), first 4430, 4513; views: view
        // 4435, first 4436.
        no_properties: &[
            ("layout", &[Section("area")]),
            ("actions", &[Section("area"), Section("action")]),
            ("views", &[Section("view")]),
        ],
        // area: field 4371, action 4431, actionref 4434; group: field 4423, action 4432; repeater: field 4424; cuegroup:
        // field 4425; grid: field 4426; fixed: group 4427; usercontrol: trigger 4428; field: trigger 4369, 4372;
        // action: trigger 4370; fileuploadaction: trigger 4433; view: layout 4437.
        properties_first: &[
            ("area", &[Section("field"), Section("action"), Section("actionref")]),
            ("group", &[Section("field"), Section("action")]),
            ("repeater", &[Section("field")]),
            ("cuegroup", &[Section("field")]),
            ("grid", &[Section("field")]),
            ("fixed", &[Section("group")]),
            ("usercontrol", &[Trigger]),
            ("field", &[Trigger]),
            ("action", &[Trigger]),
            ("fileuploadaction", &[Trigger]),
            ("view", &[Section("layout")]),
        ],
    },
    Bodies {
        context: Context {
            kind: "pageextension",
            part: Part::Object,
        },
        // layout: addlast 4440, first 4441; actions: addlast 4450, action 4615 (a cuegroup's), first 4451, 4616; views:
        // addlast 4455, first 4456; addafter: field 4442, action 4452, view 4550, first 4443, 4453, 4551; addbefore:
        // field 4444, action 4544, view 4552, first 4445, 4545, 4553; addfirst: field 4446, action 4542, view 4548,
        // first 4447, 4543, 4549; addlast: field 4448, action 4540, view 4457, first 4449, 4541, 4458.
        no_properties: &[
            ("layout", &[Section("addlast")]),
            ("actions", &[Section("addlast"), Section("action")]),
            ("views", &[Section("addlast")]),
            ("addafter", &[Section("field"), Section("action"), Section("view")]),
            ("addbefore", &[Section("field"), Section("action"), Section("view")]),
            ("addfirst", &[Section("field"), Section("action"), Section("view")]),
            ("addlast", &[Section("field"), Section("action"), Section("view")]),
        ],
        // modify: trigger 4379, 4454, 4556; field: trigger 4530-4533, 4535; group: field 4534, action 4546; cuegroup:
        // field 4614; action: trigger 4536-4539; view: layout 4547.
        properties_first: &[
            ("modify", &[Trigger]),
            ("field", &[Trigger]),
            ("group", &[Section("field"), Section("action")]),
            ("cuegroup", &[Section("field")]),
            ("action", &[Trigger]),
            ("view", &[Section("layout")]),
        ],
    },
    Bodies {
        context: Context {
            kind: "pagecustomization",
            part: Part::Object,
        },
        // layout: modify 4459, first 4460; actions: modify 4461, first 4462; views: addlast 4557, first 4558; addlast:
        // view 4559, first 4560, 4612 (a layout's), 4613 (an actions').
        no_properties: &[
            ("layout", &[Section("modify")]),
            ("actions", &[Section("modify")]),
            ("views", &[Section("addlast")]),
            ("addlast", &[Section("view")]),
        ],
        // view: layout 4561.
        properties_first: &[("view", &[Section("layout")])],
    },
    Bodies {
        context: Context {
            kind: "page",
            part: Part::View,
        },
        // layout: modify 4438, first 4439.
        no_properties: &[("layout", &[Section("modify")])],
        properties_first: &[],
    },
    Bodies {
        context: Context {
            kind: "pageextension",
            part: Part::View,
        },
        // layout: modify 4554, first 4555.
        no_properties: &[("layout", &[Section("modify")])],
        properties_first: &[],
    },
    Bodies {
        context: Context {
            kind: "report",
            part: Part::Object,
        },
        // dataset: dataitem 4463, first 4464; rendering: layout 4475, first 4476.
        no_properties: &[("dataset", &[Section("dataitem")]), ("rendering", &[Section("layout")])],
        // requestpage: layout 4349, the rest [`REQUEST_PAGE_MEMBERS`]; dataitem: column 4375, trigger 4465, dataitem 4466.
        properties_first: &[
            ("requestpage", REQUEST_PAGE_MEMBERS),
            ("dataitem", &[Section("column"), Trigger, Section("dataitem")]),
        ],
    },
    Bodies {
        context: Context {
            kind: "report",
            part: Part::RequestPage,
        },
        // layout: area 4467, first 4468; actions: area 4471, first 4472.
        no_properties: &[("layout", &[Section("area")]), ("actions", &[Section("area")])],
        // area: field 4469, action 4473; group: field 4470, action 4595; field: trigger 4376; action: trigger 4474.
        properties_first: &[
            ("area", &[Section("field"), Section("action")]),
            ("group", &[Section("field"), Section("action")]),
            ("field", &[Trigger]),
            ("action", &[Trigger]),
        ],
    },
    Bodies {
        context: Context {
            kind: "reportextension",
            part: Part::Object,
        },
        // dataset: add 4477, first 4478; rendering: layout 4488, first 4489; add: column 4479, first 4480; addlast:
        // dataitem 4481, first 4482; addfirst: dataitem 4564, first 4565; addafter: dataitem 4566, first 4567;
        // addbefore: dataitem 4568, first 4569.
        no_properties: &[
            ("dataset", &[Section("add")]),
            ("rendering", &[Section("layout")]),
            ("add", &[Section("column")]),
            ("addlast", &[Section("dataitem")]),
            ("addfirst", &[Section("dataitem")]),
            ("addafter", &[Section("dataitem")]),
            ("addbefore", &[Section("dataitem")]),
        ],
        // requestpage: layout 4352, the rest [`REQUEST_PAGE_MEMBERS`]; modify: trigger 4483; dataitem: trigger 4562,
        // dataitem 4563.
        properties_first: &[
            ("requestpage", REQUEST_PAGE_MEMBERS),
            ("modify", &[Trigger]),
            ("dataitem", &[Trigger, Section("dataitem")]),
        ],
    },
    Bodies {
        context: Context {
            kind: "reportextension",
            part: Part::RequestPage,
        },
        // layout: addlast 4484, first 4485; actions: addlast 4579, first 4580; addlast: field 4486, action 4581, first
        // 4487, 4582; addafter: field 4572, action 4584, first 4573, 4585; addfirst: field 4574, action 4606, first
        // 4575, 4607; addbefore: field 4576, action 4608, first 4577, 4609.
        no_properties: &[
            ("layout", &[Section("addlast")]),
            ("actions", &[Section("addlast")]),
            ("addlast", &[Section("field"), Section("action")]),
            ("addafter", &[Section("field"), Section("action")]),
            ("addfirst", &[Section("field"), Section("action")]),
            ("addbefore", &[Section("field"), Section("action")]),
        ],
        // field: trigger 4570; group: field 4571, action 4611; modify: trigger 4578, 4610; action: trigger 4583.
        properties_first: &[
            ("field", &[Trigger]),
            ("group", &[Section("field"), Section("action")]),
            ("modify", &[Trigger]),
            ("action", &[Trigger]),
        ],
    },
    Bodies {
        context: Context {
            kind: "table",
            part: Part::Object,
        },
        // fields: field 4374, first 4511; keys: key 4490, first 4491; fieldgroups: fieldgroup 4492, first 4493.
        no_properties: &[
            ("fields", &[Section("field")]),
            ("keys", &[Section("key")]),
            ("fieldgroups", &[Section("fieldgroup")]),
        ],
        // field: trigger 4373.
        properties_first: &[("field", &[Trigger])],
    },
    Bodies {
        context: Context {
            kind: "tableextension",
            part: Part::Object,
        },
        // fields: field 4494, first 4495; keys: key 4497, first 4498; fieldgroups: addlast 4499, first 4500.
        no_properties: &[
            ("fields", &[Section("field")]),
            ("keys", &[Section("key")]),
            ("fieldgroups", &[Section("addlast")]),
        ],
        // field: trigger 4496; modify: trigger 4380.
        properties_first: &[("field", &[Trigger]), ("modify", &[Trigger])],
    },
    Bodies {
        context: Context {
            kind: "xmlport",
            part: Part::Object,
        },
        // schema: textelement 4501, first 4502.
        no_properties: &[("schema", &[Section("textelement")])],
        // requestpage: layout 4359, 4593, the rest [`REQUEST_PAGE_MEMBERS`]; tableelement: fieldelement 4377;
        // textelement: tableelement 4503; fieldelement: trigger 4504; fieldattribute: trigger 4505; textattribute:
        // trigger 4510.
        properties_first: &[
            ("requestpage", REQUEST_PAGE_MEMBERS),
            ("tableelement", &[Section("fieldelement")]),
            ("textelement", &[Section("tableelement")]),
            ("fieldelement", &[Trigger]),
            ("fieldattribute", &[Trigger]),
            ("textattribute", &[Trigger]),
        ],
    },
    Bodies {
        context: Context {
            kind: "xmlport",
            part: Part::RequestPage,
        },
        // layout: area 4506, first 4507; actions: area 4589, first 4590.
        no_properties: &[("layout", &[Section("area")]), ("actions", &[Section("area")])],
        // area: field 4586, action 4591; group: field 4587, action 4594; field: trigger 4588; action: trigger 4592.
        properties_first: &[
            ("area", &[Section("field"), Section("action")]),
            ("group", &[Section("field"), Section("action")]),
            ("field", &[Trigger]),
            ("action", &[Trigger]),
        ],
    },
    Bodies {
        context: Context {
            kind: "query",
            part: Part::Object,
        },
        // elements: dataitem 4508, first 4509.
        no_properties: &[("elements", &[Section("dataitem")])],
        // dataitem: column 4378.
        properties_first: &[("dataitem", &[Section("column")])],
    },
];

/// The access modifiers. With [`PARAM_NAME_KEYWORDS`] they are the words of the compiler's keyword table that cases
/// 4620-4623 leave out; a value holding one is left unchecked in every position.
const MODIFIERS: &[&str] = &["internal", "local", "protected"];

/// Where a body takes properties, as measured for its object kind ([`OBJECTS`]) or for its keyword in its context
/// ([`BODIES`]). The list a variant holds names the members a case puts before a late property there.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Grammar {
    /// No property at all.
    NoProperties(&'static [Member<'static>]),
    /// Properties before the other members: the object body and the `properties_first` keywords.
    PropertiesFirst(&'static [Member<'static>]),
    /// Not measured: a late property ends the walk with nothing given.
    Unmeasured,
}

impl Grammar {
    /// Whether a case puts `member` before a late property in a body of this grammar.
    fn measured_after(self, member: Member) -> bool {
        match self {
            Grammar::NoProperties(after) | Grammar::PropertiesFirst(after) => after.contains(&member),
            Grammar::Unmeasured => false,
        }
    }
}

/// The grammar of the body of section `keyword` in `context`.
fn grammar(context: Context, keyword: &str) -> Grammar {
    let Some(bodies) = BODIES.iter().find(|b| b.context == context) else {
        return Grammar::Unmeasured;
    };
    let find = |entries: &[Entry]| entries.iter().find(|(k, _)| *k == keyword).map(|&(_, after)| after);
    if let Some(after) = find(bodies.no_properties) {
        Grammar::NoProperties(after)
    } else if let Some(after) = find(bodies.properties_first) {
        Grammar::PropertiesFirst(after)
    } else {
        Grammar::Unmeasured
    }
}

/// Where a walk over a body's members stands.
#[derive(Clone, Copy, PartialEq, Eq)]
enum State {
    /// Only properties so far.
    Properties,
    /// The last member that is not a property was a var section.
    AfterVar,
    /// The last member that is not a property was a section, trigger or procedure, and every one so far is measured
    /// before a late property in this body.
    AfterMember,
    /// A member no case puts before a late property in this body was seen: a late property ends the walk with nothing
    /// given.
    AfterUnmeasured,
    /// An AL0926 was given in this body: no property after it is judged.
    Misplaced,
}

impl State {
    /// The state after `member` of a body of `grammar`.
    fn after(self, grammar: Grammar, member: Member) -> State {
        match self {
            State::Misplaced | State::AfterUnmeasured => self,
            _ if !grammar.measured_after(member) => State::AfterUnmeasured,
            _ if member == Var => State::AfterVar,
            _ => State::AfterMember,
        }
    }
}

/// A body the walk enters: `keyword` names the object kind or the section (and the AL0926 message), `list` is its
/// section order, `grammar` the properties it takes, and `context` where it lies (its row in [`BODIES`]).
struct Body<'k> {
    keyword: &'k str,
    list: &'static [&'static str],
    grammar: Grammar,
    context: Context<'k>,
}

/// The text alc gives, with AL0104 `'}' expected`, at a property after a member that is not a property (4330).
pub(super) const AL0198: &str = "Expected one of the application object keywords (table, tableextension, page, pageextension, pagecustomization, profile, profileextension, codeunit, report, reportextension, xmlport, query, controladdin, dotnet, enum, enumextension, interface, permissionset, permissionsetextension, entitlement)";

/// The object keywords, the list of [`AL0198`] (a test holds the two equal).
pub(super) const OBJECT_KEYWORDS: &[&str] = &[
    "table",
    "tableextension",
    "page",
    "pageextension",
    "pagecustomization",
    "profile",
    "profileextension",
    "codeunit",
    "report",
    "reportextension",
    "xmlport",
    "query",
    "controladdin",
    "dotnet",
    "enum",
    "enumextension",
    "interface",
    "permissionset",
    "permissionsetextension",
    "entitlement",
];

/// What alc does not read in an object, by position, which no other check judges: a property right after the var
/// section that is read as a variable declaration, and every member from a pair on, a property or a section, nested
/// ones included, which alc skips with the rest of the object. A foreign property gives no AL0124 there, a
/// `Permissions` value no `'tabledata' expected` (4641-4644), an xmlport table element's `AutoCalcField` and a query
/// data item's `OrderBy` no AL0124 and its `DataItemLink` no AL0365 (4654, 4655), a value that is none of the
/// property's values no AL0169 (4656, 4658), and a text attribute alc skips no AL0335 (4657). A shape the walk leaves
/// unchecked records nothing, so the other checks judge it as before.
#[derive(Default)]
pub(crate) struct Unread {
    /// Where each property read as a variable declaration starts.
    variables: Vec<usize>,
    /// Where the member of the first pair starts: a property, a section, or a trigger of a kind without triggers.
    from: Option<usize>,
    /// Each section with an AL0926, to the end of the body it lies in: alc goes on after that body, so a request page
    /// with one leaves the report's own members read.
    misplaced: Vec<std::ops::Range<usize>>,
    /// Where the first member starts at which the walk ends, or alc's reading does, and the walk gives nothing: no
    /// check serves what alc gives there. Only [`Unread::stops_before`] reads it.
    unserved: Option<usize>,
}

impl Unread {
    /// Whether alc judges no property that starts where `node` starts, in a table extension: [`Unread::covers`], and any
    /// from an AL0926 to the end of its body (corpus pull request 2689: must-not-compile 5440). The checks that existed
    /// before it do not ask this: no case has their diagnostics after an AL0926.
    pub(super) fn covers_after_misplaced(&self, node: &SyntaxNode) -> bool {
        let at: usize = node.text_range().start().into();
        self.covers(node) || self.misplaced.iter().any(|skipped| skipped.contains(&at))
    }

    /// Whether alc stops reading the object, or may stop, before what starts where `node` starts. The checks of the
    /// members' own syntax (a trigger's name, an enum value's number) judge nothing there.
    pub(super) fn stops_before(&self, node: &SyntaxNode) -> bool {
        let at: usize = node.text_range().start().into();
        self.covers_after_misplaced(node) || self.unserved.is_some_and(|from| at >= from)
    }

    /// Whether alc does not read what starts where `node` starts, by position only: a property read as a variable
    /// declaration, or any member from the first pair's property on, a property or a section (the text attribute of
    /// 4657).
    pub(crate) fn covers(&self, node: &SyntaxNode) -> bool {
        let at = node.text_range().start().into();
        self.variables.contains(&at) || self.from.is_some_and(|from| at >= from)
    }
}

/// The member-order diagnostics of object `oi`, and what alc does not read in it.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) -> Unread {
    // Until corpus pull requests 1982 and 1992 are pinned. A compile refusal ends before any test runs, so it carries
    // no flagged-pass mark; naming the entries here makes their deletion at the pin lead to this check.
    let _rests_on = [Assumption::SectionOrder, Assumption::PropertyAfterSection];
    let kind = obj.kind();
    let (Some(&(_, after)), Some(body)) = (OBJECTS.iter().find(|(k, _)| *k == kind), obj.body()) else {
        return Unread::default();
    };
    let list = ORDER
        .iter()
        .find(|(k, _)| *k == kind)
        .map_or(&[][..], |&(_, list)| list);
    let mut walk = Walk {
        ws,
        file: ws.objects[oi].file,
        unread: Unread::default(),
    };
    if kind == "table" {
        walk.missing_fields(&body, out);
    }
    let top = Body {
        keyword: &kind,
        list,
        grammar: Grammar::PropertiesFirst(after),
        context: Context {
            kind: &kind,
            part: Part::Object,
        },
    };
    let _ = walk.members(&top, &body, out);
    walk.unread
}

/// Puts `others`, the errors of an object's members that alc reads, into the walk's diagnostics `order` as alc gives
/// them: by position, two at one position in the order they came.
pub(super) fn merge(order: &mut Vec<Diagnostic>, mut others: Vec<Diagnostic>) {
    others.sort_by_key(|d| d.offset);
    for d in others {
        let at = order.iter().position(|o| o.offset > d.offset).unwrap_or(order.len());
        order.insert(at, d);
    }
}

/// One object's file, for the diagnostics of a walk over its bodies, and what the walk finds alc does not read.
struct Walk<'a> {
    ws: &'a Workspace,
    file: usize,
    unread: Unread,
}

impl Walk<'_> {
    /// Diagnostic `code` with `message` at byte `at` of the object's file.
    fn push(&self, at: usize, code: &'static str, message: String, out: &mut Vec<Diagnostic>) {
        push(out, self.ws, self.file, at, code, message);
    }

    /// The members of `body` in order: AL0926 for a section of its list out of its place, and the diagnostics of a
    /// property its grammar does not take there. Nested bodies are walked in turn, a request page in its place against
    /// [`REQUEST_PAGE`] and every other one with no list. Breaks at a property that ends the object for alc, and at a
    /// shape no case measures.
    fn members(&mut self, body: &Body, node: &SyntaxNode, out: &mut Vec<Diagnostic>) -> ControlFlow<()> {
        // `last`: the place in the list of the last section in its place, or past the list once the metadata part ended.
        let (mut last, mut state) = (None, State::Properties);
        for member in node.children() {
            match member.kind() {
                SyntaxKind::Property => match (state, body.grammar) {
                    (State::Misplaced, _) | (State::Properties, Grammar::PropertiesFirst(_) | Grammar::Unmeasured) => {}
                    (State::AfterUnmeasured, _) => return self.unserved(&member),
                    (_, Grammar::NoProperties(_)) | (State::AfterMember, _) => {
                        if self.ends_object(&member, out) {
                            return ControlFlow::Break(());
                        }
                        return self.unserved(&member);
                    }
                    // Only the object's own var section: no case holds a property right after one of a request page.
                    (State::AfterVar, Grammar::PropertiesFirst(_)) if body.keyword != "requestpage" => {
                        if self.read_as_variable(&member, out).is_break() {
                            return self.unserved(&member);
                        }
                    }
                    (State::AfterVar, _) => return self.unserved(&member),
                },
                _ if is_code_member(&member) => {
                    // The routine the workspace spliced in after a report column is no member of the author's (4375).
                    if self.ws.is_synthetic_at(self.file, member.text_range().start().into()) {
                        continue;
                    }
                    // A kind without triggers ends at its first one, whatever stood before it (5505, 5506, 5508, 5509).
                    // It ends at a procedure and a var section too, which no check serves: a trigger after one gives
                    // nothing.
                    if NO_TRIGGERS.contains(&body.keyword) {
                        let served = member.kind() == SyntaxKind::Trigger && self.unread.unserved.is_none();
                        if served && self.ends_object(&member, out) {
                            return ControlFlow::Break(());
                        }
                        let _ = self.unserved(&member);
                    }
                    last = Some(body.list.len());
                    let code = match member.kind() {
                        SyntaxKind::VarSection => Var,
                        SyntaxKind::Trigger => Trigger,
                        _ => Procedure,
                    };
                    state = state.after(body.grammar, code);
                }
                SyntaxKind::Section => {
                    let Some(section) = ast::Section::cast(member.clone()) else {
                        continue;
                    };
                    let name = section.name().to_ascii_lowercase();
                    // BC 27's compiler does not know analysisviews and reads it as a property (4255, 4256, 4311-4320,
                    // 5014, 5047-5049); after a var section it is a declaration, which the order below hands to
                    // var_recovery.
                    if name == "analysisviews" && !al_version::analysisviews_is_a_section(self.ws.bc_major()).value {
                        match (state, body.grammar) {
                            (State::Properties, Grammar::PropertiesFirst(_))
                                if self.analysisviews_as_property(&member, out) =>
                            {
                                return ControlFlow::Break(());
                            }
                            (State::AfterMember, _) if self.ends_object(&member, out) => return ControlFlow::Break(()),
                            // Where neither reading is served, the section order below judges it, as on BC 28.
                            _ => {}
                        }
                    }
                    let at = body.list.iter().position(|s| *s == name);
                    if let Some(at) = at {
                        if last.is_some_and(|l| at <= l) {
                            if state != State::Misplaced && self.section_ends_object(&name, &member, out) {
                                return ControlFlow::Break(());
                            }
                            (last, state) = (Some(body.list.len()), State::Misplaced);
                            let message = format!(
                                "The '{name}' section is not valid here. In a {} object, the expected section order is: {}. Metadata sections must appear before var declarations, triggers, and procedures.",
                                body.keyword,
                                body.list.join(", ")
                            );
                            let body_end = node.text_range().end().into();
                            self.unread.misplaced.push(start_of(&member)..body_end);
                            self.push(start_of(&member), "AL0926", message, out);
                            continue;
                        }
                        last = Some(at);
                    }
                    if state == State::Misplaced {
                        continue;
                    }
                    state = state.after(body.grammar, Section(&name));
                    if let Some(inner) = section.body() {
                        let nested = Body {
                            keyword: &name,
                            list: if at.is_some() && name == "requestpage" {
                                REQUEST_PAGE
                            } else {
                                &[]
                            },
                            // A body under a parent no case measures is unmeasured too: rule 3's chain needs each step.
                            grammar: match body.grammar {
                                Grammar::Unmeasured => Grammar::Unmeasured,
                                _ => grammar(body.context, &name),
                            },
                            context: Context {
                                part: match name.as_str() {
                                    "requestpage" => Part::RequestPage,
                                    "view" => Part::View,
                                    _ => body.context.part,
                                },
                                ..body.context
                            },
                        };
                        self.members(&nested, &inner, out)?;
                    }
                }
                _ => {}
            }
        }
        ControlFlow::Continue(())
    }

    /// Ends the walk at `member` with nothing given ([`Unread::stops_before`]).
    fn unserved(&mut self, member: &SyntaxNode) -> ControlFlow<()> {
        self.unread.unserved.get_or_insert(member.text_range().start().into());
        ControlFlow::Break(())
    }

    /// AL0104 `'}' expected` and AL0198 at the start of `member`, a property its body does not take there, a section
    /// out of its place or a trigger of a kind without triggers, unless the text alc skips after it holds an object
    /// keyword, which no case serves. Whether it gave them.
    fn ends_object(&mut self, member: &SyntaxNode, out: &mut Vec<Diagnostic>) -> bool {
        if skips_an_object_keyword(member) {
            return false;
        }
        self.unread.from = Some(member.text_range().start().into());
        let at = start_of(member);
        self.push(at, "AL0104", "Syntax error, '}' expected".into(), out);
        self.push(at, "AL0198", AL0198.into(), out);
        true
    }

    /// The first section out of its place, `section` named `name`, where the compiler gives no AL0926 (BC 27 and 28,
    /// [`al_version::section_order_al0926`]): the pair at its keyword, as a late property gives, and the object ends
    /// (corpus PR 1982 cases 4780-4885, the twins of 4200-4310, and 4886 and 4887, of 1376 and 1500; in a request page
    /// 4809-4812, 4815, 4818; corpus PR 1992 cases 4900-4915). After a var section, plain or protected, directly or
    /// after properties read as variables, those compilers read it as a declaration instead ([`var_recovery`], cases
    /// 4930-5013, 5021-5046 and 4788, 4791, 4796, 4817, 4823, 4882), and so does every major's for `fieldgroups`
    /// (4992, 4993, 5002, 5003). Whether it gave them: AL0926 stays where var_recovery serves no reading, and where the
    /// text alc skips holds an object keyword.
    fn section_ends_object(&mut self, name: &str, section: &SyntaxNode, out: &mut Vec<Diagnostic>) -> bool {
        let has_al0926 = al_version::section_order_al0926(self.ws.bc_major()).value;
        let var = std::iter::successors(section.prev_sibling(), SyntaxNode::prev_sibling)
            .find(|n| ast::Property::cast(n.clone()).is_none())
            .filter(|n| n.kind() == SyntaxKind::VarSection);
        match var {
            Some(var) if !has_al0926 || name == "fieldgroups" => {
                self.read_as_declarations(&var, section, !has_al0926, out)
            }
            Some(_) => false,
            None => !has_al0926 && self.ends_object(section, out),
        }
    }

    /// The tokens of the object `n` lies in that alc reads, not trivia and not the routines the workspace added
    /// ([`Workspace::is_synthetic_at`]), and the index of its own closing brace; `None` in an object with a
    /// preprocessor directive, which the readings here do not follow.
    fn object_tokens(&self, n: &SyntaxNode) -> Option<(Vec<SyntaxToken>, usize)> {
        let object = n.ancestors().find(|a| a.kind() == SyntaxKind::Object)?;
        let directive = object
            .descendants_with_tokens()
            .filter_map(|e| e.into_token())
            .any(|t| matches!(t.kind(), SyntaxKind::Directive | SyntaxKind::DisabledText));
        if directive {
            return None;
        }
        let tokens: Vec<SyntaxToken> = significant_tokens_deep(&object)
            .filter(|t| !self.ws.is_synthetic_at(self.file, offset(t)))
            .collect();
        let end = tokens.iter().rposition(|t| t.kind() == SyntaxKind::RBrace)?;
        Some((tokens, end))
    }

    /// [`var_recovery::read`] from the end of `var`, its diagnostics from `section` on (those of the properties between
    /// are [`Walk::read_as_variable`]'s). Whether it served the reading.
    fn read_as_declarations(
        &mut self,
        var: &SyntaxNode,
        section: &SyntaxNode,
        sections_are_names: bool,
        out: &mut Vec<Diagnostic>,
    ) -> bool {
        let Some((tokens, end)) = self.object_tokens(section) else {
            return false;
        };
        let var_end: usize = var.text_range().end().into();
        let Some(start) = tokens.iter().position(|t| offset(t) >= var_end) else {
            return false;
        };
        // A request page's own var section: its body lies in one section (5023-5046).
        let depth = var.ancestors().filter(|a| a.kind() == SyntaxKind::Section).count();
        let Some(diags) = var_recovery::read(&tokens, start, end, depth, sections_are_names) else {
            return false;
        };
        let from = start_of(section);
        for d in diags.into_iter().filter(|d| d.at >= from) {
            self.push(d.at, d.code, d.message, out);
        }
        self.unread.from = Some(section.text_range().start().into());
        true
    }

    /// BC 27's reading of `analysisviews` before any other member but properties: a property it does not know, AL0124
    /// at the word and AL0104 `'=' expected` at its `{`. Its value, names, `(`, `)`, `{`, `=` and texts, runs to the
    /// first `}`, which gets AL0104 `';' expected` and ends the object (an empty section 4256, 4311-4320; an empty
    /// analysisview 5047-5049), or to the first `;`, and the `}` right after it ends the object (5014). AL0198 is at the
    /// token after that `}`. A value of 5014's tokens that ends at a `}` is the chain of those two measured steps.
    /// Whether it gave them: another value or spelling, and an object keyword up to the object's end, are not
    /// measured.
    fn analysisviews_as_property(&mut self, member: &SyntaxNode, out: &mut Vec<Diagnostic>) -> bool {
        let Some((tokens, end)) = self.object_tokens(member) else {
            return false;
        };
        let first = start_of(member);
        let Some(k) = tokens.iter().position(|t| offset(t) == first) else {
            return false;
        };
        let kind_at = |i: usize| tokens.get(i).map(SyntaxToken::kind);
        if tokens[k].text() != "analysisviews" || kind_at(k + 1) != Some(SyntaxKind::LBrace) {
            return false;
        }
        let mut i = k + 2;
        let (close, semicolon_expected) = loop {
            let Some(t) = tokens.get(i) else {
                return false;
            };
            match t.kind() {
                SyntaxKind::RBrace => break (i, true),
                SyntaxKind::Semicolon if kind_at(i + 1) == Some(SyntaxKind::RBrace) => break (i + 1, false),
                _ if is_object_keyword(t) => return false,
                SyntaxKind::Ident
                | SyntaxKind::LParen
                | SyntaxKind::RParen
                | SyntaxKind::LBrace
                | SyntaxKind::Eq
                | SyntaxKind::StringLit => i += 1,
                _ => return false,
            }
        };
        let Some(after) = var_recovery::after_object_end(&tokens, close, end) else {
            return false;
        };
        self.push(
            first,
            "AL0124",
            "The property 'analysisviews' cannot be used in this context".into(),
            out,
        );
        self.push(
            offset(&tokens[k + 1]),
            "AL0104",
            "Syntax error, '=' expected".into(),
            out,
        );
        if semicolon_expected {
            self.push(
                offset(&tokens[close]),
                "AL0104",
                "Syntax error, ';' expected".into(),
                out,
            );
        }
        self.push(offset(&tokens[after]), "AL0198", AL0198.into(), out);
        self.unread.from = Some(member.text_range().start().into());
        true
    }

    /// The diagnostics of `property`, right after a var section, read as a variable declaration: the three at its `=`
    /// for a literal, then AL0104 `':' expected` and AL0107 at its `;` for names, or the three at each `=` for a text
    /// with a `Comment` or `Locked` (4396-4401, 4514-4526). Breaks with nothing given for any other value.
    fn read_as_variable(&mut self, property: &SyntaxNode, out: &mut Vec<Diagnostic>) -> ControlFlow<()> {
        let own = |kind| significant_tokens(property).find(|t| t.kind() == kind);
        let (Some(eq), Some(semicolon)) = (own(SyntaxKind::Eq), own(SyntaxKind::Semicolon)) else {
            return ControlFlow::Break(());
        };
        let value: Vec<SyntaxToken> = property
            .children()
            .find(|n| n.kind() == SyntaxKind::PropertyValue)
            .map(|v| significant_tokens(&v).collect())
            .unwrap_or_default();
        let three = |at: &SyntaxToken, out: &mut Vec<Diagnostic>| {
            let at = at.text_range().start().into();
            self.push(at, "AL0104", "Syntax error, ':' expected".into(), out);
            self.push(at, "AL0107", IDENTIFIER_EXPECTED.into(), out);
            self.push(at, "AL0104", "Syntax error, ';' expected".into(), out);
        };
        match read_value(&value) {
            Some(Value::Literal) => three(&eq, out),
            Some(Value::Names) => {
                three(&eq, out);
                let at = semicolon.text_range().start().into();
                self.push(at, "AL0104", "Syntax error, ':' expected".into(), out);
                self.push(at, "AL0107", IDENTIFIER_EXPECTED.into(), out);
            }
            Some(Value::TextWithAttribute(second)) => {
                three(&eq, out);
                three(&second, out);
            }
            None => return ControlFlow::Break(()),
        }
        self.unread.variables.push(property.text_range().start().into());
        ControlFlow::Continue(())
    }

    /// The three AL0104 of a table body whose first member after the properties is not `fields`: at that member, a
    /// listed section, a `var` or a routine; or, with no member, the first two at the body's `}` and the third at the
    /// token after it.
    fn missing_fields(&self, body: &SyntaxNode, out: &mut Vec<Diagnostic>) {
        let (at, after) = match body.children().find(|n| n.kind() != SyntaxKind::Property) {
            Some(member) => {
                let section = ast::Section::cast(member.clone()).map(|s| s.name().to_ascii_lowercase());
                let replaces_fields = match section.as_deref() {
                    Some("fields") => false,
                    Some(name) => TABLE.contains(&name),
                    None => is_code_member(&member),
                };
                if !replaces_fields {
                    return;
                }
                (start_of(&member), start_of(&member))
            }
            None => {
                let Some(close) = significant_tokens(body).find(|t| t.kind() == SyntaxKind::RBrace) else {
                    return;
                };
                (close.text_range().start().into(), after_token(&close))
            }
        };
        for (offset, what) in [(at, "'fields'"), (at, "'{'"), (after, "'}'")] {
            self.push(offset, "AL0104", format!("Syntax error, {what} expected"), out);
        }
    }
}

/// A `var` section, trigger or procedure: the members that end an object body's metadata part.
fn is_code_member(n: &SyntaxNode) -> bool {
    matches!(
        n.kind(),
        SyntaxKind::VarSection | SyntaxKind::Procedure | SyntaxKind::Trigger
    )
}

/// The value classes of a property right after a var section that the probes measured.
enum Value {
    /// A text, an integer, a decimal, a boolean or a negative integer (4396-4401).
    Literal,
    /// Names, one or a comma-separated list (4514-4517, 4520, 4521, 4596-4603, 4617-4623).
    Names,
    /// A text with a `Comment` or `Locked` (true or false), holding the second `=` (4518, 4519, 4604).
    TextWithAttribute(SyntaxToken),
}

/// The measured class of the value tokens `v`, or `None`.
fn read_value(v: &[SyntaxToken]) -> Option<Value> {
    let word = |t: &SyntaxToken, w: &str| t.kind() == SyntaxKind::Ident && t.text().eq_ignore_ascii_case(w);
    let boolean = |t: &SyntaxToken| word(t, "true") || word(t, "false");
    let is = |t: &SyntaxToken, kind| t.kind() == kind;
    match v {
        [t] if boolean(t)
            || matches!(
                t.kind(),
                SyntaxKind::StringLit | SyntaxKind::Integer | SyntaxKind::Decimal
            ) =>
        {
            Some(Value::Literal)
        }
        [minus, n] if is(minus, SyntaxKind::Minus) && is(n, SyntaxKind::Integer) => Some(Value::Literal),
        [text, comma, attribute, eq, x]
            if is(text, SyntaxKind::StringLit)
                && is(comma, SyntaxKind::Comma)
                && is(eq, SyntaxKind::Eq)
                && ((word(attribute, "Comment") && is(x, SyntaxKind::StringLit))
                    || (word(attribute, "Locked") && boolean(x))) =>
        {
            Some(Value::TextWithAttribute(eq.clone()))
        }
        _ if v.len() % 2 == 1
            && v.iter().enumerate().all(|(i, t)| match i % 2 {
                0 => {
                    matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent)
                        && !MODIFIERS
                            .iter()
                            .chain(PARAM_NAME_KEYWORDS)
                            .chain(OBJECT_KEYWORDS)
                            .any(|w| name_is(t, w))
                }
                _ => is(t, SyntaxKind::Comma),
            }) =>
        {
            Some(Value::Names)
        }
        _ => None,
    }
}

/// Whether name token `t`, quotes stripped, is `word` in any case.
fn name_is(t: &SyntaxToken, word: &str) -> bool {
    t.text().trim_matches('"').eq_ignore_ascii_case(word)
}

/// Whether `t` is a name that is an object keyword, quoted or not: there the compiler starts a new object.
pub(super) fn is_object_keyword(t: &SyntaxToken) -> bool {
    matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent) && OBJECT_KEYWORDS.iter().any(|w| name_is(t, w))
}

/// Whether `word` is a section keyword of a kind's list or of a request page ([`ORDER`], [`REQUEST_PAGE`]).
pub(super) fn is_section_keyword(word: &str) -> bool {
    ORDER
        .iter()
        .flat_map(|(_, list)| list.iter())
        .chain(REQUEST_PAGE)
        .any(|s| s.eq_ignore_ascii_case(word))
}

/// Whether the text from `property` to the end of its object holds a name that is an object keyword: alc's skip to
/// the next object keyword then stops inside the object, which no case serves (4527-4529 hold none).
fn skips_an_object_keyword(property: &SyntaxNode) -> bool {
    let Some(object) = property.ancestors().find(|n| n.kind() == SyntaxKind::Object) else {
        return false;
    };
    let from: usize = property.text_range().start().into();
    significant_tokens_deep(&object)
        .filter(|t| offset(t) >= from)
        .any(|t| is_object_keyword(&t))
}

/// Where `t` starts.
fn offset(t: &SyntaxToken) -> usize {
    t.text_range().start().into()
}

/// The tokens of `n`'s own children that are not trivia.
fn significant_tokens(n: &SyntaxNode) -> impl Iterator<Item = SyntaxToken> {
    n.children_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
}

/// The tokens under `n`, at any depth, that are not trivia.
fn significant_tokens_deep(n: &SyntaxNode) -> impl Iterator<Item = SyntaxToken> {
    n.descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
}

/// Where the first significant token of `n` starts.
fn start_of(n: &SyntaxNode) -> usize {
    ast::first_significant_green_token(n).map_or_else(|| n.text_range().start().into(), |t| t.start)
}

/// Where the first significant token after `t` starts, or the end of the file.
fn after_token(t: &SyntaxToken) -> usize {
    match ast::next_significant_token(t) {
        Some(n) => n.text_range().start().into(),
        None => t
            .parent_ancestors()
            .last()
            .map_or_else(|| t.text_range().end().into(), |root| root.text_range().end().into()),
    }
}
