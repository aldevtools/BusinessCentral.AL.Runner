//! The Event Subscription row of a subscriber to an event that an extension of the publisher object declares
//! (al-runner issues 8060 and 8557). The corpus pins that such a subscriber, bound to the base object, fires
//! (corpus:"Test Extension Declared Events"/PageExtEvent_SubscriberBoundToBasePage_FiresOnceWithArgument).
//!
//! One rule: each column of the row takes its value from one fact (Event Type from the attribute, Publisher Object Type and
//! ID from the base object, Published Function from the event's name), Active is Yes and Error Information blank. No other
//! measured fact changes a column: the base page's type, a report's ProcessingOnly, the event procedure's access modifier,
//! IncludeSender, the number of apps, the Skip flags and the subscriber codeunit's SingleInstance or manual binding
//! (corpus PRs 2787, 3116 and 3117: assumption `extension-event-row-of-any-app`). The shapes corpus:"LT EER Rows" pins
//! pass clean; the shapes of corpus PR 1947 rest on assumption `extension-event-subscriber-active`. An unmeasured value of
//! a fact is refused ([`Base::of`], [`measured`]).

use super::objects::prop;
use al_builtins::assumptions::Assumption;
use al_ir::{ObjKind, ObjectFacts, ObjectHead, PageType};

/// The base object: the values the pinned cells ([`ROW_CELLS`]) tell apart, and every other measured one.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Base {
    /// A table that states no TableType (corpus:table:"LT EER Rec"; System Application's "Retention Policy
    /// Setup" states none either).
    Table,
    /// A page with `PageType = Card` (corpus:page:"LT EER Card").
    CardPage,
    /// A page with `PageType = ListPart` (System Application's "Retention Policy Setup Lines", an [`ACTIVE_CELLS`] cell).
    ListPartPage,
    /// A page with `PageType = List` (Base Application's "Error Messages", an [`ACTIVE_CELLS`] cell).
    ListPage,
    /// A report with `ProcessingOnly = true` (:41-44).
    ProcessingOnlyReport,
    /// Another measured `PageType` (corpus PR 3117).
    OtherPage,
}

/// The `PageType` values corpus PR 3117 (and its local run) measures besides Card, List and ListPart. A page that states
/// none, `PromptDialog`, `UserControlHost` and `API` (which cannot be extended) are not among them.
const OTHER_PAGE_TYPES: &[&str] = &[
    "document",
    "worksheet",
    "listplus",
    "cardpart",
    "standarddialog",
    "navigatepage",
    "rolecenter",
    "confirmationdialog",
    "headlinepart",
];

impl Base {
    fn of(publisher: &ObjectHead) -> Option<Base> {
        let facts = ObjectFacts::of_properties(&publisher.properties);
        match publisher.kind {
            ObjKind::Table if facts.table_type.is_none() => Some(Base::Table),
            ObjKind::Page if facts.page_type == Some(PageType::Card) => Some(Base::CardPage),
            ObjKind::Page if facts.page_type == Some(PageType::Other("listpart".into())) => Some(Base::ListPartPage),
            ObjKind::Page if facts.page_type == Some(PageType::List) => Some(Base::ListPage),
            ObjKind::Page => {
                let stated = facts.page_type?;
                OTHER_PAGE_TYPES.contains(&stated.lower()).then_some(Base::OtherPage)
            }
            ObjKind::Report if prop(publisher, "ProcessingOnly").is_some_and(|v| v.eq_ignore_ascii_case("true")) => {
                Some(Base::ProcessingOnlyReport)
            }
            _ => None,
        }
    }
}

/// The Event Type of the extension's event attribute.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum EventAttr {
    /// `[IntegrationEvent(_, false)]`, with or without IncludeSender.
    Integration,
    /// `[BusinessEvent(false)]`.
    Business,
}

/// The facts the pinned and listed cells tell apart: the base object (the extension kind is its pair), the Event Type, the
/// subscriber's SkipOnMissingLicense and SkipOnMissingPermission, and whether its codeunit is EventSubscriberInstance =
/// Manual. In every cell exactly one extension of the publisher declares the event under the name the subscriber writes;
/// the subscriber's element is '' and its codeunit states neither Subtype nor SingleInstance.
type Cell = (Base, EventAttr, bool, bool, bool);

/// A table's integration event, both Skip flags false, not manual: the one cell corpus:"LT EER Rows" also holds with
/// IncludeSender (:190-198) and with the base table in another app (:254-264).
const TABLE_CELL: Cell = (Base::Table, EventAttr::Integration, false, false, false);

/// The cells of corpus:"LT EER Rows" (ExtensionEventSubscriptionRows.al:52-150, identical on every measured series): Event
/// Type Integration or Business as declared, Publisher Object Type and ID of the base object, Published Function the
/// event's name, Active Yes, Error Information blank.
const ROW_CELLS: &[Cell] = &[
    // corpus:"LT EER Rows"/EER_TableExtIntegration_SameApp
    TABLE_CELL,
    // :200-208
    (Base::Table, EventAttr::Business, false, false, false),
    // :210-218
    (Base::Table, EventAttr::Integration, true, true, false),
    // :220-230
    (Base::CardPage, EventAttr::Integration, false, false, false),
    // :232-242
    (Base::ProcessingOnlyReport, EventAttr::Integration, false, false, false),
    // :244-252
    (Base::Table, EventAttr::Integration, false, false, true),
];

/// The cell whose Active and Error Information Microsoft's tests measure (Tests-Misc codeunit 134299 "Test Partner
/// Integration Event", TestPartnerIntegrationEvent.Codeunit.al:157-191, TestAllSubscriptionsAreActive and
/// TestSubscriptionTableHasNoErrors; the facts are alike in every measured series): Base Application's "Serv.
/// Integration Mgt".SetIsDocumentArchiveTable_OnAfterSetIsDocumentArchiveTable on System Application's "Retention Policy Setup
/// Lines", pageextension 3997 "Reten. Pol. Setup Lines Ext.". Those two columns rest on `extension-event-subscriber-active`
/// alone, so that a test which filters on them keeps the one id; the other columns follow the rule of any app. Its other
/// Tests-Misc cell, "Check Dimensions".OnOpenRelatedRecord on "Error Messages" (pageextension 705, all in Base
/// Application), is the first of [`ASSUMED_ROW_CELLS`].
const ACTIVE_CELLS: &[Cell] = &[(Base::ListPartPage, EventAttr::Integration, true, true, false)];

/// The cells corpus PR 1947 measures as a whole row (events/extension-events/ExtensionEventSubscriptionList.al:115-119, alike
/// on every measured series): a List with both Skip flags false (the "Error Messages" cell of Tests-Misc and SShadowS's
/// al-runner issue 9625) and true, a ListPart with both false. Assumption `extension-event-subscriber-active` until a corpus
/// bump pins them.
const ASSUMED_ROW_CELLS: &[Cell] = &[
    (Base::ListPage, EventAttr::Integration, false, false, false),
    (Base::ListPage, EventAttr::Integration, true, true, false),
    (Base::ListPartPage, EventAttr::Integration, false, false, false),
];

/// The row of a subscriber to an event an extension declares: the routine's name as declared (the Published Function), the
/// Event Type's option value (1 Business, 2 Integration, as `metadata::subscription_row` numbers a declared event) and what
/// the row rests on (nothing for a pinned shape).
pub(super) struct Row {
    pub published: String,
    pub event_type: i32,
    pub assumed: Option<Rests>,
}

/// An assumption and the field ids of a subscriber row whose values rest on it (a filter on one of them marks it), and a
/// second assumption with its own field ids.
pub(super) type Rests = (Assumption, &'static [u32], Option<(Assumption, &'static [u32])>);

/// Event Type, Published Function, Active and Error Information.
const DECIDED: &[u32] = &[3, 6, 7, 9];

/// The measured row of a subscription to `event` of `publisher`; `None` for any other shape. `args` are the subscriber
/// attribute's arguments, `manual` whether its codeunit is EventSubscriberInstance = Manual.
pub(super) fn measured(
    objects: &[ObjectHead],
    subscriber: &ObjectHead,
    manual: bool,
    publisher: &ObjectHead,
    event: &str,
    args: &[String],
) -> Option<Row> {
    let flag = |s: &str| match crate::events::unquote(s).to_ascii_lowercase().as_str() {
        "false" => Some(false),
        "true" => Some(true),
        _ => None,
    };
    (args.len() == 6 && crate::events::unquote(&args[3]).is_empty()).then_some(())?;
    let (license, permission) = (flag(&args[4])?, flag(&args[5])?);
    let base = Base::of(publisher)?;
    // Measured: a codeunit that states neither property, manual or not, and one with SingleInstance = true that is not
    // manual (corpus PR 3117).
    prop(subscriber, "Subtype").is_none().then_some(())?;
    let single = prop(subscriber, "SingleInstance");
    let plain = single.is_none();
    (plain || (!manual && single.is_some_and(|v| v.eq_ignore_ascii_case("true")))).then_some(())?;
    // Found without regard to case, so that a declaration in a second extension counts; each measured subscriber writes
    // the name as declared (the equality below).
    let mut declaring = extensions_of(objects, publisher)?.filter_map(|ext| {
        let routine = ext.events.iter().find(|r| r.name.eq_ignore_ascii_case(event))?;
        let attribute = routine.attributes.iter().find(|a| event_attribute(&a.name))?;
        Some((ext, routine, attribute))
    });
    let (ext, routine, attribute) = declaring.next()?;
    (declaring.next().is_none() && routine.name == event).then_some(())?;
    let attr_args: Vec<Option<bool>> = crate::events::split_args(&attribute.text)
        .iter()
        .map(|a| flag(a))
        .collect();
    let (attr, sender) = match (attribute.name.to_ascii_lowercase().as_str(), attr_args.as_slice()) {
        ("integrationevent", [Some(sender), Some(false)]) => (EventAttr::Integration, *sender),
        ("businessevent", [Some(false)]) => (EventAttr::Business, false),
        _ => return None,
    };
    let cell = (base, attr, license, permission, manual);
    // What corpus:"LT EER Rows" and corpus PR 1947 measure: the extension's app subscribes to its `local` event.
    let of_extension = subscriber.app == ext.app && routine.local;
    let one_app = publisher.app == ext.app;
    let pinned = plain
        && of_extension
        && ROW_CELLS.contains(&cell)
        && if sender {
            one_app && cell == TABLE_CELL
        } else {
            one_app || cell == TABLE_CELL
        };
    let list_cell = ASSUMED_ROW_CELLS.contains(&cell);
    let listed = plain && of_extension && one_app && !sender && list_cell;
    let assumed = if pinned {
        None
    } else if listed {
        Some((Assumption::ExtensionEventSubscriberActive, DECIDED, None))
    } else {
        // The rule. A business event is measured on a table only, with both Skip flags false (corpus PR 2787). A report
        // without ProcessingOnly is left out by [`Base::of`]: a head does not say whether it declares a layout.
        let business_cell = plain && base == Base::Table && ROW_CELLS.contains(&cell);
        (attr == EventAttr::Integration || business_cell).then_some(())?;
        Some(
            if plain && of_extension && !one_app && !sender && ACTIVE_CELLS.contains(&cell) {
                let other: (_, &[u32]) = (Assumption::ExtensionEventRowOfAnyApp, &[3, 6]);
                (Assumption::ExtensionEventSubscriberActive, &[7, 9][..], Some(other))
            } else {
                let also = list_cell.then_some((Assumption::ExtensionEventSubscriberActive, DECIDED));
                (Assumption::ExtensionEventRowOfAnyApp, DECIDED, also)
            },
        )
    };
    Some(Row {
        published: routine.name.clone(),
        event_type: if attr == EventAttr::Business { 1 } else { 2 },
        assumed,
    })
}

/// The extensions of `publisher` of its paired kind: table extensions of a table, page extensions of a page, report
/// extensions of a report; `None` for another kind.
fn extensions_of<'a>(
    objects: &'a [ObjectHead],
    publisher: &'a ObjectHead,
) -> Option<Box<dyn Iterator<Item = &'a ObjectHead> + 'a>> {
    let listed = |list: &'a [usize], kind: ObjKind| -> Box<dyn Iterator<Item = &'a ObjectHead> + 'a> {
        Box::new(
            list.iter()
                .filter_map(|&e| objects.get(e))
                .filter(move |e| e.kind == kind),
        )
    };
    match publisher.kind {
        ObjKind::Table => Some(listed(&publisher.table.as_ref()?.extensions, ObjKind::TableExtension)),
        // Not `ObjectHead::page_extensions`: that list is filled when the page is lowered, which a row does not wait for.
        ObjKind::Page => Some(Box::new(objects.iter().filter(move |e| {
            e.kind == ObjKind::PageExtension && e.extends_id == publisher.id && e.extends_app == Some(publisher.app)
        }))),
        ObjKind::Report => {
            let index = objects.iter().position(|o| std::ptr::eq(o, publisher))?;
            Some(Box::new(objects.iter().filter(move |e| {
                e.kind == ObjKind::ReportExtension && e.report_ext_base == Some(index)
            })))
        }
        _ => None,
    }
}

fn event_attribute(name: &str) -> bool {
    ["IntegrationEvent", "BusinessEvent", "InternalEvent"]
        .iter()
        .any(|n| n.eq_ignore_ascii_case(name))
}
