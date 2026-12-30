// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-setcurrentkey-method
// Scope: in-scope
// Fixtures used: own tables 71603 and 71609, permission set 71603, codeunits 71605 and 71606
// local object: the keys and CalcFormula definitions are what the tests measure.
// A key with lookup FlowFields: how its places compose, what Find('=>') and its siblings compare, a filter moved between
// two reads, Delete in the trigger of a write, and SetTable onto a record that has such a key already (al-runner 10555).
// BC versions: measured on a local BC 28.5 only.
table 71603 "REC KLC Source"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Group Code"; Code[20]) { }
        field(3; "Second Code"; Code[20]) { }
        field(4; "Group Text"; Text[20]) { }
        field(5; "Group No."; Integer) { }
        field(6; "Group Time"; DateTime) { }
        field(7; "Group Flag"; Boolean) { }
        field(8; "Group Amount"; Decimal) { }
    }
    keys { key(PK; "Line No.") { } }
}

table 71609 "REC KLC Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Source Line No."; Integer) { }
        field(3; Stored; Integer)
        {
            trigger OnValidate()
            var
                Control: Codeunit "REC KLC Control";
            begin
                Control.InTrigger(Rec);
            end;
        }
        field(10; "Group Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC KLC Source"."Group Code" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(11; "Second Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC KLC Source"."Second Code" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(12; "Group Text"; Text[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC KLC Source"."Group Text" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(13; "Group No."; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC KLC Source"."Group No." where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(14; "Group Time"; DateTime)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC KLC Source"."Group Time" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(15; "Group Flag"; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC KLC Source"."Group Flag" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(16; "Group Amount"; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC KLC Source"."Group Amount" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
    }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Control: Codeunit "REC KLC Control";
    begin
        Control.InTrigger(Rec);
    end;

    trigger OnDelete()
    var
        Control: Codeunit "REC KLC Control";
    begin
        Control.Note('OnDelete', Rec);
    end;
}

permissionset 71603 "REC KLC None"
{
    Assignable = true;
    Permissions = tabledata "REC KLC Line" = R;
}

codeunit 71605 "REC KLC Control"
{
    SingleInstance = true;

    var
        Way: Integer;
        Log: Text;

    procedure Start(NewWay: Integer)
    begin
        Way := NewWay;
        Log := '';
    end;

    procedure Read(): Text
    begin
        exit(Log);
    end;

    procedure Note(What: Text; var L: Record "REC KLC Line")
    begin
        Log += What + ' ' + Format(L.Id) + ' ' + L.CurrentKey() + ';';
    end;

    // The write under test calls this from OnValidate or OnModify.
    procedure InTrigger(var L: Record "REC KLC Line")
    var
        Mode: Integer;
        Done: Boolean;
    begin
        Mode := Way;
        Way := 0;
        case Mode of
            0:
                exit;
            1:
                Done := L.Delete();
            2:
                Done := L.Delete(false);
            3:
                Done := L.Delete(true);
        end;
        Log += 'deleted ' + Format(Done, 0, 2) + ';';
    end;

    [EventSubscriber(ObjectType::Table, Database::"REC KLC Line", OnAfterDeleteEvent, '', false, false)]
    local procedure AfterDelete(var Rec: Record "REC KLC Line"; RunTrigger: Boolean)
    begin
        Note('event ' + Format(RunTrigger, 0, 2), Rec);
    end;
}

codeunit 71606 "REC KLC Data"
{
    procedure Initialize()
    var
        S: Record "REC KLC Source";
        L: Record "REC KLC Line";
    begin
        S.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'AB', 'A-1', 2, 2);
        AddRow(2, 'A_1', 'AB', 2, 1);
        AddRow(3, 'A-1', 'A1', 2, 3);
        AddRow(4, 'A1', 'A_1', 5, 1);
        AddRow(5, 'G2', 'G2', 5, 2);
        AddRow(6, 'G2', 'G2', 5, 1);
        AddRow(7, '', '', 0, 3);
        AddRow(9, 'G2', 'A-1', 5, 2);
        AddRow(10, '10', '2', 30, 1);
        L.Id := 8;
        L."Source Line No." := 999;
        L.Stored := 2;
        L.Insert();
    end;

    local procedure AddRow(Id: Integer; First: Code[20]; Second: Code[20]; No: Integer; Stored: Integer)
    var
        S: Record "REC KLC Source";
        L: Record "REC KLC Line";
    begin
        S."Line No." := Id * 10;
        S."Group Code" := First;
        S."Second Code" := Second;
        S."Group Text" := First;
        S."Group No." := No;
        S."Group Time" := CreateDateTime(DMY2Date(1, 1, 2026) + No, 120000T);
        S."Group Flag" := No > 4;
        S."Group Amount" := No + 0.5;
        S.Insert();
        L.Id := Id;
        L."Source Line No." := Id * 10;
        L.Stored := Stored;
        L.Insert();
    end;

    local procedure ChangeSource(Id: Integer; First: Code[20])
    var
        S: Record "REC KLC Source";
    begin
        S.Get(Id * 10);
        S."Group Code" := First;
        S.Modify();
    end;

    local procedure SetKey(var L: Record "REC KLC Line"; KeyName: Text)
    begin
        case KeyName of
            'Code':
                L.SetCurrentKey("Group Code");
            'Text':
                L.SetCurrentKey("Group Text");
            'No':
                L.SetCurrentKey("Group No.");
            'Time':
                L.SetCurrentKey("Group Time");
            'No,Code':
                L.SetCurrentKey("Group No.", "Group Code");
            'Code,Stored':
                L.SetCurrentKey("Group Code", Stored);
            'Code,Second':
                L.SetCurrentKey("Group Code", "Second Code");
            'Second,Code':
                L.SetCurrentKey("Second Code", "Group Code");
            'No,Code,Time':
                L.SetCurrentKey("Group No.", "Group Code", "Group Time");
            'No,Stored,Code':
                L.SetCurrentKey("Group No.", Stored, "Group Code");
            'No,Second,Stored,Code':
                L.SetCurrentKey("Group No.", "Second Code", Stored, "Group Code");
            'Text,Second':
                L.SetCurrentKey("Group Text", "Second Code");
            'Flag,Amount,Text':
                L.SetCurrentKey("Group Flag", "Group Amount", "Group Text");
            'Stored,Time':
                L.SetCurrentKey(Stored, "Group Time");
        end;
    end;

    // Every row forward and backward, then GetBySystemId of row 9 on a fresh variable and the walk from there.
    procedure Walk(Carrier: Integer; KeyName: Text; Descending: Integer) Result: Text
    var
        L: Record "REC KLC Line";
        Fresh: Record "REC KLC Line";
        Ref: RecordRef;
        FreshRef: RecordRef;
        Id: Guid;
    begin
        L.Get(9);
        Id := L.SystemId;
        Clear(L);
        SetKey(L, KeyName);
        SetKey(Fresh, KeyName);
        if Descending = 13 then
            L.SetAscending("Group No.", false);
        if Descending = 10 then
            L.SetAscending("Group Code", false);
        if Descending = -1 then
            L.Ascending(false);
        if Carrier = 1 then begin
            L.FindFirst();
            Result := Format(L.Id) + Steps(L, 1);
            L.FindLast();
            Result += ' / ' + Format(L.Id) + Steps(L, -1);
            Fresh.GetBySystemId(Id);
            Result += ' / [' + Values(Fresh) + ']' + Steps(Fresh, 1);
            Fresh.GetBySystemId(Id);
            exit(Result + ' /' + Steps(Fresh, -1));
        end;
        Ref.GetTable(L);
        FreshRef.GetTable(Fresh);
        Ref.FindFirst();
        Result := Format(Ref.Field(1).Value()) + RefSteps(Ref, 1);
        Ref.FindLast();
        Result += ' / ' + Format(Ref.Field(1).Value()) + RefSteps(Ref, -1);
        FreshRef.GetBySystemId(Id);
        FreshRef.SetTable(L);
        Result += ' / [' + Values(L) + ']' + RefSteps(FreshRef, 1);
        FreshRef.GetBySystemId(Id);
        Result += ' /' + RefSteps(FreshRef, -1);
    end;

    local procedure Steps(var L: Record "REC KLC Line"; Way: Integer) Result: Text
    var
        N: Integer;
    begin
        while (N < 12) and (L.Next(Way) <> 0) do begin
            Result += ' ' + Format(L.Id);
            N += 1;
        end;
    end;

    local procedure RefSteps(var Ref: RecordRef; Way: Integer) Result: Text
    var
        N: Integer;
    begin
        while (N < 12) and (Ref.Next(Way) <> 0) do begin
            Result += ' ' + Format(Ref.Field(1).Value());
            N += 1;
        end;
    end;

    local procedure Values(var L: Record "REC KLC Line"): Text
    begin
        exit(StrSubstNo('%1 %2,%3,%4,%5,%6,%7,%8', L.Id, L."Group Code", L."Second Code", L."Group Text", L."Group No.",
            Format(DT2Date(L."Group Time"), 0, 9), Format(L."Group Flag", 0, 2), Format(L."Group Amount", 0, 9)));
    end;

    // Get(Row) under the key, then Find(Which) and the walk from the row it reads. Carrier 1: Record; 2: RecordRef with the
    // key of its view; 3: RecordRef by GetTable. Filtered: '-' none, else the value of the first Code lookup. A new value of
    // the source, when given, is written between the two reads.
    procedure FindFrom(Carrier: Integer; KeyName: Text; Which: Text; Row: Integer; Filtered: Text; NewValue: Text) Result: Text
    var
        L: Record "REC KLC Line";
        Ref: RecordRef;
        Found: Boolean;
    begin
        Initialize();
        if Carrier = 2 then begin
            Ref.Open(Database::"REC KLC Line");
            if KeyName = 'Code' then
                Ref.SetView('SORTING("Group Code")')
            else
                Ref.SetView('SORTING("Group No.")');
            if Filtered <> '-' then
                Ref.Field(10).SetRange(Filtered);
        end else begin
            SetKey(L, KeyName);
            if Filtered <> '-' then
                L.SetRange("Group Code", Filtered);
        end;
        if Carrier = 1 then begin
            L.Get(Row);
            if NewValue <> '' then
                ChangeSource(Row, CopyStr(NewValue, 1, 20));
            Found := L.Find(Which);
            Result := Format(Found, 0, 2) + ' ' + Format(L.Id) + ' ' + L."Group Code" + ' ' + Format(L."Group No.") + ':';
            exit(Result + Steps(L, 1));
        end;
        if Carrier = 3 then
            Ref.GetTable(L);
        Ref.Field(1).SetRange(Row);
        if Filtered = 'G2' then
            if Row = 1 then
                Ref.Field(10).SetRange();
        Ref.FindFirst();
        Ref.Field(1).SetRange();
        if Filtered <> '-' then
            Ref.Field(10).SetRange(Filtered);
        if NewValue <> '' then
            ChangeSource(Row, CopyStr(NewValue, 1, 20));
        Found := Ref.Find(Which);
        Result := Format(Found, 0, 2) + ' ' + Format(Ref.Field(1).Value()) + ' ' + Format(Ref.Field(10).Value()) + ' ' +
            Format(Ref.Field(13).Value()) + ':';
        Result += RefSteps(Ref, 1);
    end;

    // Reads the row From, then moves the filter on the stored Id to Target and calls Next in both directions.
    procedure Moved(KeyName: Text; From: Integer; Target: Text) Result: Text
    var
        L: Record "REC KLC Line";
        Way: Integer;
    begin
        for Way := 0 to 1 do begin
            Clear(L);
            SetKey(L, KeyName);
            L.SetRange(Id, From);
            L.FindFirst();
            L.SetFilter(Id, Target);
            Result += Format(L.Next(1 - 2 * Way)) + ':' + Format(L.Id) + ' ';
        end;
    end;

    // A write on a record with the key whose trigger deletes the row: Way 1 Delete(), 2 Delete(false), 3 Delete(true).
    procedure Write(KeyName: Text; Method: Text; Way: Integer): Text
    begin
        Initialize();
        asserterror WriteAndRaise(KeyName, Method, Way);
        exit(GetLastErrorText());
    end;

    local procedure WriteAndRaise(KeyName: Text; Method: Text; Way: Integer)
    var
        L: Record "REC KLC Line";
        Check: Record "REC KLC Line";
        Control: Codeunit "REC KLC Control";
        Result: Text;
    begin
        SetKey(L, KeyName);
        L.FindFirst();
        L.Next(4);
        Result := Format(L.Id);
        Control.Start(Way);
        if Method = 'Validate' then
            L.Validate(Stored, 9)
        else begin
            L.Stored := 9;
            L.Modify(true);
        end;
        Check.SetRange(Id, L.Id);
        Result += ' ' + Format(L.Id) + ' stored=' + Format(L.Stored) + ' rows=' + Format(Check.Count()) + ' ' + Control.Read();
        Result += ' next' + Steps(L, 1);
        Error(Result);
    end;

    // Dst has the key Time: Marked 1 by SetCurrentKey, 2 by a first GetTable and SetTable, 0 a fresh record. A second ref
    // then replaces it. Source: 'PK', 'View' (SORTING of the lookup) or 'GetTable' (a record keyed by Code).
    procedure Replace(Marked: Integer; Source: Text; Action: Text): Text
    begin
        Initialize();
        asserterror ReplaceAndRaise(Marked, Source, Action);
        exit(GetLastErrorText());
    end;

    local procedure ReplaceAndRaise(Marked: Integer; Source: Text; Action: Text)
    var
        First: Record "REC KLC Line";
        Dst: Record "REC KLC Line";
        Check: Record "REC KLC Line";
        Control: Codeunit "REC KLC Control";
        FirstRef: RecordRef;
        Ref: RecordRef;
        Result: Text;
    begin
        Control.Start(0);
        SetKey(First, 'Time');
        if Marked = 1 then
            SetKey(Dst, 'Time');
        if Marked = 2 then begin
            First.FindFirst();
            FirstRef.GetTable(First);
            FirstRef.SetTable(Dst);
        end;
        if Source = 'GetTable' then begin
            Clear(First);
            SetKey(First, 'Code');
            Ref.GetTable(First);
        end else
            Ref.Open(Database::"REC KLC Line");
        if Source = 'View' then
            Ref.SetView('SORTING("Group Code")');
        Ref.FindFirst();
        Ref.Next(3);
        Ref.SetTable(Dst);
        Result := Dst.CurrentKey() + ' ' + Format(Dst.Id) + ' ' + Dst."Group Code" + ' ';
        case Action of
            'Delete':
                Result += Format(Dst.Delete(true), 0, 2) + ' ' + Control.Read();
            'Modify':
                begin
                    Dst.Stored := 7;
                    Result += Format(Dst.Modify(true), 0, 2);
                end;
            'Insert':
                begin
                    Dst.Id := 50;
                    Result += Format(Dst.Insert(true), 0, 2);
                end;
            'Validate':
                Dst.Validate(Stored, 7);
        end;
        Result += ' rows=' + Format(Check.Count()) + ' next' + Steps(Dst, 1);
        Error(Result);
    end;

    // Reads under a lookup key while the lookup source may not be read. Filter: '-' none, 'Code' on the lookup of the key,
    // 'No' on a lookup that is not in the key. FromRow 1 is outside the filter, 5 inside it.
    procedure Denied(Which: Text; FilterOn: Text; FromRow: Integer) Result: Text
    var
        L: Record "REC KLC Line";
        Mock: Codeunit "Permissions Mock";
        Found: Text;
    begin
        Initialize();
        SetKey(L, 'Code');
        L.Get(FromRow);
        if FilterOn = 'Code' then
            L.SetRange("Group Code", 'G2');
        if FilterOn = 'No' then
            L.SetRange("Group No.", 5);
        Mock.Start();
        Mock.Set('REC KLC None');
        ClearLastError();
        if TryRead(L, Which, Found) then
            Result := Found
        else
            Result := 'ERR ' + GetLastErrorCode();
        Result += ' ' + Format(L.Id) + ' ' + L."Group Code" + ' ' + Format(L."Group No.");
        Mock.ClearAssignments();
        Mock.Stop();
    end;

    [TryFunction]
    local procedure TryRead(var L: Record "REC KLC Line"; Which: Text; var Found: Text)
    begin
        case Which of
            'Count':
                Found := Format(L.Count());
            'IsEmpty':
                Found := Format(L.IsEmpty(), 0, 2);
            'FindSet':
                Found := Format(L.FindSet(), 0, 2);
            'FindLast':
                Found := Format(L.FindLast(), 0, 2);
            'Next':
                Found := Format(L.Next());
            else
                Found := Format(L.Find(Which), 0, 2);
        end;
    end;
}
