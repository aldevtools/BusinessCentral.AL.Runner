// Neighbors of the statements that go row by row, of a page with a temporary source table and of the rename of related rows.
// Every row is written with 0.0000000000123456789199999999 (28 decimals); a database column holds 0.00000000001234567891.
table 97982 "NB DKY Flow"
{
    fields
    {
        field(1; Dc; Decimal) { }
        field(2; No; Integer) { }
        field(3; HasPlain; Boolean) { FieldClass = FlowField; CalcFormula = exist("NB DKY Plain" where(Id = field(No))); }
    }
    keys { key(PK; Dc) { } }
    trigger OnDelete() begin end;
}
table 97983 "NB DKY Media"
{
    fields { field(1; Dc; Decimal) { } field(2; Pic; Media) { } }
    keys { key(PK; Dc) { } }
}
table 97986 "NB DKY Parent"
{
    fields { field(1; Code; Code[10]) { } field(2; Dc; Decimal) { } }
    keys { key(PK; Code) { } }
}
table 97987 "NB DKY Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Dc; Decimal) { }
        field(3; Ref; Code[10]) { TableRelation = "NB DKY Parent".Code where(Dc = field(Dc)); }
    }
    keys { key(PK; Id) { } }
}
table 97988 "NB DKY Pair"
{
    fields { field(1; Code; Code[10]) { } field(2; Dc; Decimal) { } }
    keys { key(PK; Code, Dc) { } }
}
table 97989 "NB DKY Pair Child"
{
    fields { field(1; Id; Integer) { } field(2; Ref; Code[10]) { TableRelation = "NB DKY Pair".Code; } }
    keys { key(PK; Id) { } }
}
page 97989 "NB DKY Temp List"
{
    PageType = List;
    SourceTable = "NB DKY Pk";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Info; Rec.Info) { } } } }
    trigger OnInit()
    begin
        Rec.Dc := 0.0000000000123456789199999999;
        Rec.Info := 'TEMP';
        Rec.Insert();
    end;
}
codeunit 97989 "NB DKY Row Tests"
{
    Subtype = Test;

    local procedure L28(): Decimal begin exit(0.0000000000123456789199999999); end;

    // The FlowField filter does not change what a DeleteAll(true) with an OnDelete trigger fetches: no row for the long value
    // (corpus PR 2655 DecimalKeyCutDeleteAll.al without the FlowField filter).
    [Test]
    procedure DeleteAll_Trigger_FlowFieldFilter_L28()
    var F: Record "NB DKY Flow";
    begin
        F.DeleteAll();
        F.Dc := L28(); F.Insert();
        F.SetRange(Dc, L28());
        F.SetRange(HasPlain, false);
        F.DeleteAll(true);
        F.Reset();
        if F.Count() <> 1 then Error('%1 rows are left', F.Count());
    end;

    // A DeleteAll without RunTrigger reads the rows of the FlowField filter as a set and finds the row (corpus PR 2981 DecimalCutSets.al).
    [Test]
    procedure DeleteAll_NoTrigger_FlowFieldFilter_L28()
    var F: Record "NB DKY Flow";
    begin
        F.DeleteAll();
        F.Dc := L28(); F.Insert();
        F.SetRange(Dc, L28());
        F.SetRange(HasPlain, false);
        F.DeleteAll();
        F.Reset();
        if F.Count() <> 0 then Error('%1 rows are left', F.Count());
    end;

    // A Media field alone, without a trigger or a subscriber: not measured, the row is deleted as on main
    [Test]
    procedure DeleteAll_MediaField_NoTrigger_L28()
    var M: Record "NB DKY Media";
    begin
        M.DeleteAll();
        M.Dc := L28(); M.Insert();
        M.SetRange(Dc, L28());
        M.DeleteAll();
        M.Reset();
        if M.Count() <> 0 then Error('%1 rows are left', M.Count());
    end;

    // The rows of a page with SourceTableTemporary keep 28 decimals and so does the filter it is handed: not measured, as on main
    [Test]
    procedure Page_TemporarySource_SetTableView_L28()
    var R: Record "NB DKY Pk"; P: Page "NB DKY Temp List"; TP: TestPage "NB DKY Temp List";
    begin
        R.SetRange(Dc, L28());
        P.SetTableView(R);
        TP.Trap();
        P.Run();
        if not TP.First() then Error('the page shows no row');
        if TP.Info.Value() <> 'TEMP' then Error('the page shows row %1', TP.Info.Value());
    end;

    // The where clause of the relation compares two columns: both hold 20 decimals, so the child follows the rename
    [Test]
    procedure Rename_RelationWhereDecimal_L28()
    var P: Record "NB DKY Parent"; C: Record "NB DKY Child";
    begin
        P.DeleteAll(); C.DeleteAll();
        P.Code := 'A'; P.Dc := L28(); P.Insert();
        C.Id := 1; C.Dc := L28(); C.Ref := 'A'; C.Insert();
        P.Rename('B');
        C.Get(1);
        if C.Ref <> 'B' then Error('the child refers to %1', C.Ref);
    end;

    // The blank part of a composite key is renamed while a row relates to it: the runner refuses this rename for a short Decimal part, and
    // finds the row by its stored key, so it refuses it for the long value too
    [Test]
    procedure Rename_BlankPart_CompositeKey_L28_NotRun()
    var P: Record "NB DKY Pair"; C: Record "NB DKY Pair Child";
    begin
        P.DeleteAll(); C.DeleteAll();
        P.Dc := L28(); P.Insert();
        C.Id := 1; C.Insert();
        P.Rename('X', L28());
        Error('the rename ran');
    end;
}
