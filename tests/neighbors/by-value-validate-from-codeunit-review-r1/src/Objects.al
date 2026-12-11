// The OnValidate of Name hands Rec by value to a procedure of its own table (Proc(Rec)), the one of Code2 as
// Rec.Proc(Rec), the one of Code3 hands xRec; Code4 runs TestField(Code4) first, Code5 TestField(Kind). Each logs the
// copy's view. Other validates Name inside its own OnValidate, Code6 validates Code3 there (xRec of a nested Validate),
// Code7 hands Rec on through a local procedure; OnInsert, OnModify and RunValidate validate Name when Starter says so.
table 50880 "BVR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
        field(3; Kind; Integer) { }
        field(4; Flag; Boolean) { }
        field(5; Code2; Code[10])
        {
            trigger OnValidate()
            begin
                Rec.CheckRec(Rec);
            end;
        }
        field(6; Code3; Code[10])
        {
            trigger OnValidate()
            begin
                Check(xRec);
            end;
        }
        field(7; Code4; Code[10])
        {
            trigger OnValidate()
            begin
                TestField(Code4);
                Check(Rec);
            end;
        }
        field(8; Code5; Code[10])
        {
            trigger OnValidate()
            begin
                TestField(Kind);
                Check(Rec);
            end;
        }
        field(9; Other; Text[20])
        {
            trigger OnValidate()
            begin
                Validate(Name, 'X');
            end;
        }
        field(10; Starter; Integer) { }
        field(11; Code6; Code[10])
        {
            trigger OnValidate()
            begin
                Validate(Code3, 'X');
            end;
        }
        field(12; Code7; Code[10])
        {
            trigger OnValidate()
            begin
                CheckLocal();
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    trigger OnInsert()
    begin
        if Starter = 1 then
            Validate(Name, 'X');
    end;

    trigger OnModify()
    begin
        if Starter = 2 then
            Validate(Name, 'X');
    end;

    procedure RunValidate()
    begin
        Validate(Name, 'X');
    end;

    local procedure CheckLocal()
    begin
        Check(Rec);
    end;

    local procedure Check(Row: Record "BVR Row")
    var
        Log: Codeunit "BVR Log";
    begin
        Log.Put(StrSubstNo('f={%1} n=%2 key=%3 asc=%4 grp=%5 temp=%6', Row.GetFilters(), Row.Count(), Row.CurrentKey(),
            Row.Ascending(), Row.FilterGroup(), Row.IsTemporary()), Row.Id);
    end;

    procedure CheckRec(Row: Record "BVR Row")
    begin
        Check(Row);
    end;
}

// A field of a table extension whose OnValidate hands Rec on to a procedure of the base table.
tableextension 50896 "BVR Row Ext" extends "BVR Row"
{
    fields
    {
        field(50896; ExtCode; Code[10])
        {
            trigger OnValidate()
            begin
                Rec.CheckRec(Rec);
            end;
        }
    }
}

// A table whose procedure runs the Validate statement on a record a codeunit hands it by var.
table 50881 "BVR Src"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    procedure ValidateRow(var R: Record "BVR Row")
    begin
        R.Validate(Name, 'T');
    end;
}

// Pages whose action runs the Validate statement on the page's own Rec: a card, a list, and a list that sets a group-2
// filter in OnOpenPage.
page 50882 "BVR Row Card"
{
    PageType = Card;
    SourceTable = "BVR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }

    actions
    {
        area(Processing)
        {
            action(SetName)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Validate(Name, 'P');
                end;
            }
        }
    }
}

page 50889 "BVR Row List"
{
    PageType = List;
    SourceTable = "BVR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }

    actions
    {
        area(Processing)
        {
            action(SetName)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Validate(Name, 'P');
                end;
            }
        }
    }
}

page 50892 "BVR Flag List"
{
    PageType = List;
    SourceTable = "BVR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }

    actions
    {
        area(Processing)
        {
            action(SetName)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Validate(Name, 'P');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(0);
    end;
}

codeunit 50883 "BVR Log"
{
    SingleInstance = true;

    var
        Last: Text;
        LastId: Integer;

    procedure Put(Value: Text; Id: Integer)
    begin
        Last := Value;
        LastId := Id;
    end;

    procedure Take() Result: Text
    begin
        Result := Last;
        Last := '';
    end;

    procedure TakeId() Result: Integer
    begin
        Result := LastId;
        LastId := 0;
    end;
}

// The shapes of the cells of corpus PR 2060 (BVH Validate Helper), and next to them the views and starts no cell has.
codeunit 50884 "BVR Helper"
{
    var
        G: Record "BVR Row";

    // Base App's shape: a filter on the name, a FindFirst that finds nothing, Init, Validate.
    procedure FailedFindInit(Mode: Integer)
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Name, 'NEW');
        if R.FindFirst() then
            exit;
        R.Init();
        R.Id := 9;
        ValidateCode(R, Mode);
    end;

    [TryFunction]
    procedure TryFailedFindInit(Mode: Integer)
    begin
        FailedFindInit(Mode);
    end;

    procedure Group0FindFirst(Mode: Integer)
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        ValidateCode(R, Mode);
    end;

    procedure FilterNoRead()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.SetRange(Flag, true);
        ValidateCode(R, 1);
    end;

    procedure ReadThenInit()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Init();
        ValidateCode(R, 1);
    end;

    procedure SecondaryKeyRead()
    var
        R: Record "BVR Row";
    begin
        R.SetCurrentKey(Name);
        R.SetRange(Kind, 1);
        R.FindFirst();
        ValidateCode(R, 1);
    end;

    procedure AssignFieldAfterRead()
    var
        R: Record "BVR Row";
    begin
        R.FindFirst();
        R.Kind := 5;
        ValidateCode(R, 1);
    end;

    // A row just written by Insert or Modify, with a group-0 filter or none.
    procedure InsertedRow(Filtered: Boolean)
    var
        R: Record "BVR Row";
    begin
        if Filtered then
            R.SetRange(Kind, 1);
        R.Init();
        R.Id := 20;
        R.Kind := 1;
        R.Insert();
        ValidateCode(R, 1);
    end;

    procedure ModifiedRow(Filtered: Boolean)
    var
        R: Record "BVR Row";
    begin
        if Filtered then
            R.SetRange(Kind, 1);
        R.FindFirst();
        R.Flag := false;
        R.Modify();
        ValidateCode(R, 1);
    end;

    // A temporary record holding two rows of its own (the table holds three).
    procedure TempGroup0FindFirst()
    var
        T: Record "BVR Row" temporary;
    begin
        FillTemp(T);
        T.SetRange(Kind, 1);
        T.FindFirst();
        ValidateCode(T, 1);
    end;

    procedure TempFailedFindInit()
    var
        T: Record "BVR Row" temporary;
    begin
        FillTemp(T);
        T.SetRange(Name, 'NEW');
        if T.FindFirst() then
            exit;
        T.Init();
        T.Id := 9;
        ValidateCode(T, 1);
    end;

    local procedure FillTemp(var T: Record "BVR Row" temporary)
    begin
        T.Init();
        T.Id := 7;
        T.Kind := 1;
        T.Insert();
        T.Init();
        T.Id := 8;
        T.Kind := 2;
        T.Insert();
    end;

    // A filter on Flag in group `Group`, the record standing in group `Standing` when it validates, with or without a
    // group-0 filter on Kind.
    procedure GroupFilter(Group: Integer; Standing: Integer; Group0Filter: Boolean)
    var
        R: Record "BVR Row";
    begin
        if Group0Filter then
            R.SetRange(Kind, 1);
        R.FilterGroup(Group);
        R.SetRange(Flag, true);
        R.FilterGroup(Standing);
        R.FindFirst();
        ValidateCode(R, 1);
    end;

    procedure KeyDescending(Secondary: Boolean)
    var
        R: Record "BVR Row";
    begin
        if Secondary then
            R.SetCurrentKey(Name);
        R.Ascending(false);
        R.SetRange(Kind, 1);
        R.FindFirst();
        ValidateCode(R, 1);
    end;

    // A global Record variable of this codeunit.
    procedure GlobalGroup0FindFirst()
    begin
        G.SetRange(Kind, 1);
        G.FindFirst();
        ValidateCode(G, 1);
    end;

    procedure GlobalFailedFindInit()
    begin
        G.SetRange(Name, 'NEW');
        if G.FindFirst() then
            exit;
        G.Init();
        G.Id := 9;
        ValidateCode(G, 1);
    end;

    procedure GlobalSetView()
    begin
        G.SetCurrentKey(Name);
        G.SetRange(Kind, 1);
        G.FindFirst();
    end;

    procedure GlobalValidate()
    begin
        ValidateCode(G, 1);
    end;

    // The record filled from a source with a group-0 filter (rich: a secondary key descending and a group-2 filter too) by
    // Copy or by :=.
    procedure FromSource(UseCopy: Boolean; Rich: Boolean)
    var
        R: Record "BVR Row";
        Src: Record "BVR Row";
    begin
        if Rich then begin
            Src.SetCurrentKey(Name);
            Src.Ascending(false);
        end;
        Src.SetRange(Kind, 1);
        if Rich then begin
            Src.FilterGroup(2);
            Src.SetRange(Flag, true);
            Src.FilterGroup(0);
        end;
        Src.FindFirst();
        if UseCopy then
            R.Copy(Src)
        else
            R := Src;
        ValidateCode(R, 1);
    end;

    // A secondary key descending, a group-0 and a group-2 filter (BVH Own Helper.RichView).
    procedure RichView(Mode: Integer)
    var
        R: Record "BVR Row";
    begin
        R.SetCurrentKey(Name);
        R.Ascending(false);
        R.SetRange(Kind, 1);
        R.FilterGroup(2);
        R.SetRange(Flag, true);
        R.FilterGroup(0);
        R.FindFirst();
        ValidateCode(R, Mode);
    end;

    // The record states of corpus PR 2060 at 65a023b96e, ByValueHandOnView.al:2600-2946.
    procedure SetFilterGroup0(Expression: Boolean)
    var
        R: Record "BVR Row";
    begin
        if Expression then
            R.SetFilter(Id, '2|3')
        else
            R.SetFilter(Kind, '%1', 1);
        R.FindFirst();
        ValidateCode(R, 1);
    end;

    procedure GetThenValidate(Filtered: Boolean)
    var
        R: Record "BVR Row";
    begin
        if Filtered then
            R.SetRange(Kind, 1);
        R.Get(1);
        ValidateCode(R, 1);
    end;

    procedure ResetBefore()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Reset();
        ValidateCode(R, 1);
    end;

    procedure ClearBefore()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        Clear(R);
        R.Id := 9;
        ValidateCode(R, 1);
    end;

    // Reset, then Init of the record before the Validate (cell :2894).
    procedure ResetInitBefore()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Reset();
        R.Init();
        R.Id := 9;
        ValidateCode(R, 1);
    end;

    // Two Validates in a row whose OnValidate both hand Rec on (cells :2922, :2946); First gets the log of the first.
    procedure TwoHandOnValidates(var First: Text)
    var
        R: Record "BVR Row";
        Log: Codeunit "BVR Log";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        ValidateCode(R, 2);
        First := Log.Take();
        ValidateCode(R, 1);
    end;

    procedure SecondValidate()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Validate(Kind, 1);
        ValidateCode(R, 1);
    end;

    procedure TestFieldBefore()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.TestField(Id);
        ValidateCode(R, 1);
    end;

    // The Validate on each row of a FindSet loop (ForUpdate: FindSet(true)), in the primary key or the key Name.
    procedure FindSetLoop(ForUpdate: Boolean; SecondaryKey: Boolean)
    var
        R: Record "BVR Row";
    begin
        if SecondaryKey then
            R.SetCurrentKey(Name);
        R.SetRange(Kind, 1);
        if R.FindSet(ForUpdate) then
            repeat
                ValidateCode(R, 1);
            until R.Next() = 0;
    end;

    // View facts no cell has: marks with MarkedOnly, a field sorted by SetAscending, SetLoadFields and a read, an ad hoc key.
    procedure MarkedOnly()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Mark(true);
        R.MarkedOnly(true);
        ValidateCode(R, 1);
    end;

    procedure SetAscendingField()
    var
        R: Record "BVR Row";
    begin
        R.SetCurrentKey(Name);
        R.SetAscending(Name, false);
        R.SetRange(Kind, 1);
        R.FindFirst();
        ValidateCode(R, 1);
    end;

    procedure LoadFieldsRead()
    var
        R: Record "BVR Row";
    begin
        R.SetLoadFields(Name);
        R.SetRange(Kind, 1);
        R.FindFirst();
        ValidateCode(R, 1);
    end;

    procedure AdHocKey()
    var
        R: Record "BVR Row";
    begin
        R.SetCurrentKey(Kind);
        R.SetRange(Kind, 1);
        R.FindFirst();
        ValidateCode(R, 1);
    end;

    // Other starts of the OnValidate: FieldRef.Validate, Validate with a Variant value, the Validate in a table procedure.
    procedure FieldRefValidate()
    var
        R: Record "BVR Row";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        RecRef.GetTable(R);
        FRef := RecRef.Field(2);
        FRef.Validate('X');
    end;

    procedure VariantValidate()
    var
        R: Record "BVR Row";
        V: Variant;
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        V := 'X';
        R.Validate(Name, V);
    end;

    procedure ValidateInTableProcedure()
    var
        R: Record "BVR Row";
        Src: Record "BVR Src";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        Src.ValidateRow(R);
    end;

    procedure ValidateCode(var R: Record "BVR Row"; Mode: Integer)
    begin
        case Mode of
            1:
                R.Validate(Name, 'X');
            2:
                R.Validate(Code2, 'X');
            3:
                R.Validate(Code3, 'X');
            4:
                R.Validate(Code4, 'X');
            5:
                R.Validate(Code5, 'X');
            6:
                R.Validate(Code6, 'X');
            7:
                R.Validate(Code7, 'X');
            8:
                R.Validate(ExtCode, 'X');
        end;
    end;
}

// A second codeunit level above BVR Helper.
codeunit 50885 "BVR Outer"
{
    procedure FailedFindInit()
    var
        Helper: Codeunit "BVR Helper";
    begin
        Helper.FailedFindInit(1);
    end;
}

codeunit 50886 "BVR Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnValidateIn(var R: Record "BVR Row")
    begin
    end;
}

codeunit 50887 "BVR Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVR Publisher", OnValidateIn, '', false, false)]
    local procedure ValidateIn(var R: Record "BVR Row")
    begin
        R.Validate(Name, 'X');
    end;
}

// A codeunit whose OnRun runs the Validate statement on a local record.
codeunit 50888 "BVR Runner"
{
    trigger OnRun()
    var
        R: Record "BVR Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Validate(Name, 'X');
    end;
}

// A line whose Modify(true) runs the Validate through a subscriber to OnAfterModifyEvent (Kind 8: FailedFindInit, Kind 7:
// Group0FindFirst), and a modal page whose handler runs it.
table 50893 "BVR Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50894 "BVR Line Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"BVR Line", 'OnAfterModifyEvent', '', false, false)]
    local procedure ValidateOnLineModify(var Rec: Record "BVR Line"; var xRec: Record "BVR Line"; RunTrigger: Boolean)
    var
        Helper: Codeunit "BVR Helper";
    begin
        if Rec.Kind = 8 then
            Helper.FailedFindInit(1);
        if Rec.Kind = 7 then
            Helper.Group0FindFirst(1);
    end;
}

page 50895 "BVR Modal"
{
    PageType = Card;
    SourceTable = "BVR Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field(Id; Rec.Id) { } } }
}
