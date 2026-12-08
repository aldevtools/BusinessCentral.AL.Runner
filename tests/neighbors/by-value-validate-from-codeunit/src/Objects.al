// Name's OnValidate hands Rec by value to a procedure of its own table, which logs the copy's view.
table 50860 "BVC Row"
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
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    local procedure Check(Row: Record "BVC Row")
    var
        Log: Codeunit "BVC Log";
    begin
        Log.Put(StrSubstNo('f={%1} n=%2 key=%3 asc=%4 grp=%5', Row.GetFilters(), Row.Count(), Row.CurrentKey(),
            Row.Ascending(), Row.FilterGroup()));
    end;
}

table 50861 "BVC Src"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50862 "BVC Srcs"
{
    PageType = List;
    SourceTable = "BVC Src";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } }
}

codeunit 50863 "BVC Log"
{
    SingleInstance = true;

    var
        Last: Text;
        Mode: Integer;

    procedure Put(Value: Text)
    begin
        Last := Value;
    end;

    procedure Take() Result: Text
    begin
        Result := Last;
        Last := '';
    end;

    procedure SetMode(NewMode: Integer)
    begin
        Mode := NewMode;
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;
}

codeunit 50864 "BVC Helper"
{
    procedure Create(N: Text[50])
    var
        R: Record "BVC Row";
    begin
        R.SetRange(Name, N);
        R.SetRange(Kind, 1);
        if R.FindFirst() then
            exit;
        R.Init();
        R.Id := 100;
        R.Validate(Name, N);
    end;

    procedure Via(N: Text[50])
    begin
        Create(N);
    end;

    procedure CreateInGroup2(N: Text[50])
    var
        R: Record "BVC Row";
    begin
        R.FilterGroup(2);
        R.SetRange(Kind, 1);
        R.FilterGroup(0);
        R.Init();
        R.Validate(Name, N);
    end;
}

codeunit 50865 "BVC Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"BVC Src", OnAfterInsertEvent, '', false, false)]
    local procedure OnAfterInsertSrc(var Rec: Record "BVC Src"; RunTrigger: Boolean)
    var
        Helper: Codeunit "BVC Helper";
        Log: Codeunit "BVC Log";
    begin
        if Log.GetMode() = 1 then
            Helper.Create('New');
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVC Src", OnAfterModifyEvent, '', false, false)]
    local procedure OnAfterModifySrc(var Rec: Record "BVC Src"; var xRec: Record "BVC Src"; RunTrigger: Boolean)
    var
        Helper: Codeunit "BVC Helper";
        Log: Codeunit "BVC Log";
    begin
        if Log.GetMode() = 2 then
            Helper.Create('New');
    end;
}
