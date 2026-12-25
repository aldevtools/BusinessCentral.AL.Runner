//! `TestPage.Filter.GetFilter` of a Boolean or Option field: the record handed to Page.Run reads `1` or `0` where its own
//! GetFilter reads `Yes`, whatever the page declares; a single value the TestPage set on a field without a filter reads `Yes`
//! (an OptionCaption's caption) until a SetFilter replaces a filter; after an action that follows a TestPage SetFilter, after
//! Close, and on a temporary page handed a database record whose view has stored rows, the page reads as main reads
//! (`pages/filter_reading.rs`, assumptions testfilter-view-filter-number and testfilter-test-set-filter-reread). A Card whose
//! action filtered its row away lands on the next row that passes, or closes; opened with OpenEdit it lands only when the
//! action left Rec's row as it was (`pages/card_action_landing.rs`, assumption card-action-filtered-row-lands).

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::value::Value;
use al_testkit::{run_in, run_with, text};

const SRC: &str = r#"
table 50140 "Bool Rec Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { } field(2; Open; Boolean) { } field(3; Positive; Boolean) { }
        field(4; Size; Option) { OptionMembers = First,Second; OptionCaption = 'Alpha,Beta'; }
        field(5; Tag; Code[10]) { }
        field(6; Grade; Option) { OptionMembers = Quote,"Order",Invoice; }
        field(7; Pair; Option) { OptionMembers = Quote,"Order"; }
        field(8; Qty; Integer) { }
    }
    keys { key(PK; "Entry No.") { } key(Sec; Open) { } }
}
page 50141 "Bool Rec List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
}
page 50143 "Bool Rec Editable List"
{
    PageType = List; SourceTable = "Bool Rec Entry";
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
}
page 50144 "Bool Rec Card"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } } }
    actions
    {
        area(Processing)
        {
            action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; }
            action(SetNone) { trigger OnAction() begin Rec.SetRange("Entry No.", 9); end; }
            action(SetThree) { trigger OnAction() begin Rec.SetRange("Entry No.", 3); end; }
            action(SetPositive) { trigger OnAction() begin Rec.SetRange(Positive, true); end; }
            action(SetOpenGetOne) { trigger OnAction() begin Rec.SetRange(Open, true); Rec.Get(1); end; }
            action(SetDescending) { trigger OnAction() begin Rec.Ascending(false); Rec.SetRange(Open, true); end; }
            action(SetOtherKey) { trigger OnAction() begin Rec.SetCurrentKey(Open); Rec.SetRange(Open, true); end; }
            action(SetMarkedOnly) { trigger OnAction() begin Rec.SetRange(Open, true); Rec.MarkedOnly(true); end; }
            action(SetGroup2) { trigger OnAction() begin Rec.FilterGroup(2); Rec.SetRange(Open, true); Rec.FilterGroup(0); end; }
            action(SetKindOrder) { trigger OnAction() begin Rec.SetRange(Grade, Rec.Grade::"Order"); end; }
            action(SetTagB) { trigger OnAction() begin Rec.SetRange(Tag, 'B'); end; }
            action(SetOpenFalse) { trigger OnAction() begin Rec.SetRange(Open, false); end; }
            action(SetOpenUpdateTrue) { trigger OnAction() begin Rec.SetRange(Open, true); CurrPage.Update(true); end; }
            action(SetOpenSave) { trigger OnAction() begin Rec.SetRange(Open, true); CurrPage.SaveRecord(); end; }
            action(SetOpenInsert) { trigger OnAction() var E: Record "Bool Rec Entry"; begin Rec.SetRange(Open, true); E."Entry No." := 7; E.Insert(); end; }
            action(SetOpenDelete) { trigger OnAction() var E: Record "Bool Rec Entry"; begin Rec.SetRange(Open, true); if E.Get(3) then E.Delete(); end; }
            action(SetOpenRename) { trigger OnAction() var E: Record "Bool Rec Entry"; begin Rec.SetRange(Open, true); if E.Get(3) then E.Rename(8); end; }
            action(SetOpenDeep) { trigger OnAction() begin Hop1(); end; }
            action(SetOpenCycle) { trigger OnAction() begin Cycle(3); end; }
            action(SetOpenDeepInsert) { trigger OnAction() begin DeepInsert1(); end; }
            action(SetPositiveRange) { trigger OnAction() begin Rec.SetRange(Qty, 2); end; }
        }
    }
    local procedure Hop1() begin Hop2(); end;
    local procedure Hop2() begin Hop3(); end;
    local procedure Hop3() begin Hop4(); end;
    local procedure Hop4() begin Hop5(); end;
    local procedure Hop5() begin Rec.SetRange(Open, true); end;
    local procedure Cycle(N: Integer) begin if N > 0 then Cycle(N - 1) else Rec.SetRange(Open, true); end;
    local procedure DeepInsert1() begin DeepInsert2(); end;
    local procedure DeepInsert2() begin DeepInsert3(); end;
    local procedure DeepInsert3() begin DeepInsert4(); end;
    local procedure DeepInsert4() var E: Record "Bool Rec Entry"; begin Rec.SetRange(Open, true); E."Entry No." := 7; E.Insert(); end;
}
page 50146 "Bool Rec Events Card"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
    var L: Codeunit "Bool Rec Log";
    trigger OnAfterGetRecord() begin L.Add('R' + Format(Rec."Entry No.")); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C' + Format(Rec."Entry No.")); end;
}
codeunit 50147 "Bool Rec Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(E: Text) begin Entries += E + ' '; end;
    procedure Take(): Text var R: Text; begin R := Entries; Clear(Entries); exit(R); end;
}
page 50145 "Bool Rec Temp List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; SourceTableTemporary = true; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
}
page 50148 "Bool Rec Kids"
{
    PageType = ListPart; SourceTable = "Bool Rec Entry";
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
}
page 50149 "Bool Rec Kids Trigger"
{
    PageType = ListPart; SourceTable = "Bool Rec Entry";
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
    trigger OnAfterGetRecord() begin end;
}
page 50150 "Bool Rec Card Part Page"
{
    PageType = CardPart; SourceTable = "Bool Rec Entry";
    layout { area(Content) { field("Entry No."; Rec."Entry No.") { } } }
}
page 50151 "Bool Rec Card ListPart Link"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } part(Kids; "Bool Rec Kids") { SubPageLink = "Entry No." = field("Entry No."); } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
}
page 50152 "Bool Rec Card ListPart NoLink"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } part(Kids; "Bool Rec Kids") { } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
}
page 50153 "Bool Rec Card CardPart"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } part(Other; "Bool Rec Card Part Page") { SubPageLink = "Entry No." = field("Entry No."); } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
}
page 50154 "Bool Rec Card SystemPart"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } } area(FactBoxes) { systempart(NotesPart; Notes) { } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
}
page 50155 "Bool Rec Card Kids Trigger"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } part(Kids; "Bool Rec Kids Trigger") { SubPageLink = "Entry No." = field("Entry No."); } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
}
page 50156 "Bool Rec Trigger List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false;
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Entry No."; Rec."Entry No.") { trigger OnDrillDown() begin Rec.SetRange(Open, false); end; }
            }
        }
    }
    actions { area(Processing) { action(NoOp) { trigger OnAction() begin end; } } }
}
page 50170 "Bool Rec Init List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
    trigger OnInit() begin Rec.SetRange(Open, true); end;
}
page 50171 "Bool Rec Copy List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") {
        trigger OnDrillDown() var Other: Record "Bool Rec Entry"; begin Other.SetRange(Open, true); Other.CopyFilter(Open, Rec.Open); end;
    } } } }
    actions { area(Processing) { action(NoOp) { trigger OnAction() begin end; } } }
}
page 50172 "Bool Rec Recfilter List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") {
        trigger OnDrillDown() begin Rec.SetRecFilter(); end;
    } } } }
    actions { area(Processing) { action(NoOp) { trigger OnAction() begin end; } } }
}
page 50176 "Bool Rec RecordRef List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") {
        trigger OnDrillDown() var R: RecordRef; F: FieldRef; begin R.GetTable(Rec); F := R.Field(2); F.SetRange(true); R.SetTable(Rec); end;
    } } } }
    actions { area(Processing) { action(NoOp) { trigger OnAction() begin end; } } }
}
page 50160 "Bool Rec Row Trigger List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
    trigger OnAfterGetRecord() begin if Rec."Entry No." = 2 then Rec.SetRange(Open, false); end;
}
page 50157 "Bool Rec Replica"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false; SourceTableView = sorting("Entry No.") order(descending);
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Entry No."; Rec."Entry No.") { trigger OnDrillDown() begin Error('OnDrillDown is not invoked'); end; }
                field(Open; Rec.Open) { }
            }
        }
        area(FactBoxes) { systempart(LinksPart; Links) { } systempart(NotesPart; Notes) { } }
    }
    actions { area(Processing) { action(Act) { trigger OnAction() begin Error('Act is not invoked'); end; } } }
    trigger OnOpenPage()
    begin
        OnAfterOpen(Rec);
        if (Rec.GetFilters() <> '') and not Rec.Find() then
            if Rec.FindFirst() then;
    end;
    [IntegrationEvent(false, false)]
    local procedure OnAfterOpen(var Row: Record "Bool Rec Entry") begin end;
}
table 50158 "Bool Rec Owner"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
    procedure ShowEntries()
    var E: Record "Bool Rec Entry";
    begin
        E.SetRange(Open, true);
        Page.Run(Page::"Bool Rec Replica", E);
    end;
}
page 50159 "Bool Rec Owner Card"
{
    PageType = Card; SourceTable = "Bool Rec Owner";
    layout { area(Content) { group(G) { field(Id; Rec.Id) { } } } }
    actions { area(Processing) { action(Show) { trigger OnAction() begin Rec.ShowEntries(); end; } } }
}
table 50173 "Bool Rec Val"
{
    fields
    {
        field(1; "Entry No."; Integer) { } field(2; Open; Boolean) { }
        field(3; Tag; Code[10]) { trigger OnValidate() begin Rec.SetRange(Open, true); end; }
        field(4; Note; Code[10]) { }
    }
    keys { key(PK; "Entry No.") { } }
}
page 50174 "Bool Rec Val List"
{
    PageType = List; SourceTable = "Bool Rec Val";
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } field(Tag; Rec.Tag) { } field(Note; Rec.Note) { } } } }
    actions { area(Processing) { action(NoOp) { trigger OnAction() begin end; } } }
}
codeunit 50175 "Bool Rec Val Subs"
{
    EventSubscriberInstance = StaticAutomatic;
    [EventSubscriber(ObjectType::Table, Database::"Bool Rec Val", 'OnAfterValidateEvent', 'Note', false, false)]
    local procedure OnNote(var Rec: Record "Bool Rec Val") begin Rec.SetRange(Open, true); end;
}
table 50177 "Bool Rec Key"
{
    fields { field(1; Open; Boolean) { } field(2; Note; Text[10]) { } }
    keys { key(PK; Open) { } }
}
page 50178 "Bool Rec Key List"
{
    PageType = List; SourceTable = "Bool Rec Key"; Editable = false;
    layout { area(Content) { repeater(R) { field(Open; Rec.Open) {
        trigger OnDrillDown() begin CurrPage.SetSelectionFilter(Rec); end;
    } field(Note; Rec.Note) { } } } }
    actions { area(Processing) { action(NoOp) { trigger OnAction() begin end; } } }
}
codeunit 50142 T
{
    procedure CardActionDeep(Which: Text): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        P.OpenView();
        case Which of
            'deep': P.SetOpenDeep.Invoke();
            'cycle': P.SetOpenCycle.Invoke();
            'deep insert': P.SetOpenDeepInsert.Invoke();
        end;
        exit(P."Entry No.".Value());
    end;

    procedure CardActionUnmeasured(Which: Text): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        E."Entry No." := 3; E.Open := true; E.Insert();
        P.OpenView();
        case Which of
            'update true': P.SetOpenUpdateTrue.Invoke();
            'save record': P.SetOpenSave.Invoke();
            'insert': P.SetOpenInsert.Invoke();
            'delete': P.SetOpenDelete.Invoke();
            'rename': P.SetOpenRename.Invoke();
        end;
        exit(P."Entry No.".Value());
    end;

    procedure CardActionFiltersRowAway(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        P.OpenView();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardLandedSetFilter(First: Text; Second: Text; Chain: Text; Action: Boolean): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        E."Entry No." := 3; E.Open := false; E.Insert();
        P.OpenView();
        if Action then
            P.SetOpen.Invoke();
        P.Filter.SetFilter(Open, First);
        if Second <> '' then
            P.Filter.SetFilter(Open, Second);
        case Chain of
            'invoke':
                P.SetOpen.Invoke();
            'id':
                P.Filter.SetFilter("Entry No.", '2..4');
            'first':
                if P.First() then;
            'last':
                if P.Last() then;
            'previous':
                if P.Previous() then;
            'goto':
                P.GoToKey(1);
            'value':
                if P."Entry No.".Value() = '' then;
            'asinteger':
                if P."Entry No.".AsInteger() = 0 then;
            'valuewrite':
                P."Entry No.".Value('5');
            'getid':
                if P.Filter.GetFilter("Entry No.") = 'x' then;
            'repeat':
                if P.Filter.GetFilter(Open) = 'x' then;
            'ascending':
                P.Filter.Ascending(false);
            'setcurrentkey':
                P.Filter.SetCurrentKey(Open);
            'reopen':
                begin
                    P.Close();
                    P.OpenView();
                end;
        end;
        exit(P.Filter.GetFilter(Open));
    end;

    procedure CardLandedLaterAction(Landing: Text; Later: Text; Field: Text): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        E."Entry No." := 3; E.Open := false; E.Insert();
        P.OpenView();
        case Landing of
            'open':
                P.SetOpen.Invoke();
            'three':
                P.SetThree.Invoke();
        end;
        case Later of
            'open':
                P.SetOpen.Invoke();
            'positive':
                P.SetPositive.Invoke();
        end;
        if Field = 'open' then begin
            P.Filter.SetFilter(Open, '0');
            exit(P.Filter.GetFilter(Open));
        end;
        P.Filter.SetFilter(Positive, '0');
        exit(P.Filter.GetFilter(Positive));
    end;

    procedure CardLandedBefore(Pre: Text): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        E."Entry No." := 3; E.Open := false; E.Insert();
        P.OpenView();
        P.SetOpen.Invoke();
        case Pre of
            'first':
                if P.First() then;
            'last':
                if P.Last() then;
            'previous':
                if P.Previous() then;
            'goto':
                if P.GoToKey(1) then;
            'setvalue':
                P."Entry No.".SetValue(2);
            'asinteger':
                if P."Entry No.".AsInteger() = 0 then;
            'setcurrentkey':
                P.Filter.SetCurrentKey(Open);
            'ascending':
                P.Filter.Ascending(false);
            'id':
                P.Filter.SetFilter("Entry No.", '1..4');
            'tag':
                P.Filter.SetFilter(Tag, 'x');
            'value':
                if P."Entry No.".Value() = '' then;
            'getid':
                if P.Filter.GetFilter("Entry No.") = 'x' then;
            'getflag':
                if P.Filter.GetFilter(Open) = 'x' then;
        end;
        P.Filter.SetFilter(Open, '0');
        exit(P.Filter.GetFilter(Open));
    end;

    procedure CardActionAfterAFilter(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Positive := true; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Positive := true; E.Insert();
        P.OpenView();
        P.SetPositive.Invoke();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionOpenEdit(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        P.OpenEdit();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionGetOne(Edit: Boolean): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        E."Entry No." := 3; E.Open := false; E.Insert();
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.GoToKey(1);
        P.SetOpenGetOne.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionMatchBeforeStart(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        E."Entry No." := 3; E.Open := false; E.Insert();
        P.OpenView();
        P.GoToKey(3);
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionNoMatch(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := false; E.Insert();
        P.OpenView();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionLandThenReopen(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        P.OpenView();
        P.SetOpen.Invoke();
        P.Close();
        P.OpenView();
        P.GoToKey(1);
        exit(P."Entry No.".Value());
    end;

    procedure CardActionClosedThenReopen(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := false; E.Insert();
        P.OpenView();
        P.SetNone.Invoke();
        P.OpenView();
        P.GoToKey(2);
        exit(P."Entry No.".Value());
    end;

    procedure CardActionGetOneOpenView(): Text
    begin
        exit(CardActionGetOne(false));
    end;

    procedure CardActionGetOneOpenEdit(): Text
    begin
        exit(CardActionGetOne(true));
    end;

    procedure CardActionRowTriggers(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Events Card"; L: Codeunit "Bool Rec Log";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        P.OpenView();
        L.Take();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value() + ': ' + L.Take());
    end;

    procedure CardActionLeavesNoRow(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Insert();
        P.OpenView();
        P.SetNone.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure TempListHandedDatabaseRecord(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Temp List"; Got: Text;
    begin
        E."Entry No." := 1; E.Open := true; E.Insert();
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Temp List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure TempListHandedNoStoredRow(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Temp List"; Got: Text;
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Temp List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure TempListHandedDatabaseRecordWalk(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Temp List";
    begin
        E."Entry No." := 1; E.Open := true; E.Insert();
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Temp List", E);
        exit(Format(P.First()));
    end;

    procedure TempListHandedDatabaseRecordGoToKey(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Temp List";
    begin
        E."Entry No." := 1; E.Open := true; E.Insert();
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Temp List", E);
        exit(Format(P.GoToKey(1)));
    end;

    procedure TwoSetTableViewsThenRun(): Text
    var E: Record "Bool Rec Entry"; L: Page "Bool Rec List"; P: TestPage "Bool Rec List";
    begin
        E.SetRange(Positive, true);
        L.SetTableView(E);
        E.Reset();
        E.SetRange(Open, true);
        L.SetTableView(E);
        P.Trap();
        L.Run();
        exit(P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive));
    end;

    procedure OptionNe2(Txt: Text): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Pair, Txt);
        Got := P.Filter.GetFilter(Pair);
        P.Close();
        exit(Got);
    end;

    procedure OptionNe(Txt: Text): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Grade, Txt);
        Got := P.Filter.GetFilter(Grade);
        P.Close();
        exit(Got);
    end;

    procedure OptionCaptionSteps(): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Size, 'Second');
        Got := P.Filter.GetFilter(Size);
        P.Filter.SetFilter(Size, 'Beta');
        Got += '|' + P.Filter.GetFilter(Size);
        P.Filter.SetFilter(Size, 'Beta');
        Got += '|' + P.Filter.GetFilter(Size);
        P.Close();
        exit(Got);
    end;

    procedure Typed(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E.SetRange(Open, true);
        E.SetRange(Positive, false);
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive) + '|' + E.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure AsText(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E.SetFilter(Open, '%1', true);
        E.SetFilter(Positive, 'Yes');
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive);
        P.Close();
        exit(Got);
    end;

    procedure TestPageSteps(): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Open, 'Yes');
        Got := P.Filter.GetFilter(Open);
        P.Filter.SetFilter(Positive, 'yes');
        Got += '|' + P.Filter.GetFilter(Positive);
        P.Filter.SetFilter(Open, 'Yes');
        Got += '|' + P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure HandedInGroupThree(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E."Entry No." := 1; E.Open := true; E.Insert();
        E.FilterGroup(3);
        E.SetRange(Open, true);
        E.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure ActionOnACardTheTestFilteredToNoRow(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card"; Got: Text;
    begin
        E."Entry No." := 1; E.Insert();
        P.OpenView();
        P.Filter.SetFilter(Tag, 'X');
        P.SetOpen.Invoke();
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure ActionAfterTestPageSetFilter(): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Positive, 'Yes');
        P.SetOpen.Invoke();
        Got := P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive);
        P.Close();
        exit(Got);
    end;

    procedure RunCloseOpenView(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        P.OpenView();
        P.SetOpen.Invoke();
        Got += '|' + P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure EditableList(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Editable List"; Got: Text;
    begin
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Editable List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;
    local procedure SeedFour()
    var E: Record "Bool Rec Entry";
    begin
        E."Entry No." := 1; E.Open := false; E.Grade := E.Grade::Quote; E.Tag := ''; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Grade := E.Grade::"Order"; E.Tag := 'B'; E.Insert();
        E."Entry No." := 3; E.Open := false; E.Grade := E.Grade::Quote; E.Tag := ''; E.Insert();
        E."Entry No." := 4; E.Open := true; E.Grade := E.Grade::"Order"; E.Tag := 'B'; E.Insert();
    end;

    // The Card stands on row 3 and an action ends with the view named by `Which`.
    procedure CardEndView(Which: Text): Text
    var P: TestPage "Bool Rec Card";
    begin
        SeedFour();
        P.OpenView();
        P.GoToKey(3);
        case Which of
            'plain': P.SetOpen.Invoke();
            'descending': P.SetDescending.Invoke();
            'other key': P.SetOtherKey.Invoke();
            'marked only': P.SetMarkedOnly.Invoke();
            'group 2': P.SetGroup2.Invoke();
            'option': P.SetKindOrder.Invoke();
            'code': P.SetTagB.Invoke();
            'flag false': P.SetOpenFalse.Invoke();
            'non-key integer': P.SetPositiveRange.Invoke();
        end;
        exit(P."Entry No.".Value());
    end;

    procedure CardWithPart(Which: Text): Text
    var A: TestPage "Bool Rec Card ListPart Link"; B: TestPage "Bool Rec Card ListPart NoLink"; C: TestPage "Bool Rec Card CardPart";
        D: TestPage "Bool Rec Card SystemPart"; F: TestPage "Bool Rec Card Kids Trigger";
    begin
        SeedFour();
        case Which of
            'listpart link': begin A.OpenView(); A.GoToKey(3); A.SetOpen.Invoke(); exit(A."Entry No.".Value()); end;
            'listpart no link': begin B.OpenView(); B.GoToKey(3); B.SetOpen.Invoke(); exit(B."Entry No.".Value()); end;
            'cardpart': begin C.OpenView(); C.GoToKey(3); C.SetOpen.Invoke(); exit(C."Entry No.".Value()); end;
            'systempart': begin D.OpenView(); D.GoToKey(3); D.SetOpen.Invoke(); exit(D."Entry No.".Value()); end;
            'part with trigger': begin F.OpenView(); F.GoToKey(3); F.SetOpen.Invoke(); exit(F."Entry No.".Value()); end;
        end;
    end;

    procedure OtherWriters(Which: Text): Text
    var E: Record "Bool Rec Entry"; I: TestPage "Bool Rec Init List"; C: TestPage "Bool Rec Copy List"; F: TestPage "Bool Rec Recfilter List"; R: TestPage "Bool Rec RecordRef List"; Got: Text;
    begin
        SeedFour();
        case Which of
            'oninit':
                begin
                    I.OpenView();
                    Got := I.Filter.GetFilter(Open);
                    I.Close();
                end;
            'copyfilter into rec':
                begin
                    E.SetRange(Open, true);
                    C.Trap();
                    Page.Run(Page::"Bool Rec Copy List", E);
                    C."Entry No.".Drilldown();
                    C.NoOp.Invoke();
                    Got := C.Filter.GetFilter(Open);
                    C.Close();
                end;
            'recordref round trip':
                begin
                    E.SetRange(Open, true);
                    R.Trap();
                    Page.Run(Page::"Bool Rec RecordRef List", E);
                    R."Entry No.".Drilldown();
                    R.NoOp.Invoke();
                    Got := R.Filter.GetFilter(Open);
                    R.Close();
                end;
            'setrecfilter':
                begin
                    E.SetRange(Open, true);
                    F.Trap();
                    Page.Run(Page::"Bool Rec Recfilter List", E);
                    F."Entry No.".Drilldown();
                    F.NoOp.Invoke();
                    Got := F.Filter.GetFilter(Open);
                    F.Close();
                end;
        end;
        exit(Got);
    end;

    procedure ValidateWrites(Which: Text): Text
    var V: Record "Bool Rec Val"; P: TestPage "Bool Rec Val List"; Got: Text;
    begin
        V."Entry No." := 1; V.Open := true; V.Insert();
        V."Entry No." := 2; V.Open := true; V.Insert();
        V.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Val List", V);
        P.First();
        if Which = 'table' then
            P.Tag.SetValue('X')
        else
            P.Note.SetValue('Y');
        P.NoOp.Invoke();
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure SelectionFilterIntoRec(): Text
    var K: Record "Bool Rec Key"; P: TestPage "Bool Rec Key List"; Got: Text;
    begin
        K.Open := true; K.Insert();
        K.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Key List", K);
        P.First();
        P.Open.Drilldown();
        P.NoOp.Invoke();
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure TriggerSetsFilter(Which: Text): Text
    var E: Record "Bool Rec Entry"; D: TestPage "Bool Rec Trigger List"; P: TestPage "Bool Rec Row Trigger List"; Got: Text;
    begin
        SeedFour();
        case Which of
            'record':
                begin
                    E.SetRange(Open, true);
                    P.Trap();
                    Page.Run(Page::"Bool Rec Row Trigger List", E);
                    P.First();
                    Got := P.Filter.GetFilter(Open);
                    P.Close();
                end;
            'drill':
                begin
                    E.SetRange(Open, true);
                    D.Trap();
                    Page.Run(Page::"Bool Rec Trigger List", E);
                    D."Entry No.".Drilldown();
                    Got := D.Filter.GetFilter(Open);
                    D.Close();
                end;
            'drill then no-op action':
                begin
                    E.SetRange(Open, true);
                    D.Trap();
                    Page.Run(Page::"Bool Rec Trigger List", E);
                    D."Entry No.".Drilldown();
                    D.NoOp.Invoke();
                    Got := D.Filter.GetFilter(Open);
                    D.Close();
                end;
            'drill then replace':
                begin
                    D.OpenView();
                    D.Filter.SetFilter(Positive, 'Yes');
                    D."Entry No.".Drilldown();
                    D.Filter.SetFilter(Open, 'Yes');
                    Got := D.Filter.GetFilter(Positive);
                    D.Close();
                end;
            'after a test set filter':
                begin
                    P.OpenView();
                    P.Filter.SetFilter(Tag, 'B');
                    P.First();
                    Got := P.Filter.GetFilter(Open);
                    P.Close();
                end;
        end;
        exit(Got);
    end;

    // Open reads after: Open Yes, `Txt` on Size or Grade, Open Yes again (the second replaces a filter).
    procedure OptionTextThenReplace(UseSize: Boolean; Txt: Text): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Open, 'Yes');
        if UseSize then
            P.Filter.SetFilter(Size, Txt)
        else
            P.Filter.SetFilter(Grade, Txt);
        P.Filter.SetFilter(Open, 'Yes');
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure EditableListOptions(Which: Text): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Editable List"; Got: Text;
    begin
        E."Entry No." := 1; E.Size := E.Size::First; E.Grade := E.Grade::Quote; E.Open := true; E.Insert();
        E."Entry No." := 2; E.Size := E.Size::Second; E.Grade := E.Grade::"Order"; E.Open := true; E.Insert();
        E."Entry No." := 3; E.Size := E.Size::Second; E.Grade := E.Grade::Invoice; E.Open := false; E.Insert();
        Clear(E);
        case Which of
            'one option': E.SetRange(Size, E.Size::Second);
            'option and boolean': begin E.SetRange(Size, E.Size::Second); E.SetRange(Open, true); end;
            'two options': begin E.SetRange(Size, E.Size::Second); E.SetRange(Grade, E.Grade::"Order"); end;
            'option in group 2': begin E.FilterGroup(2); E.SetRange(Size, E.Size::Second); E.FilterGroup(0); end;
        end;
        P.Trap();
        Page.Run(Page::"Bool Rec Editable List", E);
        if P.First() then
            repeat
                Got += P."Entry No.".Value() + ',';
            until not P.Next();
        P.Close();
        exit(Got);
    end;

    // Page 38 of the reporter: a Card action, a table procedure, Page.Run(Id, Rec) of a List with a sort-only SourceTableView,
    // OnOpenPage with an integration event and Find, field OnDrillDown, systemparts.
    procedure OwnerCardRoute(): Text
    var O: Record "Bool Rec Owner"; C: TestPage "Bool Rec Owner Card"; P: TestPage "Bool Rec Replica"; Got: Text;
    begin
        SeedFour();
        O.Id := 1; O.Insert();
        C.OpenView();
        P.Trap();
        C.Show.Invoke();
        Got := P.Filter.GetFilter(Open);
        P.Close();
        C.Close();
        exit(Got);
    end;
}
"#;

#[test]
fn a_boolean_the_handed_record_filters_reads_as_a_number() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "Typed")), "1|0|Yes");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
    assert_eq!(text(run_in(SRC, "T", "AsText")), "1|1");
}

#[test]
fn a_value_the_test_page_set_reads_yes_until_a_filter_is_replaced() {
    take_hits();
    // `yes` on a field without a filter applies nothing; the replaced Open reads its number.
    assert_eq!(text(run_in(SRC, "T", "TestPageSteps")), "Yes||1");
    assert!(take_hits().contains(&Assumption::TestFilterTestSetFilterReread));
}

#[test]
fn a_read_that_equals_the_plain_read_runs_under_no_assumption() {
    // A handed filter in group 3 reads `1` without the rule too.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "HandedInGroupThree")), "1");
    assert!(!take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn an_action_on_a_card_that_had_no_row_keeps_the_rule() {
    // The action filtered nothing away: the Card stays open and reads on
    // (corpus-pr2568:"LT SQZ Trap Tests"/SQZ_trap_card_step_action).
    take_hits();
    assert_eq!(
        text(run_in(SRC, "T", "ActionOnACardTheTestFilteredToNoRow")),
        "1"
    );
    assert!(take_hits().contains(&Assumption::TestFilterTestSetFilterReread));
}

#[test]
fn an_action_that_changes_the_filters_after_a_test_page_set_filter_reads_numbers() {
    // corpus-pr2568:"LT SQZ Trap Tests"/SQZ_trap_oview_step_action `FLAG`: both filters read 1 after the action.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "ActionAfterTestPageSetFilter")), "1|1");
    assert!(take_hits().contains(&Assumption::TestFilterTestSetFilterReread));
}

#[test]
fn a_closed_page_reopened_reads_only_its_own_filters() {
    assert_eq!(text(run_in(SRC, "T", "RunCloseOpenView")), "1|1");
}

#[test]
fn an_editable_list_reads_the_number_as_every_page_does() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "EditableList")), "1");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn a_temporary_page_handed_a_database_record_reads_the_number_and_keeps_mains_rows() {
    // The filter reads the number (corpus-pr2568:"LT SQZ Trap Tests"/SQZ_trap_temp_range `FLAG`). BC shows the stored rows of
    // the view (HandedFilterPageFacts.al:2373 PT_Reads); the runner shows the page's own empty table (al-runner issue 10166).
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "TempListHandedDatabaseRecord")), "1");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
    assert_eq!(text(run_in(SRC, "T", "TempListHandedDatabaseRecordWalk")), "No");
    assert_eq!(text(run_in(SRC, "T", "TempListHandedDatabaseRecordGoToKey")), "No");
}

#[test]
fn a_temporary_page_handed_a_database_record_whose_view_has_no_stored_row_reads_the_number() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "TempListHandedNoStoredRow")), "1");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn an_option_caption_the_test_page_set_reads_as_the_caption_and_a_member_name_applies_nothing() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "OptionCaptionSteps")), "|Beta|1");
    assert!(take_hits().contains(&Assumption::TestFilterTestSetFilterReread));
}

#[test]
fn a_card_action_that_filters_away_its_row_lands_on_the_next_row_that_passes() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionFiltersRowAway")), "2");
    assert!(take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_action_on_a_view_that_already_had_a_filter_keeps_mains_row() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionAfterAFilter")), "1");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_page_variable_whose_view_was_set_twice_keeps_mains_text() {
    // Exactly one SetTableView before the run is measured (HandedFilterSources.al:887); two calls have no cell.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "TwoSetTableViewsThenRun")), "Yes|");
    assert!(!take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn a_plain_card_lands_after_an_action_that_moved_rec_to_a_failing_row() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionGetOneOpenView")), "2");
    assert!(take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_opened_with_open_edit_keeps_mains_row_after_an_action_that_moved_rec() {
    // HandedFilterCardLanding.al:989 measures OpenEdit with the SetRange body only.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionGetOneOpenEdit")), "1");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_opened_with_open_edit_keeps_mains_row() {
    // HandedFilterCardLanding.al:989 measures OpenEdit with a SetRange body and no assumption entry covers it: main's row.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionOpenEdit")), "1");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_with_row_triggers_keeps_mains_row() {
    // OnAfterGetRecord and OnAfterGetCurrRecord bodies are not checked: main's row and main's log.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionRowTriggers")), "1: R1 R1 R1 C1 ");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_action_that_leaves_no_row_closes_the_card() {
    let r = run_in(SRC, "T", "CardActionLeavesNoRow");
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Error(e)) if e.message == "The TestPage is not open."),
        "{r:?}"
    );
}

// ---- round 5: every reading is narrowed to the cells by equality ----

/// Runs `routine` of codeunit T with one Text argument.
fn run_text(routine: &str, arg: &str) -> String {
    text(run_with(SRC, "T", routine, vec![Value::Text(arg.to_string().into())]).map(|(v, _)| v))
}

/// Runs `routine` of codeunit T with a Boolean and a Text argument.
fn run_flag_text(routine: &str, flag: bool, arg: &str) -> String {
    text(
        run_with(
            SRC,
            "T",
            routine,
            vec![Value::Boolean(flag), Value::Text(arg.to_string().into())],
        )
        .map(|(v, _)| v),
    )
}

#[test]
fn a_card_whose_action_ends_on_the_measured_view_lands() {
    // One group 0 filter on a Boolean field, the primary key ascending (HandedFilterCardLanding.al:853): row 3 lands on 4.
    take_hits();
    assert_eq!(run_text("CardEndView", "plain"), "4");
    assert!(take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_whose_action_ends_on_an_unmeasured_view_keeps_mains_row() {
    // The action starts on row 3 (Open false); each end view is not the one the cells measure (one group 0 filter on a
    // Boolean or an Integer field, the primary key ascending, no MarkedOnly): the Card keeps row 3.
    take_hits();
    for which in [
        "descending",
        "other key",
        "marked only",
        "group 2",
        "option",
        "code",
        "flag false",
        "non-key integer",
    ] {
        assert_eq!(run_text("CardEndView", which), "3", "{which}");
    }
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_with_a_list_part_linked_by_sub_page_link_keeps_mains_row() {
    // HandedFilterCardLanding.al:1005 measures one linked ListPart with a SetRange body; the Card with a part keeps main's row.
    take_hits();
    assert_eq!(run_text("CardWithPart", "listpart link"), "3");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_with_any_other_part_keeps_mains_row() {
    // HandedFilterCardLanding.al:1005 measures a ListPart linked by SubPageLink and nothing else.
    take_hits();
    for which in ["listpart no link", "cardpart", "systempart", "part with trigger"] {
        assert_eq!(run_text("CardWithPart", which), "3", "{which}");
    }
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_filter_a_page_trigger_set_after_the_open_reads_as_main_reads_it() {
    // The record handed Open = true; OnAfterGetRecord (row 2) and OnDrillDown set Open = false: main reads No, not 0.
    take_hits();
    assert_eq!(run_text("TriggerSetsFilter", "record"), "No");
    assert_eq!(run_text("TriggerSetsFilter", "drill"), "No");
    assert_eq!(run_text("TriggerSetsFilter", "after a test set filter"), "No");
    // A no-op action after the DrillDown does not make its filter the action's; a filter a trigger wrote and the test then
    // replaced leaves another field's text as main reads it (`Yes`, not 1).
    assert_eq!(run_text("TriggerSetsFilter", "drill then no-op action"), "No");
    assert_eq!(run_text("TriggerSetsFilter", "drill then replace"), "Yes");
    assert!(!take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn an_option_text_no_cell_measures_keeps_mains_text() {
    // The cells set a member's name, `a|b` of two names, and an OptionCaption's captions (HandedFilterSources.al:1932-:1986,
    // HandedFilterPageFacts.al:2774-:2789). The lowercase name, a range or `<>` of names, and an OptionCaption's member names
    // are not measured: Open, replaced after them, reads Yes.
    take_hits();
    for txt in ["order", "Quote..Order", "<>Order", "Quote|order"] {
        assert_eq!(run_flag_text("OptionTextThenReplace", false, txt), "Yes", "Grade {txt}");
    }
    for txt in ["First|Second", "First..Second", "<>First"] {
        assert_eq!(run_flag_text("OptionTextThenReplace", true, txt), "Yes", "Size {txt}");
    }
}

#[test]
fn an_option_text_the_cells_measure_reads_the_number_after_the_replace() {
    take_hits();
    // The Grade field has three members: every spelling keeps main's text. Only a two-member field is measured.
    assert_eq!(run_flag_text("OptionTextThenReplace", false, "Order"), "Yes");
    assert_eq!(run_flag_text("OptionTextThenReplace", false, "Order|Invoice"), "Yes");
    assert_eq!(run_flag_text("OptionTextThenReplace", true, "Beta"), "1");
    assert_eq!(run_flag_text("OptionTextThenReplace", true, "Alpha|Beta"), "1");
}

#[test]
fn an_editable_list_keeps_the_blank_line_only_for_the_measured_filter_set() {
    // HandedFilterCardLanding.al:1179 (b1a, b2a) and :1197 (b3): one Option value alone or next to one Boolean, Integer or Code
    // filter, all in filter group 0. Two Option filters and an Option filter in group 2 keep main's rows (no blank line).
    take_hits();
    assert_eq!(run_text("EditableListOptions", "one option"), "2,3,0,");
    assert_eq!(run_text("EditableListOptions", "option and boolean"), "2,0,");
    assert!(take_hits().contains(&Assumption::TrappedListOptionFilterNewLine));
    take_hits();
    assert_eq!(run_text("EditableListOptions", "two options"), "2,");
    assert_eq!(run_text("EditableListOptions", "option in group 2"), "2,3,");
    assert!(!take_hits().contains(&Assumption::TrappedListOptionFilterNewLine));
}

#[test]
fn the_reporters_page_reads_the_number_through_a_card_action_and_a_table_procedure() {
    // Base App page 38 of issue 10498: Card action, table procedure, Page.Run(Id, Rec) of a List with a sort-only
    // SourceTableView, OnOpenPage with an integration event and Find, field OnDrillDown, systemparts: Open reads 1.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "OwnerCardRoute")), "1");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn an_option_spelling_no_cell_sent_keeps_mains_text() {
    // HandedFilterSources.al:1294 TestPageSetFilter_Matrix_NotEqual `Option`: page=<>0.
    take_hits();
    // A three-member field and the spellings the cells did not send (`<>Name`, `Name..Name`) keep main's text.
    assert_eq!(run_text("OptionNe", "<>Quote"), "<>Quote");
    assert_eq!(run_text("OptionNe2", "<>Quote"), "<>Quote");
    // `<>0` and `0..1` are the corpus's own cells (HandedFilterSources.al:1277, :1294); the scratch app of PR 2058 runs them.
}

#[test]
fn a_filter_oninit_copyfilter_or_setrecfilter_wrote_reads_as_main_reads_it() {
    // No cell copies a filter into Rec or calls SetRecFilter: Open reads Yes, not 1. CopyFilter counts the record that
    // receives the filter, and the write is told apart though the filter stays the same. A group 0 filter set in OnInit is
    // gone when the page opens: GetFilter reads '' (BC 28.5, probe cells "NB R8 Cells".InitOpenView and InitOpenEdit:
    // `GetFilter=[]`; assumption page-open-drops-oninit-view, corpus PR 2568).
    take_hits();
    assert_eq!(run_text("OtherWriters", "oninit"), "", "oninit");
    for which in ["copyfilter into rec", "setrecfilter", "recordref round trip"] {
        assert_eq!(run_text("OtherWriters", which), "Yes", "{which}");
    }
    assert!(!take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn an_identical_filter_a_table_trigger_or_subscriber_wrote_reads_as_main_reads_it() {
    // The page was handed Open = true. A validate trigger or a subscriber writes the same filter on Rec, and a later no-op action
    // is not the writer: Open reads Yes, not 1.
    take_hits();
    assert_eq!(run_text("ValidateWrites", "table"), "Yes");
    assert_eq!(run_text("ValidateWrites", "subscriber"), "Yes");
    assert!(!take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn a_card_action_with_a_statement_no_cell_ran_keeps_mains_row() {
    // The cells ran SetRange, Update(false), the finds, Get, Next and Modify (HandedFilterCardLanding.al:125-:215). An action that
    // also saves, inserts, deletes or renames keeps the row main shows (1), not the row the filter lands on (2).
    take_hits();
    for which in ["update true", "save record", "insert", "delete", "rename"] {
        assert_eq!(run_text("CardActionUnmeasured", which), "1", "{which}");
    }
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_action_that_calls_a_procedure_keeps_mains_row() {
    // No Card cell calls a procedure: the body is not followed, whatever the procedure does (HandedFilterCardLanding.al:125-:215).
    take_hits();
    assert_eq!(run_text("CardActionDeep", "deep"), "1");
    assert_eq!(run_text("CardActionDeep", "cycle"), "1");
    assert_eq!(run_text("CardActionDeep", "deep insert"), "1");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_boolean_view_with_no_matching_row_at_or_after_the_start_row_keeps_mains_row() {
    // The cells' rows 1 to 4 start on a row with a match at or after it (HandedFilterCardLanding.al:853-:973).
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionMatchBeforeStart")), "3");
    assert_eq!(text(run_in(SRC, "T", "CardActionNoMatch")), "1");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_that_an_action_landed_or_closed_opens_again_on_the_same_variable() {
    // The landing mark ends with the open it belongs to: Close, or the close the landing itself made, then OpenView and GoToKey
    // on the same TestPage variable are calls of a fresh page, not of a landed one.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionLandThenReopen")), "1");
    // The Card the landing itself closed opens again on the same variable on row 1 (HandedFilterCardLanding.al Calls_IdNone_Reopen_Start1,
    // corpus PR 2058 at d993559723), and GoToKey(2) moves to row 2.
    assert_eq!(text(run_in(SRC, "T", "CardActionClosedThenReopen")), "2");
}

#[test]
fn a_selection_filter_written_into_rec_reads_as_main_reads_it() {
    // SetSelectionFilter(Rec) replaces Rec's filters by its primary key's: here Open = true again, the filter the page was
    // handed. The write is not a measured one: Open reads Yes, not 1.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "SelectionFilterIntoRec")), "Yes");
    assert!(!take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

/// Runs `CardLandedSetFilter`: the GetFilter text and whether the landing assumption ran.
fn landed_set_filter(first: &str, second: &str, chain: &str, action: bool) -> String {
    use al_builtins::value::Value;
    take_hits();
    let args = vec![
        Value::Text(first.into()),
        Value::Text(second.into()),
        Value::Text(chain.into()),
        Value::Boolean(action),
    ];
    text(al_testkit::run_with(SRC, "T", "CardLandedSetFilter", args).map(|(v, _)| v))
}

#[test]
fn a_landed_card_reads_a_number_after_the_first_set_filter_zero_or_one_over_the_landing_flag_filter() {
    // HandedFilterCardLanding.al:1999 and :2016 `sf-flag0`, :2000 and :2017 `sf-flag1`: BC reads 0 and 1, main's code reads No and Yes.
    assert_eq!(landed_set_filter("0", "", "", true), "0");
    assert_eq!(landed_set_filter("1", "", "", true), "1");
}

#[test]
fn a_landed_card_reads_the_number_after_every_set_filter_that_replaces_a_filter() {
    // corpus-pr2568:"LT SQZ Entry Card Tests"/SQZ_entry_landed_set_*: empty, no, 1_0, 0_0, empty_0, 0_1. A clear takes the
    // landing's filter off, so the `0` after it replaces none and reads `No`.
    for (a, b, want) in [
        ("", "", ""),
        ("No", "", "0"),
        ("1", "0", "0"),
        ("0", "0", "0"),
        ("", "0", "No"),
        ("0", "1", "1"),
    ] {
        assert_eq!(landed_set_filter(a, b, "", true), want, "{a:?} then {b:?}");
    }
}

#[test]
fn a_landed_card_reads_the_number_whatever_call_comes_between_the_set_filter_and_the_read() {
    // corpus-pr2568:"LT SQZ Entry Card Tests"/SQZ_entry_landed_set_0_then_<chain>, one cell per line.
    for (chain, want) in [
        ("invoke", "1"),
        ("id", "0"),
        ("first", "0"),
        ("last", "0"),
        ("previous", "0"),
        ("goto", "0"),
        ("ascending", "0"),
        ("setcurrentkey", "0"),
        ("asinteger", "0"),
        // `Value` with an argument is a write (controls.rs `assign_control_value`).
        ("valuewrite", "0"),
        ("reopen", ""),
    ] {
        assert_eq!(landed_set_filter("0", "", chain, true), want, "chain {chain}");
    }
}

#[test]
fn a_landed_card_keeps_serving_the_number_over_control_reads_and_get_filter() {
    // The cells' helper reads the controls and Filter.GetFilter(Id) before the Flag read (HandedFilterCardLanding.al :543, :1264).
    for chain in ["value", "getid", "repeat"] {
        assert_eq!(landed_set_filter("0", "", chain, true), "0", "chain {chain}");
    }
}

#[test]
fn a_card_no_action_filtered_reads_the_first_set_filter_as_the_record_does() {
    // corpus-pr2568:"LT SQZ Entry Card Tests"/SQZ_entry_none_set_0 and SQZ_entry_none_set_1.
    assert_eq!(landed_set_filter("0", "", "", false), "No");
    assert_eq!(landed_set_filter("1", "", "", false), "Yes");
}

/// Runs `CardLandedLaterAction`: a landing, a later action of main's code, then the first SetFilter '0' and GetFilter of a field.
fn landed_later_action(landing: &str, later: &str, field: &str) -> String {
    use al_builtins::value::Value;
    take_hits();
    let args = vec![
        Value::Text(landing.into()),
        Value::Text(later.into()),
        Value::Text(field.into()),
    ];
    text(al_testkit::run_with(SRC, "T", "CardLandedLaterAction", args).map(|(v, _)| v))
}

#[test]
fn a_flag_filter_a_later_action_set_reads_the_number_while_the_card_has_a_row() {
    // The later action leaves no row: BC closes the Card and the SetFilter raises `The TestPage is not open.`
    // (corpus-pr2568:"LT SQZ Entry Card Tests"/SQZ_entry_landed_three_action_open_set_0 and
    // SQZ_entry_landed_open_action_positive_set_0). The runner keeps the Card open and reads `No` (al-runner issue 11858).
    assert_eq!(landed_later_action("three", "open", "open"), "No");
    assert_eq!(landed_later_action("open", "positive", "positive"), "No");
    // The same action again: the Card keeps its row (SQZ_entry_landed_open_action_open_set_0).
    assert_eq!(landed_later_action("open", "open", "open"), "0");
    // No later action: the cells' own sequence.
    assert_eq!(landed_later_action("open", "", "open"), "0");
}

#[test]
fn a_call_between_the_landing_and_the_first_flag_set_filter_does_not_change_the_reading() {
    use al_builtins::value::Value;
    // corpus-pr2568:"LT SQZ Entry Card Tests"/SQZ_entry_landed_<call>_set_0, one cell per line.
    for (pre, want) in [
        ("first", "0"),
        ("last", "0"),
        ("previous", "0"),
        ("goto", "0"),
        ("setvalue", "0"),
        ("asinteger", "0"),
        ("setcurrentkey", "0"),
        ("ascending", "0"),
        ("id", "0"),
        ("tag", "0"),
        ("", "0"),
        ("value", "0"),
        ("getid", "0"),
        ("getflag", "0"),
    ] {
        take_hits();
        let got =
            text(al_testkit::run_with(SRC, "T", "CardLandedBefore", vec![Value::Text(pre.into())]).map(|(v, _)| v));
        assert_eq!(got, want, "before {pre}");
    }
}

// ---- round 11: a handed filter reads the number whatever wrote it and whatever OnInit did ----

const NOTES_SRC: &str = r#"
table 50190 "Note Row" { fields { field(1; "No."; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Flag, "No.") { } } }
table 50191 "Note Cfg" { fields { field(1; PK; Code[10]) { } field(2; Form; Code[20]) { } } keys { key(PK; PK) { } } }
page 50192 "Note List"
{
    PageType = List; SourceTable = "Note Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }
    trigger OnInit()
    var Cfg: Record "Note Cfg"; Src: Record "Note Row";
    begin
        Cfg.Get('');
        case Cfg.Form of
            'RESET': Rec.Reset();
            'SAME': Rec.SetRange(Flag, true);
            'VIEW': Rec.SetView('WHERE(Flag=CONST(false))');
            'CFIL': begin Src.SetRange(Flag, false); Src.CopyFilter(Flag, Rec.Flag); end;
        end;
    end;
}
codeunit 50193 T
{
    var Seen: Text;
    procedure Go(Writer: Text; Init: Text): Text
    var Cfg: Record "Note Cfg"; Row: Record "Note Row"; Src: Record "Note Row"; P: TestPage "Note List";
    begin
        Row."No." := 1; Row.Flag := true; Row.Insert();
        Cfg.Form := Init; Cfg.Insert();
        Row.Reset();
        case Writer of
            'RANGE': Row.SetRange(Flag, true);
            'CFILTER': begin Src.SetRange(Flag, true); Src.CopyFilter(Flag, Row.Flag); end;
            'SETVIEW': Row.SetView('WHERE(Flag=CONST(true))');
            'COPY': begin Src.SetRange(Flag, true); Row.Copy(Src); end;
            'RECFILTER': begin Row.Get(true, 1); Row.SetRecFilter(); end;
        end;
        P.Trap();
        Page.Run(Page::"Note List", Row);
        exit(P.Filter.GetFilter(Flag));
    end;
}
"#;

#[test]
fn a_handed_filter_reads_the_number_whatever_wrote_it_and_whatever_oninit_did() {
    // corpus-pr2568:"LT SQX Handed Writer Tests" (BC 28.5).
    let get = |writer: &str, init: &str| {
        let args = vec![
            Value::Text(writer.to_string().into()),
            Value::Text(init.to_string().into()),
        ];
        text(run_with(NOTES_SRC, "T", "Go", args).map(|(v, _)| v))
    };
    for writer in ["RANGE", "CFILTER", "SETVIEW", "COPY", "RECFILTER"] {
        for init in ["NONE", "RESET", "SAME", "VIEW", "CFIL"] {
            assert_eq!(get(writer, init), "1", "{writer} {init}");
        }
    }
}
