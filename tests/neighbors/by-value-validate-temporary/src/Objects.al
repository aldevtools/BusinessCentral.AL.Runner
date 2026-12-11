// A temporary Rec whose field's OnValidate hands Rec (or xRec) by value to a procedure of its own table: the rows T1-T17
// of the temporary matrix of review round 2 of PR 10505. Each hand-on logs the copy: temporary or not, its filters, filter
// group, Count, key, order and the Id it holds. The table holds three rows; a temporary record holds two of its own.
table 51700 "BVT Row"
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
        field(5; Code3; Code[10])
        {
            trigger OnValidate()
            begin
                Check(xRec);
            end;
        }
        field(6; Other; Text[20])
        {
            trigger OnValidate()
            begin
                Validate(Name, 'X');
            end;
        }
        field(7; Starter; Integer) { }
        field(8; Code2; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
        field(9; Code4; Code[10])
        {
            trigger OnValidate()
            begin
                Rec.CheckRec(Rec);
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

    procedure CheckRec(Row: Record "BVT Row")
    begin
        Check(Row);
    end;

    local procedure Check(Row: Record "BVT Row")
    var
        Log: Codeunit "BVT Log";
    begin
        Log.Put(StrSubstNo('temp=%1 f={%2} grp=%3 n=%4 key=%5 asc=%6 id=%7', Row.IsTemporary(), Row.GetFilters(),
            Row.FilterGroup(), Row.Count(), Row.CurrentKey(), Row.Ascending(), Row.Id));
    end;
}

codeunit 51701 "BVT Log"
{
    SingleInstance = true;

    var
        Last: Text;

    procedure Put(Value: Text)
    begin
        Last := Value;
    end;

    procedure Take() Result: Text
    begin
        Result := Last;
        Last := '';
    end;
}

// The Validate statement on a temporary record of this codeunit, in the shapes of the stored cells of corpus PR 2060.
codeunit 51702 "BVT Helper"
{
    var
        GT: Record "BVT Row" temporary;

    procedure FillTemp(var T: Record "BVT Row" temporary)
    begin
        AddTemp(T, 7, 'G', 1, true);
        AddTemp(T, 8, 'H', 1, false);
    end;

    local procedure AddTemp(var T: Record "BVT Row" temporary; NewId: Integer; NewName: Text[50]; NewKind: Integer; NewFlag: Boolean)
    begin
        T.Init();
        T.Id := NewId;
        T.Name := NewName;
        T.Kind := NewKind;
        T.Flag := NewFlag;
        T.Insert();
    end;

    // T1-T4: a filter in group Group, the record standing in group Standing, a group-0 filter when Group0Filter.
    procedure GroupFilter(Group: Integer; Standing: Integer; Group0Filter: Boolean)
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        if Group0Filter then
            T.SetRange(Kind, 1);
        T.FilterGroup(Group);
        T.SetRange(Flag, true);
        T.FilterGroup(Standing);
        T.FindFirst();
        T.Validate(Name, 'X');
    end;

    // T5: SetCurrentKey(Name) and a read, ascending.
    procedure SecondaryKeyRead()
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        T.SetCurrentKey(Name);
        T.SetRange(Kind, 1);
        T.FindFirst();
        T.Validate(Name, 'X');
    end;

    // T6: descending, on the key Name (Secondary) or the primary key.
    procedure KeyDescending(Secondary: Boolean)
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        if Secondary then
            T.SetCurrentKey(Name);
        T.Ascending(false);
        T.SetRange(Kind, 1);
        T.FindFirst();
        T.Validate(Name, 'X');
    end;

    // T7: Get, with or without a group-0 filter.
    procedure GetRow(Filtered: Boolean)
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        if Filtered then
            T.SetRange(Kind, 1);
        T.Get(7);
        T.Validate(Name, 'X');
    end;

    // T8: SetFilter with a placeholder, or a key expression.
    procedure SetFilterRead(Expression: Boolean)
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        if Expression then
            T.SetFilter(Id, '7|8')
        else
            T.SetFilter(Kind, '%1', 1);
        T.FindFirst();
        T.Validate(Name, 'X');
    end;

    // T9: a row just inserted into the temporary table, or just modified there.
    procedure WrittenRow(Modified: Boolean)
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        T.SetRange(Kind, 1);
        if Modified then begin
            T.FindFirst();
            T.Flag := false;
            T.Modify();
        end else begin
            T.Init();
            T.Id := 20;
            T.Kind := 1;
            T.Insert();
        end;
        T.Validate(Name, 'X');
    end;

    // T10: filled from a filtered temporary record by Copy (How 1), by `:=` (How 2) or by Copy sharing the table (How 3).
    procedure FromSource(How: Integer)
    var
        T: Record "BVT Row" temporary;
        Src: Record "BVT Row" temporary;
    begin
        FillTemp(Src);
        Src.SetRange(Kind, 1);
        Src.FindFirst();
        case How of
            1:
                T.Copy(Src);
            2:
                T := Src;
            3:
                T.Copy(Src, true);
        end;
        T.Validate(Name, 'X');
    end;

    // T11: Reset (Mode 1), Clear (Mode 2) or Init (Mode 3) after a read.
    procedure AfterRead(Mode: Integer)
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        T.SetRange(Kind, 1);
        T.FindFirst();
        case Mode of
            1:
                T.Reset();
            2:
                begin
                    Clear(T);
                    T.Id := 9;
                end;
            3:
                begin
                    T.Init();
                    T.Id := 9;
                end;
        end;
        T.Validate(Name, 'X');
    end;

    // T12: the Validate on each row of a FindSet loop (ForUpdate: FindSet(true)), on the primary key or the key Name.
    procedure FindSetLoop(ForUpdate: Boolean; SecondaryKey: Boolean)
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        if SecondaryKey then
            T.SetCurrentKey(Name);
        T.SetRange(Kind, 1);
        if T.FindSet(ForUpdate) then
            repeat
                T.Validate(Code2, 'X');
            until T.Next() = 0;
    end;

    // T13: a global temporary Record of this codeunit, in one call or across two.
    procedure GlobalGroup0FindFirst()
    begin
        FillTemp(GT);
        GT.SetRange(Kind, 1);
        GT.FindFirst();
        GT.Validate(Name, 'X');
    end;

    procedure GlobalSetView()
    begin
        FillTemp(GT);
        GT.SetCurrentKey(Name);
        GT.SetRange(Kind, 1);
        GT.FindFirst();
    end;

    procedure GlobalValidate()
    begin
        GT.Validate(Name, 'X');
    end;

    // T14: a Validate of another field before the hand-on Validate.
    procedure PriorValidate()
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        T.SetRange(Kind, 1);
        T.FindFirst();
        T.Validate(Kind, 1);
        T.Validate(Name, 'X');
    end;

    // Rec.Proc(Rec) on a temporary record (Code4): no cell.
    procedure RecProcHandOn()
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        T.SetRange(Kind, 1);
        T.FindFirst();
        T.Validate(Code4, 'X');
    end;

    // T15: xRec of the temporary record handed on (Code3).
    procedure XrecHandOn()
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        T.SetRange(Kind, 1);
        T.FindFirst();
        T.Validate(Code3, 'X');
    end;

    // T16: the Validate in the table's OnInsert (Mode 1), OnModify (Mode 2), the OnValidate of another field (Mode 3) or a
    // table procedure (Mode 4), on the temporary record.
    procedure OwnRoutine(Mode: Integer)
    var
        T: Record "BVT Row" temporary;
    begin
        FillTemp(T);
        T.SetRange(Kind, 1);
        case Mode of
            1:
                begin
                    T.Init();
                    T.Id := 20;
                    T.Kind := 1;
                    T.Starter := 1;
                    T.Insert(true);
                end;
            2:
                begin
                    T.FindFirst();
                    T.Starter := 2;
                    T.Modify(true);
                end;
            3:
                begin
                    T.FindFirst();
                    T.Validate(Other, 'X');
                end;
            4:
                begin
                    T.FindFirst();
                    T.RunValidate();
                end;
        end;
    end;
}

// T17: a list page whose source table is temporary; OnOpenPage fills it and filters Kind; the action validates the page's
// Rec.
page 51703 "BVT Temp List"
{
    PageType = List;
    SourceTable = "BVT Row";
    SourceTableTemporary = true;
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
    var
        Helper: Codeunit "BVT Helper";
    begin
        Helper.FillTemp(Rec);
        Rec.SetRange(Kind, 1);
    end;
}

// A list page whose source table is temporary and that fills no rows of its own: the test opens it with a temporary record
// it passes (no cell).
page 51704 "BVT Passed List"
{
    PageType = List;
    SourceTable = "BVT Row";
    SourceTableTemporary = true;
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

    procedure ValidateRec()
    begin
        Rec.Validate(Name, 'P');
    end;
}
