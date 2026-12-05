//! A manual binding made from a page trigger on a codeunit held by a global of the page (the shape of al-runner issue
//! 6924: a licensed page's `OnOpenPage` calls a controller codeunit that binds a manual subscriber on its own global, and
//! the page's instance is what holds the binding). Pinned by corpus:page:"EVT Bind Page"/OnOpenPage Contract 11
//! (corpus:page:"EVT Bind Page"/OnOpenPage): the binding fires while the page is open, ends when a TestPage closes or a page no variable holds closes,
//! and lives on after a Page variable's RunModal while the variable is in scope. A local TestPage left open drops the
//! binding once its variable is gone (corpus:"Test Event Manual Binding"/ManualSubscriber_Test11i_PageGlobalBinding_TestPageLeftOpenAtTestEnd, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11j_PageGlobalBinding_GoneAfterTestPageLeftOpen, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11k_PageGlobalBinding_GoneAfterHelperLeftTestPageOpen, corpus:"Test Event Manual Binding"/OpenBindPageAndLeaveItOpen Test11i-k). A Page variable after its non-modal Run is not pinned: an
//! event that would reach its binding is refused.

use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50510 "LP Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50511 "LP Block Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"LP Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsert(var Rec: Record "LP Row"; RunTrigger: Boolean)
    begin
        Error('blocked by the page binding');
    end;
}

codeunit 50512 "LP Controller"
{
    var
        BlockSub: Codeunit "LP Block Sub";

    procedure CheckIfInLicense()
    begin
        BindSubscription(BlockSub);
    end;
}

page 50510 "LP Card"
{
    PageType = Card;
    SourceTable = "LP Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
        }
    }

    var
        Controller: Codeunit "LP Controller";

    trigger OnOpenPage()
    begin
        Controller.CheckIfInLicense();
    end;
}

codeunit 50513 "LP Tests"
{
    Subtype = Test;

    [Test]
    procedure T01_ControllerLocal()
    var
        Controller: Codeunit "LP Controller";
    begin
        Controller.CheckIfInLicense();
    end;

    [Test]
    procedure T02_InsertAfterControllerLocal()
    var
        Row: Record "LP Row";
    begin
        Row.Id := 1;
        Row.Insert();
    end;

    [Test]
    procedure T03_InsertWhileTestPageOpen()
    var
        Card: TestPage "LP Card";
        Row: Record "LP Row";
    begin
        Card.OpenView();
        Row.Id := 2;
        asserterror Row.Insert();
        if GetLastErrorText() <> 'blocked by the page binding' then
            Error('unexpected: %1', GetLastErrorText());
        Card.Close();
    end;

    [Test]
    procedure T04_InsertAfterTestPageClose()
    var
        Card: TestPage "LP Card";
        Row: Record "LP Row";
    begin
        Card.OpenView();
        Card.Close();
        Row.Id := 3;
        Row.Insert();
    end;

    [Test]
    procedure T05_InsertInNextTest()
    var
        Row: Record "LP Row";
    begin
        Row.Id := 4;
        Row.Insert();
    end;

    [Test]
    procedure T06_TestPageLeftOpen()
    var
        Card: TestPage "LP Card";
    begin
        Card.OpenView();
    end;

    [Test]
    procedure T07_InsertAfterTestPageLeftOpen()
    var
        Row: Record "LP Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;

    [Test]
    procedure T08_InsertAfterHelperLeftTestPageOpen()
    var
        Row: Record "LP Row";
    begin
        OpenCardAndLeaveItOpen();
        Row.Id := 6;
        Row.Insert();
    end;

    local procedure OpenCardAndLeaveItOpen()
    var
        Card: TestPage "LP Card";
    begin
        Card.OpenView();
    end;
}

codeunit 50514 "LP Modal Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardModalHandler')]
    procedure M01_InsertAfterRunModalById()
    var
        Row: Record "LP Row";
    begin
        Page.RunModal(Page::"LP Card");
        Row.Id := 11;
        Row.Insert();
    end;

    [Test]
    [HandlerFunctions('CardPageHandler')]
    procedure M02_InsertAfterRunById()
    var
        Row: Record "LP Row";
    begin
        Page.Run(Page::"LP Card");
        Row.Id := 12;
        Row.Insert();
    end;

    [Test]
    [HandlerFunctions('CardModalHandler')]
    procedure M03_InsertAfterRunModalOfPageVariable()
    var
        Card: Page "LP Card";
        Row: Record "LP Row";
    begin
        Card.RunModal();
        Row.Id := 13;
        asserterror Row.Insert();
        if GetLastErrorText() <> 'blocked by the page binding' then
            Error('unexpected: %1', GetLastErrorText());
    end;

    [Test]
    procedure M04_InsertAfterPageVariableGone()
    var
        Row: Record "LP Row";
    begin
        Row.Id := 14;
        Row.Insert();
    end;

    [Test]
    [HandlerFunctions('CardPageHandler')]
    procedure M05_InsertAfterRunOfPageVariable()
    var
        Card: Page "LP Card";
        Row: Record "LP Row";
    begin
        Card.Run();
        Row.Id := 15;
        Row.Insert();
    end;

    [Test]
    procedure M06_InsertAfterModelessPageVariableGone()
    var
        Row: Record "LP Row";
    begin
        Row.Id := 16;
        Row.Insert();
    end;

    [ModalPageHandler]
    procedure CardModalHandler(var Card: TestPage "LP Card")
    begin
        Card.OK().Invoke();
    end;

    [PageHandler]
    procedure CardPageHandler(var Card: TestPage "LP Card")
    begin
        Card.OK().Invoke();
    end;
}
"#;

#[test]
fn a_binding_a_page_holds_follows_the_page_instance() {
    let mut all = outcomes_in(SRC, "LP Tests");
    all.extend(outcomes_in(SRC, "LP Modal Tests"));
    // corpus:"Test Event Manual Binding"/ManualSubscriber_Test11a_PageGlobalBinding_LiveWhileTestPageOpen Test11a, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11b_PageGlobalBinding_GoneInNextTest Test11b, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11c_PageGlobalBinding_GoneAfterTestPageClose Test11c, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11d_PageGlobalBinding_GoneAfterRunModalById Test11d, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11e_PageGlobalBinding_LiveAfterRunModalOfPageVariable Test11e, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11f_PageGlobalBinding_PageVariableGoneInNextTest Test11f,
    // corpus:"Test Event Manual Binding"/ManualSubscriber_Test11g_PageGlobalBinding_GoneAfterPageRunById Test11g, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11h_LocalControllerGlobalBinding_GoneAfterHelperReturns Test11h, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11i_PageGlobalBinding_TestPageLeftOpenAtTestEnd Test11i, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11j_PageGlobalBinding_GoneAfterTestPageLeftOpen Test11j, corpus:"Test Event Manual Binding"/ManualSubscriber_Test11k_PageGlobalBinding_GoneAfterHelperLeftTestPageOpen Test11k.
    for pass in [
        "T01_ControllerLocal",
        "T02_InsertAfterControllerLocal",
        "T03_InsertWhileTestPageOpen",
        "T04_InsertAfterTestPageClose",
        "T05_InsertInNextTest",
        "T06_TestPageLeftOpen",
        "T07_InsertAfterTestPageLeftOpen",
        "T08_InsertAfterHelperLeftTestPageOpen",
        "M01_InsertAfterRunModalById",
        "M02_InsertAfterRunById",
        "M03_InsertAfterRunModalOfPageVariable",
        "M04_InsertAfterPageVariableGone",
        "M06_InsertAfterModelessPageVariableGone",
    ] {
        assert!(matches!(outcome(&all, pass), Outcome::Pass), "{pass}: {all:#?}");
    }
}

#[test]
fn a_binding_of_a_page_whose_fate_is_not_pinned_is_refused_where_it_would_fire() {
    let mut all = outcomes_in(SRC, "LP Tests");
    all.extend(outcomes_in(SRC, "LP Modal Tests"));
    let refused = "M05_InsertAfterRunOfPageVariable";
    match outcome(&all, refused) {
        Outcome::NotRun(why) => assert!(
            why.contains("whether that page still holds it is not pinned"),
            "{refused}: {why}"
        ),
        other => panic!("{refused}: {other:?}"),
    }
}

fn outcome<'a>(all: &'a [(String, Outcome)], name: &str) -> &'a Outcome {
    &all.iter()
        .find(|(n, _)| n == name)
        .unwrap_or_else(|| panic!("no test {name}: {all:?}"))
        .1
}
