//! A data item's record handed by value from its `OnAfterGetRecord` to a report event (al-runner issue 8973, group B of
//! assumption `by-value-hand-on-view`): only the data item view the cells measure is served.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};

/// Group B: a data item's record handed by value from its `OnAfterGetRecord` to a report event, whose one subscriber hands it
/// on to the sender report's procedure (local probe cells `B01`, `B02`; corpus PR 1790, merged, not pinned yet,
/// record/filters/ByValueTriggerHandlerScopePage.al `Report_RunModal_Handler` :766-787 and `Report_Run_Plain` :790-809).
/// `{id}`, `{name}`, `{props}` and `{pre}` make one sender report per data item shape.
const ITEM_ROW_SENDER: &str = r##"
report {id} "{name}"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "HR Value")
        {
            {props}

            trigger OnPreDataItem()
            var
                V: Record "HR Value";
            begin
                {pre}
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "HR Log";
            begin
                Log.Put('item', Log.Describe(Row));
                OnRowAfterGet(Row);
                CurrReport.Break();
            end;
        }
    }

    procedure CreateFrom(var R: Record "HR Value")
    var
        Target: Report "HR Target";
        Log: Codeunit "HR Log";
    begin
        Log.Put('hand on', Log.Describe(R));
        R.SetRecFilter();
        Log.Put('after', Log.Describe(R));
        Target.SetTableView(R);
        Target.UseRequestPage(false);
        Target.RunModal();
    end;

    [IntegrationEvent(true, false)]
    local procedure OnRowAfterGet(R: Record "HR Value")
    begin
    end;
}

codeunit {sub} "{name} Sub"
{
    [EventSubscriber(ObjectType::Report, Report::"{name}", 'OnRowAfterGet', '', true, false)]
    local procedure OnRow(R: Record "HR Value"; sender: Report "{name}")
    var
        Log: Codeunit "HR Log";
    begin
        if R."Attribute ID" <> 1 then
            exit;
        sender.CreateFrom(R);
        Log.Put('subscriber after', Log.Describe(R));
    end;
}
"##;

const ITEM_ROW: &str = r##"
table 50170 "HR Value"
{
    fields
    {
        field(1; "Attribute ID"; Integer) { }
        field(2; ID; Integer) { }
        field(3; Value; Text[250]) { }
        field(6; Blocked; Boolean) { }
    }
    keys
    {
        key(PK; "Attribute ID", ID) { Clustered = true; }
        key(Key2; Value) { }
    }
}

report 50171 "HR Target"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(T; "HR Value")
        {
            trigger OnPreDataItem()
            var
                Log: Codeunit "HR Log";
            begin
                Log.Put('target', Log.Describe(T));
                CurrReport.Break();
            end;
        }
    }
}

codeunit 50172 "HR Log"
{
    SingleInstance = true;

    var
        Entries: Dictionary of [Text, Text];

    procedure Put(Slot: Text; Value: Text)
    begin
        Entries.Set(Slot, Value);
    end;

    procedure Take(Slot: Text): Text
    var
        Value: Text;
    begin
        if not Entries.Get(Slot, Value) then
            exit('(not called)');
        exit(Value);
    end;

    procedure Reset()
    begin
        Clear(Entries);
    end;

    procedure Describe(var R: Record "HR Value"): Text
    var
        G: Integer;
        Grp: Integer;
        F: Text;
        Res: Text;
    begin
        Grp := R.FilterGroup();
        Res := 'temp=' + Format(R.IsTemporary());
        for G := -1 to 6 do begin
            R.FilterGroup(G);
            F := R.GetFilters();
            if F <> '' then
                Res += StrSubstNo(' g%1={%2}', G, F);
        end;
        R.FilterGroup(Grp);
        Res += StrSubstNo(' grp=%1 n=%2 key=%3 asc=%4', Grp, R.Count(), R.CurrentKey(), R.Ascending());
        Res += StrSubstNo(' attr=%1 id=%2 value=%3', R."Attribute ID", R.ID, R.Value);
        exit(Res + ' view=' + R.GetView());
    end;
}

codeunit 50173 "HR Test"
{
    Subtype = Test;

    var
        Log: Codeunit "HR Log";

    local procedure AddValue(Attr: Integer; NewId: Integer; NewValue: Text[250])
    var
        V: Record "HR Value";
    begin
        V."Attribute ID" := Attr;
        V.ID := NewId;
        V.Value := NewValue;
        V.Insert(false);
    end;

    local procedure Seed()
    var
        V: Record "HR Value";
    begin
        Log.Reset();
        V.DeleteAll();
        AddValue(1, 1, 'alpha');
        AddValue(1, 2, 'beta');
        AddValue(1, 3, 'gamma');
        AddValue(2, 1, 'delta');
        Commit();
    end;

    local procedure Expect(Slot: Text; Want: Text)
    begin
        if Log.Take(Slot) <> Want then
            Error('%1: %2', Slot, Log.Take(Slot));
    end;

    // The values of cells Report_RunModal_Handler and Report_Run_Plain (corpus PR 1790 :777-783, :799-805). The cells' `item`
    // slot (:776, :798) is not compared: the group number of a DataItemTableView filter is not this module's (the runner keeps it in
    // `ITEM_VIEW_GROUP` 5, the cell reads it in group 2; runner issue 9960).
    local procedure ExpectCells()
    begin
        Expect('hand on', 'temp=No grp=0 n=4 key=Attribute ID,ID asc=Yes attr=1 id=1 value=alpha view=VERSION(1) SORTING(Attribute ID,ID)');
        Expect('after', 'temp=No g0={Attribute ID: 1, ID: 1} grp=0 n=1 key=Attribute ID,ID asc=Yes attr=1 id=1 value=alpha view=VERSION(1) SORTING(Attribute ID,ID) WHERE(Attribute ID=FILTER(1),ID=FILTER(1))');
        Expect('subscriber after', 'temp=No g0={Attribute ID: 1, ID: 1} grp=0 n=1 key=Attribute ID,ID asc=Yes attr=1 id=1 value=alpha view=VERSION(1) SORTING(Attribute ID,ID) WHERE(Attribute ID=FILTER(1),ID=FILTER(1))');
        Expect('target', 'temp=No g0={Attribute ID: 1, ID: 1} grp=0 n=1 key=Attribute ID,ID asc=Yes attr=0 id=0 value= view=VERSION(1) SORTING(Attribute ID,ID) WHERE(Attribute ID=FILTER(1),ID=FILTER(1))');
    end;

    local procedure Filtered(var V: Record "HR Value")
    begin
        V.SetRange("Attribute ID", 1);
        V.SetFilter(ID, '>0');
    end;

    [Test]
    procedure B_RunModal_Flagged()
    var
        V: Record "HR Value";
        Rep: Report "HR Sender";
    begin
        Seed();
        Filtered(V);
        Rep.SetTableView(V);
        Rep.UseRequestPage(false);
        Rep.RunModal();
        ExpectCells();
    end;

    [Test]
    procedure B_Run_Flagged()
    var
        V: Record "HR Value";
        Rep: Report "HR Sender";
    begin
        Seed();
        Filtered(V);
        Rep.SetTableView(V);
        Rep.UseRequestPage(false);
        Rep.Run();
        ExpectCells();
    end;

    // SetLoadFields on the data item record in OnPreDataItem: no cell has it (review of PR 9888, round 1).
    [Test]
    procedure B_LoadFields_Refused()
    var
        V: Record "HR Value";
        Rep: Report "HR Sender LF";
    begin
        Seed();
        Filtered(V);
        Rep.SetTableView(V);
        Rep.UseRequestPage(false);
        Rep.Run();
        ExpectCells();
    end;

    // A data item with UseTemporary: the cells' data item reads the table.
    [Test]
    procedure B_Temporary_Refused()
    var
        V: Record "HR Value";
        Rep: Report "HR Sender Tmp";
    begin
        Seed();
        Filtered(V);
        Rep.SetTableView(V);
        Rep.UseRequestPage(false);
        Rep.Run();
        ExpectCells();
    end;

    // The data item sorted by its primary key: the cells sort by a secondary key.
    [Test]
    procedure B_PrimaryKey_Refused()
    var
        V: Record "HR Value";
        Rep: Report "HR Sender PK";
    begin
        Seed();
        Filtered(V);
        Rep.SetTableView(V);
        Rep.UseRequestPage(false);
        Rep.Run();
        ExpectCells();
    end;

    // The data item sorted descending: the cells sort ascending.
    [Test]
    procedure B_Descending_Refused()
    var
        V: Record "HR Value";
        Rep: Report "HR Sender Desc";
    begin
        Seed();
        Filtered(V);
        Rep.SetTableView(V);
        Rep.UseRequestPage(false);
        Rep.Run();
        ExpectCells();
    end;
}
"##;

/// The sources of group B: the shared objects and one sender report (and its subscriber) per data item shape.
fn item_row_source() -> String {
    const VIEW: &str = "DataItemTableView = sorting(Value) where(Blocked = const(false));";
    let senders = [
        (50174, "HR Sender", VIEW, ""),
        (50176, "HR Sender LF", VIEW, "Row.SetLoadFields(Value);"),
        (
            50178,
            "HR Sender Tmp",
            "UseTemporary = true; DataItemTableView = sorting(Value) where(Blocked = const(false));",
            "if V.FindSet() then repeat Row := V; Row.Insert(); until V.Next() = 0;",
        ),
        (
            50160,
            "HR Sender PK",
            "DataItemTableView = where(Blocked = const(false));",
            "",
        ),
        (
            50162,
            "HR Sender Desc",
            "DataItemTableView = sorting(Value) order(descending) where(Blocked = const(false));",
            "",
        ),
    ];
    let mut src = ITEM_ROW.to_string();
    for (id, name, props, pre) in senders {
        src += &ITEM_ROW_SENDER
            .replace("{id}", &id.to_string())
            .replace("{sub}", &(id + 1).to_string())
            .replace("{name}", name)
            .replace("{props}", props)
            .replace("{pre}", pre);
    }
    src
}

#[test]
fn by_value_hand_on_serves_the_item_row_of_the_cells_only() {
    let src = item_row_source();
    let o = run(&src, "HR Test");
    let want = [
        ("B_RunModal_Flagged", PASS, true),
        ("B_Run_Flagged", PASS, true),
        ("B_LoadFields_Refused", VIEW_REFUSED, false),
        ("B_Temporary_Refused", VIEW_REFUSED, false),
        ("B_PrimaryKey_Refused", VIEW_REFUSED, false),
        ("B_Descending_Refused", VIEW_REFUSED, false),
    ];
    check(&o, &want);
}
