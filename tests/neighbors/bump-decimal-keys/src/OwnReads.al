// Neighbors of the record statement of AL code: a page's own read of its rows, and a Decimal key field a table extension declares.
page 97987 "NB DKY Pk List"
{
    PageType = List;
    SourceTable = "NB DKY Pk";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Info; Rec.Info) { } } } }
}
page 97988 "NB DKY Plain List"
{
    PageType = List;
    SourceTable = "NB DKY Plain";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
}
table 97985 "NB DKY Opener"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
    // Opens the list page from inside an Insert: the page's read of its rows is the page's own, not the Insert's.
    trigger OnInsert()
    var R: Record "NB DKY Pk";
    begin
        R.SetFilter(Dc, '>=%1', 0.0000000000123456789199999999);
        Page.RunModal(Page::"NB DKY Pk List", R);
    end;
}
tableextension 97989 "NB DKY Base Ext" extends "NB DKY Base"
{
    fields { field(97989; "NB Dc"; Decimal) { } }
    keys { key(NBByDc; "NB Dc") { } }
}
codeunit 97986 "NB DKY Own Read Tests"
{
    Subtype = Test;

    // A list page reads its rows through a '>=' filter of 28 decimals on the primary key: the page rounds it to 18 decimals (no row).
    [Test]
    procedure Page_Pk_FilterGreaterEqual_L28()
    var R: Record "NB DKY Pk"; TP: TestPage "NB DKY Pk List";
    begin
        R.DeleteAll();
        R.Dc := 0.00000000001234567891; R.Info := 'hit'; R.Insert();
        R.SetFilter(Dc, '>=%1', 0.0000000000123456789199999999);
        TP.Trap();
        Page.Run(Page::"NB DKY Pk List", R);
        if TP.First() then Error('the page shows row %1', TP.Info.Value());
        TP.Close();
    end;

    // The same page, opened modally by the OnInsert trigger of another table: the same compare.
    [Test]
    [HandlerFunctions('NoRowShown')]
    procedure Page_InTrigger_Pk_FilterGreaterEqual_L28()
    var R: Record "NB DKY Pk"; O: Record "NB DKY Opener";
    begin
        R.DeleteAll();
        O.DeleteAll();
        R.Dc := 0.00000000001234567891; R.Info := 'hit'; R.Insert();
        O.Id := 1;
        O.Insert(true);
    end;

    [ModalPageHandler]
    procedure NoRowShown(var TP: TestPage "NB DKY Pk List")
    begin
        if TP.First() then Error('the page shows row %1', TP.Info.Value());
    end;

    // A list page reads its rows through a one-value filter of 28 decimals on a field alone in one plain key: the page rounds it to 18.
    [Test]
    procedure Page_Plain_SetRange_L28()
    var R: Record "NB DKY Plain"; TP: TestPage "NB DKY Plain List";
    begin
        R.DeleteAll();
        R.Id := 1; R.Amt := 0.00000000001234567891; R.Insert();
        R.SetRange(Amt, 0.0000000000123456789199999999);
        TP.Trap();
        Page.Run(Page::"NB DKY Plain List", R);
        if TP.First() then;
        TP.Close();
    end;

    // A Decimal field and its key that a table extension declares: the row holds 20 decimals, as on any field
    // (corpus PR 2655 DecimalKeyCutStoredValue.al, Insert_TableExtensionFieldHoldsTwentyDecimals).
    [Test]
    procedure Extension_KeyField_Insert_L28_HoldsTwentyDecimals()
    var R: Record "NB DKY Base"; G: Record "NB DKY Base";
    begin
        R.DeleteAll();
        R.Id := 1; R."NB Dc" := 0.0000000000123456789199999999; R.Insert();
        G.Get(1);
        if G."NB Dc" <> 0.00000000001234567891 then Error('the row holds %1', G."NB Dc");
    end;
}
