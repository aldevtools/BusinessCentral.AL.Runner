// Review round 1 of al-runner PR 9775 (issue 8973): the shapes the reviewer named, each a test codeunit of its own.
// Flagged: the measured views and callers of by-value-hand-on-view. Every other test keeps main's answer.
table 50150 "HV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Integer) { }
        field(4; Mode; Integer)
        {
            trigger OnValidate()
            begin
                Helper();
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    procedure CallOwn()
    begin
        Check(Rec);
    end;

    local procedure Helper()
    begin
        Check(Rec);
    end;

    local procedure Check(R: Record "HV Row")
    var
        Log: Codeunit "HV Log";
    begin
        Log.Put(Describe(R));
    end;

    procedure Describe(R: Record "HV Row"): Text
    begin
        exit('f={' + R.GetFilters() + '} n=' + Format(R.Count()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()));
    end;

    // Group E from a table procedure: a local line in the view `Shape` names, handed to GetNext.
    procedure ApplyLocal(Shape: Integer): Text
    var
        L: Record "HV Line";
    begin
        case Shape of
            1:
                L.SetCurrentKey(Kind);
            2:
                L.Ascending(false);
            3:
                begin
                    L.SetCurrentKey(Kind);
                    L.Ascending(false);
                end;
        end;
        L.SetRange(Doc, 'D1');
        exit(GetNext(L));
    end;

    local procedure GetNext(L: Record "HV Line"): Text
    begin
        exit('f={' + L.GetFilters() + '} n=' + Format(L.Count()) + ' key=' + L.CurrentKey() + ' asc=' + Format(L.Ascending()));
    end;
}

table 50151 "HV Line"
{
    fields { field(1; Doc; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Kind; Code[10]) { } }
    keys
    {
        key(PK; Doc, "Line No.") { Clustered = true; }
        key(ByKind; Kind) { }
    }
}

tableextension 50152 "HV Row Ext" extends "HV Row"
{
    // Group E from a table extension procedure: a local line in the view `Shape` names, handed to ExtNext.
    procedure ExtApply(Shape: Integer): Text
    var
        L: Record "HV Line";
    begin
        case Shape of
            0:
                begin
                    L.SetRange(Doc, 'D1');
                    L.SetRange(Kind, 'K1');
                    L.Init();
                end;
            1:
                begin
                    L.FilterGroup(2);
                    L.SetRange(Doc, 'D1');
                    L.FilterGroup(0);
                end;
            2:
                begin
                    L.SetRange(Doc, 'D1');
                    L.FindFirst();
                end;
            3:
                begin
                    L.SetCurrentKey(Kind);
                    L.Ascending(false);
                    L.SetRange(Doc, 'D1');
                end;
        end;
        exit(ExtNext(L));
    end;

    local procedure ExtNext(L: Record "HV Line"): Text
    begin
        exit('f={' + L.GetFilters() + '} n=' + Format(L.Count()) + ' key=' + L.CurrentKey() + ' asc=' + Format(L.Ascending()));
    end;
}

codeunit 50153 "HV Log"
{
    SingleInstance = true;
    var
        Last: Text;

    procedure Put(Value: Text)
    begin
        Last := Value;
    end;

    procedure Take(): Text
    begin
        exit(Last);
    end;
}


codeunit 50160 "NB HV A_CallOwn_Group0_Flagg"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure A_CallOwn_Group0_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50161 "NB HV A_SecondaryKeyDescendi"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure A_SecondaryKeyDescending_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetCurrentKey(Name);
        R.Ascending(false);
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50162 "NB HV A_SecondaryKeyAscendin"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure A_SecondaryKeyAscending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetCurrentKey(Name);
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50163 "NB HV A_PrimaryKeyDescending"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure A_PrimaryKeyDescending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Ascending(false);
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50164 "NB HV A_LocalHelperFromTrigg"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure A_LocalHelperFromTrigger_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Mode, 2);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50165 "NB HV A_MarkedOnly_Refused"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure A_MarkedOnly_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(3);
        R.Mark(true);
        R.Get(1);
        R.Mark(true);
        R.MarkedOnly(true);
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50166 "NB HV E_Table_Group0_Flagged"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure E_Table_Group0_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ApplyLocal(0), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50167 "NB HV E_Table_SecondaryKeyDe"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure E_Table_SecondaryKeyDescending_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ApplyLocal(3), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50168 "NB HV E_Table_SecondaryKeyAs"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure E_Table_SecondaryKeyAscending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ApplyLocal(1), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50169 "NB HV E_Table_PrimaryKeyDesc"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure E_Table_PrimaryKeyDescending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ApplyLocal(2), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50170 "NB HV E_Ext_TwoGroup0Filters"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure E_Ext_TwoGroup0FiltersInit_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ExtApply(0), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50171 "NB HV E_Ext_Group2Filter_Ref"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure E_Ext_Group2Filter_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ExtApply(1), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50172 "NB HV E_Ext_FindFirst_Refuse"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure E_Ext_FindFirst_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ExtApply(2), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50173 "NB HV E_Ext_SecondaryKeyDesc"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    [Test]
    procedure E_Ext_SecondaryKeyDescending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ExtApply(3), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;
}
