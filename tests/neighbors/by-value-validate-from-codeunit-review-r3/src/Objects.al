// Review round 3 of PR 10505: the routes of a page and the reads of a record that the cells of corpus PR 2060 at 101426e01
// (record/filters/ByValueHandOnTableProcedure.al, open, `A_Validate_TabPage_*` :426-903 and `A_Validate_TabRead_*` :923-1697) measure for
// the Validate statement, here with the field's OnValidate handing Rec on to a procedure of its own table. The copy is logged:
// temporary or not, its filters, filter group, Count, key, order and the Id it holds. Rows 1 (C-NAME, Open), 2 (B-NAME,
// Posted), 3 (A-NAME, Open), 4 (D-NAME, Posted); a temporary record holds rows 11 to 15.
table 51740 "BR3 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("BR3 Line".Amt where(RowId = field(Id)));
        }
        field(5; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    local procedure Check(Row: Record "BR3 Row")
    var
        Log: Codeunit "BR3 Log";
    begin
        Log.Put(StrSubstNo('temp=%1 f={%2} grp=%3 n=%4 key=%5 asc=%6 id=%7', Row.IsTemporary(), Row.GetFilters(),
            Row.FilterGroup(), Row.Count(), Row.CurrentKey(), Row.Ascending(), Row.Id));
    end;
}

table 51741 "BR3 Line"
{
    fields
    {
        field(1; RowId; Integer) { }
        field(2; LineNo; Integer) { }
        field(3; Amt; Decimal) { }
    }
    keys
    {
        key(PK; RowId, LineNo) { Clustered = true; }
    }
}

codeunit 51742 "BR3 Log"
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

    procedure Seed()
    var
        R: Record "BR3 Row";
        L: Record "BR3 Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C-NAME', 0);
        AddRow(2, 'B-NAME', 1);
        AddRow(3, 'A-NAME', 0);
        AddRow(4, 'D-NAME', 1);
        AddLine(1, 1, 5);
        AddLine(3, 1, 3);
        AddLine(11, 1, 11);
        Last := '';
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Option)
    var
        R: Record "BR3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewRow: Integer; NewLine: Integer; NewAmt: Decimal)
    var
        L: Record "BR3 Line";
    begin
        L.RowId := NewRow;
        L.LineNo := NewLine;
        L.Amt := NewAmt;
        L.Insert();
    end;

    // The copy the procedure of the table got: no filter in any group, the primary key ascending, the whole table.
    procedure Check(ExpectedId: Integer)
    var
        Got: Text;
    begin
        Got := Take();
        if Got <> StrSubstNo('temp=No f={} grp=0 n=4 key=Id asc=Yes id=%1', ExpectedId) then
            Error('got %1', Got);
    end;
}

// Reads a row of BR3 Row in the way Shape says, on a record variable of the procedure (Stored) or on a temporary one filled with
// the rows 11 to 15 (Temp), then validates Code. Group0Filter: SetRange(Status, Open) before the read. Shapes the cells measure:
// 1 FindLast, 2 Find('+'), 3 Find('>') from Id 2 (12), 4 Find('<') from Id 2 (12), 5 Find('-'), 6 FindFirst then Next, 7 FindLast
// then Next (finds nothing), 8 Get(2) (12), SetRecFilter, FindFirst (not checked), 9 Get(2) (12), SetRecFilter without a read,
// 10 FindFirst then CalcFields(Total), 11 FindLast then CalcFields(Total). Shapes no cell measures: 21 Find('=') from Id 1 (11),
// 22 Find('>=') from Id 2 (12), 23 FindFirst then GetBySystemId of its own SystemId, 24 FindFirst then Next(2), 25 FindFirst then
// Rename to a new key, 26 TransferFields from another record.
codeunit 51743 "BR3 Reads"
{
    procedure Stored(Shape: Integer; Group0Filter: Boolean)
    var
        R: Record "BR3 Row";
    begin
        ReadShape(R, Shape, Group0Filter, 0);
        R.Validate(Code, 'X');
    end;

    procedure Temp(Shape: Integer; Group0Filter: Boolean)
    var
        R: Record "BR3 Row" temporary;
    begin
        AddRow(R, 11, 'C-TEMP', 0);
        AddRow(R, 12, 'B-TEMP', 1);
        AddRow(R, 13, 'A-TEMP', 0);
        AddRow(R, 14, 'D-TEMP', 1);
        AddRow(R, 15, 'E-TEMP', 1);
        ReadShape(R, Shape, Group0Filter, 10);
        R.Validate(Code, 'X');
    end;

    local procedure AddRow(var R: Record "BR3 Row" temporary; Id: Integer; Name: Text[20]; Status: Option)
    begin
        R.Init();
        R.Id := Id;
        R.Name := Name;
        R.Status := Status;
        R.Insert();
    end;

    local procedure ReadShape(var R: Record "BR3 Row"; Shape: Integer; Group0Filter: Boolean; Base: Integer)
    var
        Other: Record "BR3 Row";
    begin
        if Group0Filter then
            R.SetRange(Status, R.Status::Open);
        case Shape of
            1:
                R.FindLast();
            2:
                R.Find('+');
            3:
                begin
                    R.Id := Base + 2;
                    R.Find('>');
                end;
            4:
                begin
                    R.Id := Base + 2;
                    R.Find('<');
                end;
            5:
                R.Find('-');
            6:
                begin
                    R.FindFirst();
                    R.Next();
                end;
            7:
                begin
                    R.FindLast();
                    if R.Next() <> 0 then
                        exit;
                end;
            8:
                begin
                    R.Get(Base + 2);
                    R.SetRecFilter();
                    if R.FindFirst() then;
                end;
            9:
                begin
                    R.Get(Base + 2);
                    R.SetRecFilter();
                end;
            10:
                begin
                    R.FindFirst();
                    R.CalcFields(Total);
                end;
            11:
                begin
                    R.FindLast();
                    R.CalcFields(Total);
                end;
            21:
                begin
                    R.Id := Base + 1;
                    R.Find('=');
                end;
            22:
                begin
                    R.Id := Base + 2;
                    R.Find('>=');
                end;
            23:
                begin
                    R.FindFirst();
                    R.GetBySystemId(R.SystemId);
                end;
            24:
                begin
                    R.FindFirst();
                    R.Next(2);
                end;
            25:
                begin
                    R.FindFirst();
                    R.Rename(R.Id + 100);
                end;
            26:
                begin
                    Other.Id := 4;
                    Other.Name := 'OTHER';
                    R.TransferFields(Other);
                end;
        end;
    end;
}

page 51744 "BR3 Card View"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "BR3 Row";
    SourceTableView = sorting(Name) where(Status = const(Open));

    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }

    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Rec.Code, 'X');
                end;
            }
        }
    }
}

page 51745 "BR3 Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "BR3 Row";

    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }

    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Rec.Code, 'X');
                end;
            }
        }
    }
}

page 51746 "BR3 List View"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "BR3 Row";
    SourceTableView = sorting(Name) where(Status = const(Open));

    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }

    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Rec.Code, 'X');
                end;
            }
        }
    }
}

page 51747 "BR3 List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "BR3 Row";

    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }

    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Rec.Code, 'X');
                end;
            }
        }
    }
}
