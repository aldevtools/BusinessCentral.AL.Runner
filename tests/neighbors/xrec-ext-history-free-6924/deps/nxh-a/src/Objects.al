// Objects of XApp A of the neighbor app of runner issue 6924 (xRec in a table extension's insert and delete triggers, where the
// buffer got its values and which frames hold the statement are no facts).
table 52300 "XA NXH Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        // The write of a whole record in a field's OnValidate, as Base Application's Sales Line does.
        field(2; Kind; Code[20])
        {
            trigger OnValidate()
            var
                TmpN: Record "XA NXH Line";
            begin
                TmpN := Rec;
                TmpN.Extra := 'EXTRA';
                Rec := TmpN;
            end;
        }
        field(3; Description; Text[50]) { }
        field(4; Extra; Text[30]) { }
        // A same-table field trigger that inserts a row of the table (the Insert(true) runs in this trigger's frame).
        field(5; Nest; Code[10])
        {
            trigger OnValidate()
            var
                Hook: Codeunit "XA NXH Hook";
            begin
                Hook.InsertLine(500);
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 52301 "XA NXH Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Description; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

// A table whose triggers insert and modify rows of "XA NXH Other": the frames of Waldo's second shape.
table 52302 "XA NXH Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Code[20])
        {
            trigger OnValidate()
            var
                Hook: Codeunit "XA NXH Hook";
            begin
                case Kind of
                    'OV':
                        Hook.InsertOtherDirect(100);
                    'OVC':
                        Hook.InsertOther(110);
                    'OVL':
                        Hook.InsertLine(120);
                end;
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Hook: Codeunit "XA NXH Hook";
    begin
        case Kind of
            'HI':
                Hook.InsertOtherDirect(200);
            'HIL':
                Hook.InsertLine(210);
            'HIM':
                Hook.ModifyOther(220);
        end;
    end;

    trigger OnModify()
    var
        Hook: Codeunit "XA NXH Hook";
    begin
        if Kind = 'HM' then
            Hook.InsertOtherDirect(300);
    end;
}

codeunit 52303 "XA NXH Hook"
{
    procedure InsertOtherDirect(No: Integer)
    var
        O: Record "XA NXH Other";
    begin
        O.Init();
        O."Entry No." := No;
        O.Description := 'O' + Format(No);
        O.Insert(true);
    end;

    procedure InsertOther(No: Integer)
    begin
        InsertOtherDirect(No);
    end;

    procedure InsertLine(No: Integer)
    var
        L: Record "XA NXH Line";
    begin
        L.Init();
        L."Entry No." := No;
        L.Description := 'L' + Format(No);
        L.Insert(true);
    end;

    procedure ModifyOther(No: Integer)
    var
        O: Record "XA NXH Other";
    begin
        O.Init();
        O."Entry No." := No;
        O.Description := 'M' + Format(No);
        O.Insert(false);
        O.Description := 'M2';
        O.Modify(true);
    end;
}

codeunit 52304 "XA NXH Log"
{
    SingleInstance = true;

    var
        Tags: List of [Text];
        Recs: List of [Text];
        XRecs: List of [Text];
        ByValues: List of [Text];

    procedure Add(Tag: Text; R: Text; X: Text; V: Text)
    begin
        Tags.Add(Tag);
        Recs.Add(R);
        XRecs.Add(X);
        ByValues.Add(V);
    end;

    procedure Reset()
    begin
        Clear(Tags);
        Clear(Recs);
        Clear(XRecs);
        Clear(ByValues);
    end;

    procedure Count(): Integer
    begin
        exit(Tags.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Tags.Get(Index) + ' r=' + Recs.Get(Index) + ' x=' + XRecs.Get(Index) + ' v=' + ByValues.Get(Index));
    end;

    // Every trigger that ran saw xRec equal to Rec at the call, inline and by value (the measured cells: corpus PR 1949,
    // PR 1910). `Rec` is the record at the call: tests insert and delete rows whose fields the triggers do not change.
    procedure AssertSame(Expected: Integer)
    var
        i: Integer;
    begin
        if Tags.Count() <> Expected then
            Error('expected %1 trigger runs, got %2', Expected, Tags.Count());
        for i := 1 to Tags.Count() do
            if (Recs.Get(i) <> XRecs.Get(i)) or (Recs.Get(i) <> ByValues.Get(i)) then
                Error('trigger %1: %2', i, Line(i));
    end;
}

codeunit 52305 "XA NXH Events"
{
    [IntegrationEvent(false, false)]
    procedure OnRaised()
    begin
    end;

    procedure Raise()
    begin
        OnRaised();
    end;
}

codeunit 52306 "XA NXH Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"XA NXH Events", 'OnRaised', '', false, false)]
    local procedure InsertOnRaised()
    var
        Hook: Codeunit "XA NXH Hook";
    begin
        Hook.InsertOtherDirect(400);
    end;
}

codeunit 52307 "XA NXH Lib"
{
    // The shape of Library - Sales's CreateSalesLine: one record variable handed by var, Init, a Validate that writes a whole
    // record (the field's OnValidate), then Insert(true). Called twice on one variable.
    procedure CreateLine(var L: Record "XA NXH Line"; No: Integer; Description: Text)
    begin
        L.Init();
        L."Entry No." := No;
        L.Validate(Kind, 'W');
        L.Description := CopyStr(Description, 1, MaxStrLen(L.Description));
        L.Insert(true);
    end;

    procedure WriteBack(var L: Record "XA NXH Line"; Source: Record "XA NXH Line")
    begin
        L := Source;
    end;
}
