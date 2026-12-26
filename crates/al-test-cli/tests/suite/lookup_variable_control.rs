//! `TestField.Lookup()` on a page variable control with its own TableRelation (`relation_lookup_variable.rs`, assumption
//! lookup-variable-control): the served shape, and one shape per refusal of its gate. The measured behavior itself is the
//! corpus's (corpus PR 2881, LookupRelationVariable.al).

const SRC: &str = r#"
table 69860 "LV Shade" { LookupPageId = "LV Shades"; fields { field(1; "Code"; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; "Code") { } } }
table 69861 "LV Find" { LookupPageId = "LV Finds"; fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
table 69862 "LV Fix" { LookupPageId = "LV Fixes"; fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
page 69860 "LV Shades"
{
    PageType = List; SourceTable = "LV Shade";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    actions { area(Processing) { action(Noop) { trigger OnAction() begin end; } } }
}
page 69861 "LV Finds"
{
    PageType = List; SourceTable = "LV Find";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
}
page 69862 "LV Fixes"
{
    PageType = List; SourceTable = "LV Fix"; ModifyAllowed = false;
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin end;
}
page 69863 "LV Card"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(Plain; Plain) { TableRelation = "LV Shade"."Code"; }
            field(ByName; Plain) { TableRelation = "LV Shade".Name; }
            field(Filtered; Plain) { TableRelation = "LV Shade"."Code" where(Name = const('Sky')); }
            field(Number; Number) { TableRelation = "LV Shade"."Code"; }
            field(Short; Short) { TableRelation = "LV Shade"."Code"; }
            field(Find; Plain) { TableRelation = "LV Find"; }
            field(Fix; Plain) { TableRelation = "LV Fix"; }
            field(Fails; Plain)
            {
                TableRelation = "LV Shade"."Code";
                trigger OnAfterLookup(Selected: RecordRef) begin Error('after'); end;
            }
        }
    }
    var Plain: Code[10]; Short: Code[3]; Number: Integer;
}
page 69864 "LV Plus"
{
    PageType = ListPlus;
    layout { area(Content) { field(Plain; Plain) { TableRelation = "LV Shade"."Code"; } } }
    var Plain: Code[10];
}
page 69865 "LV Repeated"
{
    PageType = Worksheet; SourceTable = "LV Shade";
    layout { area(Content) { repeater(R) { field(Plain; Plain) { TableRelation = "LV Shade"."Code"; } } } }
    var Plain: Code[10];
}
codeunit 69866 "LV Tests"
{
    Subtype = Test;

    local procedure Seed()
    var S: Record "LV Shade";
    begin
        S.DeleteAll();
        S.Code := 'BLUE'; S.Insert();
        S.Code := 'RED'; S.Insert();
    end;

    [ModalPageHandler]
    procedure Pick(var L: TestPage "LV Shades")
    begin
        L.Last(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure Walk(var L: TestPage "LV Shades")
    begin
        L.First(); L.Next(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure First(var L: TestPage "LV Shades")
    begin
        L.First(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure Act(var L: TestPage "LV Shades")
    begin
        L.Noop.Invoke(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure Fail(var L: TestPage "LV Shades")
    begin
        Error('stop');
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure Served()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
        if P.Plain.Value <> 'RED' then
            Error('got %1', P.Plain.Value);
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure HostPageType()
    var P: TestPage "LV Plus";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure InRepeater()
    var P: TestPage "LV Repeated";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure NumberVariable()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Number.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure FieldOutsideTheKey()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.ByName.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure WhereRelation()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Filtered.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure ListWithOnFindRecord()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Find.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure ListWithModifyAllowedAndOnOpenPage()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Fix.Lookup();
    end;

    [Test]
    [HandlerFunctions('Act')]
    procedure ActionInTheHandler()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure MoveNoCellHas()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Fail')]
    procedure HandlerError()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure OnAfterLookupError()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Fails.Lookup();
    end;

    [Test]
    [HandlerFunctions('First')]
    procedure ValueTooLong()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Short.Lookup();
    end;
}
"#;

#[test]
fn a_variable_control_lookup_is_served_only_in_the_measured_shape() {
    use al_testrun::Outcome;
    let outcomes = al_testkit::outcomes_in(SRC, "LV Tests");
    let of = |name: &str| {
        outcomes
            .iter()
            .find(|(n, _)| n == name)
            .map(|(_, o)| o.clone())
            .expect(name)
    };
    assert_eq!(of("Served"), Outcome::Pass);
    for (name, why) in [
        ("HostPageType", "the host page"),
        ("InRepeater", "the control"),
        ("NumberVariable", "a variable that is not Code or Text"),
        ("FieldOutsideTheKey", "the relation"),
        ("WhereRelation", "the relation"),
        ("ListWithOnFindRecord", "the lookup page"),
        ("ListWithModifyAllowedAndOnOpenPage", "the lookup page"),
        ("ActionInTheHandler", "what the handler did on the lookup page"),
        ("MoveNoCellHas", "what the handler did on the lookup page"),
        ("HandlerError", "an error out of the lookup page"),
        ("OnAfterLookupError", "an error out of OnAfterLookup"),
        ("ValueTooLong", "a picked value the variable does not take"),
    ] {
        let outcome = of(name);
        assert!(
            matches!(&outcome, Outcome::NotRun(reason) if reason.to_string().contains(why)),
            "{name}: {outcome:?}"
        );
    }
}
