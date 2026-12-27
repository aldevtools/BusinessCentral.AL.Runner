// Cells of review round 6 of runner PR 12109: one cell per rule of the round 7 head and one per gate that keeps a
// shape on main. Every test ends in Error with what the lookup answered, so main and head compare by message.
table 50100 "LT R6 Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Link No."; Integer) { }
        field(3; Note; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 50101 "LT R6 Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Doc; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Cust; Integer) { }
        field(4; Kind; Code[10]) { }
        field(5; Note; Integer) { }
    }

    keys
    {
        key(PK; Doc, "Line No.") { Clustered = true; }
        key(ByCust; Cust) { }
        key(ByNote; Note) { }
    }
}

codeunit 50100 "LT R6 Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurrentSortKey: Text;

    // The key the part of "LT R8 Ro H" sorts by when it opens.
    procedure SetSortKey(NewSortKey: Text)
    begin
        CurrentSortKey := NewSortKey;
    end;

    procedure SortKey(): Text
    begin
        exit(CurrentSortKey);
    end;

    procedure Add(Line: Text)
    begin
        if Lines <> '' then
            Lines += ' ';
        Lines += Line;
    end;

    procedure Take(): Text
    var
        Taken: Text;
    begin
        Taken := Lines;
        Lines := '';
        exit(Taken);
    end;
}

codeunit 50101 "LT R6 Data"
{
    // Rows rows under the first linked value, or with Old >= 0 that many there and Rows under the second.
    procedure Fill(Rows: Integer; Old: Integer)
    var
        Head: Record "LT R6 Head";
        Line: Record "LT R6 Line";
        First: Integer;
        i: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        for i := 1 to 2 do begin
            Head.Init();
            Head."Entry No." := i;
            Head."Link No." := i;
            Head.Insert();
        end;
        if Old < 0 then
            First := Rows
        else
            First := Old;
        for i := 1 to First do
            AddLine(1, 'S1', i);
        if Old < 0 then begin
            AddLine(2, 'S1', 51);
            AddLine(2, 'S1', 52);
        end else
            for i := 1 to Rows do
                AddLine(2, 'S1', 50 + i);
        AddLine(2, 'S9', 100);
        AddLine(0, 'S0', 101);
    end;

    local procedure AddLine(Cust: Integer; DocNo: Code[20]; LineNo: Integer)
    var
        Line: Record "LT R6 Line";
    begin
        Line.Init();
        Line.Doc := DocNo;
        Line."Line No." := LineNo;
        Line.Cust := Cust;
        Line.Kind := 'S';
        Line.Insert();
    end;
}
