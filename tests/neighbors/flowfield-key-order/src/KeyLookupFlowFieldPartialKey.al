// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-setcurrentkey-method
// Scope: in-scope
// Fixtures used: own tables 71458 to 71460, permission set 71458, codeunit 71461
// local object: the primary keys of two and three fields and the CalcFormula definitions are what the tests measure.
// A key with a lookup FlowField on a table whose primary key has two or three fields, while a filter leaves one value of
// some or of all of these fields, as document lines filtered by document number (al-runner 10555).
// BC versions: measured on a local BC 28.5 only.
table 71458 "REC KPK Source"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(10; "Lookup Text"; Text[20]) { }
        field(11; "Lookup Code"; Code[20]) { }
        field(12; "Lookup Integer"; Integer) { }
        field(13; "Lookup Date"; Date) { }
        field(14; "Lookup DateTime"; DateTime) { }
        field(15; "Lookup Decimal"; Decimal) { }
        field(16; "Lookup Boolean"; Boolean) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 71459 "REC KPK Two Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Document No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Source Code"; Code[10]) { }
        field(4; "Unique No."; Integer) { }
        field(5; Stored; Integer) { }
        field(10; "Lookup Text"; Text[20]) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Text" where("Code" = field("Source Code"))); }
        field(11; "Lookup Code"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Code" where("Code" = field("Source Code"))); }
        field(12; "Lookup Integer"; Integer) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Integer" where("Code" = field("Source Code"))); }
        field(13; "Lookup Date"; Date) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Date" where("Code" = field("Source Code"))); }
        field(14; "Lookup DateTime"; DateTime) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup DateTime" where("Code" = field("Source Code"))); }
        field(15; "Lookup Decimal"; Decimal) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Decimal" where("Code" = field("Source Code"))); }
        field(16; "Lookup Boolean"; Boolean) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Boolean" where("Code" = field("Source Code"))); }
    }
    keys
    {
        key(PK; "Document No.", "Line No.") { Clustered = true; }
        key(OneNumber; "Unique No.") { Unique = true; }
    }
}

table 71460 "REC KPK Three Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Document No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Source Code"; Code[10]) { }
        field(4; "Unique No."; Integer) { }
        field(5; Stored; Integer) { }
        field(6; Kind; Integer) { }
        field(10; "Lookup Text"; Text[20]) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Text" where("Code" = field("Source Code"))); }
        field(11; "Lookup Code"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Code" where("Code" = field("Source Code"))); }
        field(12; "Lookup Integer"; Integer) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Integer" where("Code" = field("Source Code"))); }
        field(13; "Lookup Date"; Date) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Date" where("Code" = field("Source Code"))); }
        field(14; "Lookup DateTime"; DateTime) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup DateTime" where("Code" = field("Source Code"))); }
        field(15; "Lookup Decimal"; Decimal) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Decimal" where("Code" = field("Source Code"))); }
        field(16; "Lookup Boolean"; Boolean) { FieldClass = FlowField; CalcFormula = lookup("REC KPK Source"."Lookup Boolean" where("Code" = field("Source Code"))); }
    }
    keys { key(PK; Kind, "Document No.", "Line No.") { Clustered = true; } }
}

permissionset 71458 "REC KPK None"
{
    Assignable = true;
    Permissions = tabledata "REC KPK Two Line" = R;
}

codeunit 71461 "REC KPK Data"
{
    var
        Two: Record "REC KPK Two Line";
        Three: Record "REC KPK Three Line";
        Ref: RecordRef;
        OnRef: Boolean;
        Fields: Integer;
        Number: Integer;

    // Document A has six lines (two share the source LOW, one has no source row), B three, and C, M and N one each: a
    // looked up value above the blank default, no source row, and one below it.
    procedure Initialize()
    var
        Source: Record "REC KPK Source";
    begin
        Two.Reset();
        Two.DeleteAll();
        Three.Reset();
        Three.DeleteAll();
        Source.DeleteAll();
        Number := 0;
        AddSource('LOW', 'B', 'A1', -5, 20200101D, -2.5, false);
        AddSource('ZERO', '', '', 0, 0D, 0, false);
        AddSource('MID', 'M', 'M1', 3, 20240101D, 1.5, true);
        AddSource('HIGH', 'Y', 'Z9', 7, 20300101D, 4.5, true);
        AddLine('A', 10, 'HIGH');
        AddLine('A', 20, 'NONE');
        AddLine('A', 30, 'LOW');
        AddLine('A', 40, 'MID');
        AddLine('A', 50, 'LOW');
        AddLine('A', 60, 'ZERO');
        AddLine('B', 10, 'LOW');
        AddLine('B', 20, 'HIGH');
        AddLine('B', 30, 'MID');
        AddLine('C', 10, 'HIGH');
        AddLine('M', 10, 'NONE');
        AddLine('N', 10, 'LOW');
        AddThree(2, 'A', 10, 'LOW');
        AddThree(2, 'A', 30, 'MID');
    end;

    local procedure AddSource(SourceCode: Code[10]; T: Text[20]; C: Code[20]; I: Integer; D: Date; Amount: Decimal; Flag: Boolean)
    var
        Source: Record "REC KPK Source";
    begin
        Source."Code" := SourceCode;
        Source."Lookup Text" := T;
        Source."Lookup Code" := C;
        Source."Lookup Integer" := I;
        Source."Lookup Date" := D;
        if D <> 0D then
            Source."Lookup DateTime" := CreateDateTime(D, 120000T);
        Source."Lookup Decimal" := Amount;
        Source."Lookup Boolean" := Flag;
        Source.Insert();
    end;

    local procedure AddLine(DocumentNo: Code[20]; LineNo: Integer; SourceCode: Code[10])
    var
        L: Record "REC KPK Two Line";
    begin
        Number += 1;
        L."Document No." := DocumentNo;
        L."Line No." := LineNo;
        L."Source Code" := SourceCode;
        L."Unique No." := Number;
        L.Insert();
        AddThree(1, DocumentNo, LineNo, SourceCode);
    end;

    local procedure AddThree(KindNo: Integer; DocumentNo: Code[20]; LineNo: Integer; SourceCode: Code[10])
    var
        L: Record "REC KPK Three Line";
    begin
        L.Kind := KindNo;
        L."Document No." := DocumentNo;
        L."Line No." := LineNo;
        L."Source Code" := SourceCode;
        L.Insert();
    end;

    local procedure SetTwoKey(KeyName: Text)
    begin
        case KeyName of
            'T':
                Two.SetCurrentKey("Lookup Text");
            'C':
                Two.SetCurrentKey("Lookup Code");
            'I':
                Two.SetCurrentKey("Lookup Integer");
            'D':
                Two.SetCurrentKey("Lookup Date");
            'S':
                Two.SetCurrentKey("Lookup DateTime");
            'A':
                Two.SetCurrentKey("Lookup Decimal");
            'F':
                Two.SetCurrentKey("Lookup Boolean");
            'Doc+I':
                Two.SetCurrentKey("Document No.", "Lookup Integer");
            'I+C':
                Two.SetCurrentKey("Lookup Integer", "Lookup Code");
        end;
    end;

    local procedure SetThreeKey(KeyName: Text)
    begin
        case KeyName of
            'T':
                Three.SetCurrentKey("Lookup Text");
            'C':
                Three.SetCurrentKey("Lookup Code");
            'I':
                Three.SetCurrentKey("Lookup Integer");
            'D':
                Three.SetCurrentKey("Lookup Date");
            'S':
                Three.SetCurrentKey("Lookup DateTime");
            'A':
                Three.SetCurrentKey("Lookup Decimal");
            'F':
                Three.SetCurrentKey("Lookup Boolean");
            'Doc+I':
                Three.SetCurrentKey("Document No.", "Lookup Integer");
            'I+C':
                Three.SetCurrentKey("Lookup Integer", "Lookup Code");
        end;
    end;

    local procedure TurnKey(KeyName: Text)
    begin
        case KeyName of
            'T':
                begin
                    Two.SetAscending("Lookup Text", false);
                    Three.SetAscending("Lookup Text", false);
                end;
            'C', 'I+C':
                begin
                    Two.SetAscending("Lookup Code", false);
                    Three.SetAscending("Lookup Code", false);
                end;
            'I', 'Doc+I':
                begin
                    Two.SetAscending("Lookup Integer", false);
                    Three.SetAscending("Lookup Integer", false);
                end;
            'D':
                begin
                    Two.SetAscending("Lookup Date", false);
                    Three.SetAscending("Lookup Date", false);
                end;
            'S':
                begin
                    Two.SetAscending("Lookup DateTime", false);
                    Three.SetAscending("Lookup DateTime", false);
                end;
            'A':
                begin
                    Two.SetAscending("Lookup Decimal", false);
                    Three.SetAscending("Lookup Decimal", false);
                end;
            'F':
                begin
                    Two.SetAscending("Lookup Boolean", false);
                    Three.SetAscending("Lookup Boolean", false);
                end;
        end;
    end;

    // One filter of a text as 'Doc=A Line=10..40': SetRange for one value, SetFilter for an expression.
    local procedure SetOneFilter(Part: Text)
    var
        Name: Text;
        Value: Text;
        LineNo: Integer;
        Expression: Boolean;
        Id: Record "REC KPK Two Line";
    begin
        if Part = '' then
            exit;
        Name := Part.Split('=').Get(1);
        Value := Part.Split('=').Get(2);
        Expression := Value.Contains('.') or Value.Contains('|') or Value.Contains('<');
        case Name of
            'Kind':
                begin
                    Evaluate(LineNo, Value);
                    Three.SetRange(Kind, LineNo);
                end;
            'Doc':
                if Expression then begin
                    Two.SetFilter("Document No.", Value);
                    Three.SetFilter("Document No.", Value);
                end else begin
                    Two.SetRange("Document No.", CopyStr(Value, 1, 20));
                    Three.SetRange("Document No.", CopyStr(Value, 1, 20));
                end;
            'Line':
                if Expression then begin
                    Two.SetFilter("Line No.", Value);
                    Three.SetFilter("Line No.", Value);
                end else begin
                    Evaluate(LineNo, Value);
                    Two.SetRange("Line No.", LineNo);
                    Three.SetRange("Line No.", LineNo);
                end;
            'Unique':
                begin
                    Evaluate(LineNo, Value);
                    Two.SetRange("Unique No.", LineNo);
                end;
            'SystemId':
                begin
                    Evaluate(LineNo, Value);
                    Id.Get('A', LineNo);
                    Two.SetRange(SystemId, Id.SystemId);
                end;
            'Integer':
                begin
                    Two.SetFilter("Lookup Integer", Value);
                    Three.SetFilter("Lookup Integer", Value);
                end;
        end;
    end;

    // Carrier: 1 the Record variable, 2 a RecordRef with SetView, 3 a RecordRef with GetTable. Direction: 1 ascending,
    // 2 Ascending(false), 3 SetAscending(the lookup field, false).
    local procedure Start(PrimaryKeyFields: Integer; Carrier: Integer; KeyName: Text; Filters: Text; Direction: Integer)
    var
        Part: Text;
    begin
        Clear(Two);
        Clear(Three);
        Clear(Ref);
        Fields := PrimaryKeyFields;
        OnRef := Carrier > 1;
        SetTwoKey(KeyName);
        SetThreeKey(KeyName);
        foreach Part in Filters.Split(' ') do
            SetOneFilter(Part);
        if Direction = 2 then begin
            Two.Ascending(false);
            Three.Ascending(false);
        end;
        if Direction = 3 then
            TurnKey(KeyName);
        case Carrier of
            2:
                if Fields = 2 then begin
                    Ref.Open(Database::"REC KPK Two Line");
                    Ref.SetView(Two.GetView(false));
                end else begin
                    Ref.Open(Database::"REC KPK Three Line");
                    Ref.SetView(Three.GetView(false));
                end;
            3:
                if Fields = 2 then
                    Ref.GetTable(Two)
                else
                    Ref.GetTable(Three);
        end;
    end;

    local procedure Find(Which: Text): Boolean
    begin
        case Which of
            'First':
                begin
                    if OnRef then
                        exit(Ref.FindFirst());
                    if Fields = 2 then
                        exit(Two.FindFirst());
                    exit(Three.FindFirst());
                end;
            'Last':
                begin
                    if OnRef then
                        exit(Ref.FindLast());
                    if Fields = 2 then
                        exit(Two.FindLast());
                    exit(Three.FindLast());
                end;
        end;
        if OnRef then
            exit(Ref.FindSet());
        if Fields = 2 then
            exit(Two.FindSet());
        exit(Three.FindSet());
    end;

    local procedure Step(By: Integer): Integer
    begin
        if OnRef then
            exit(Ref.Next(By));
        if Fields = 2 then
            exit(Two.Next(By));
        exit(Three.Next(By));
    end;

    // The row as 'A30=-5', with the lookup of the key as the variable holds it.
    local procedure Row(KeyName: Text): Text
    var
        Id: Text;
        T: Text;
        C: Text;
        I: Integer;
        D: Date;
        S: DateTime;
        A: Decimal;
        F: Boolean;
    begin
        if OnRef then begin
            T := Ref.Field(10).Value();
            C := Ref.Field(11).Value();
            I := Ref.Field(12).Value();
            D := Ref.Field(13).Value();
            S := Ref.Field(14).Value();
            A := Ref.Field(15).Value();
            F := Ref.Field(16).Value();
            if Fields = 3 then
                Id := Format(Ref.Field(6).Value());
            Id += Format(Ref.Field(1).Value()) + Format(Ref.Field(2).Value()) + '=';
            exit(Id + Looked(KeyName, T, C, I, D, S, A, F));
        end;
        if Fields = 2 then
            exit(Two."Document No." + Format(Two."Line No.") + '=' + Looked(KeyName, Two."Lookup Text", Two."Lookup Code",
                Two."Lookup Integer", Two."Lookup Date", Two."Lookup DateTime", Two."Lookup Decimal", Two."Lookup Boolean"));
        exit(Format(Three.Kind) + Three."Document No." + Format(Three."Line No.") + '=' + Looked(KeyName, Three."Lookup Text",
            Three."Lookup Code", Three."Lookup Integer", Three."Lookup Date", Three."Lookup DateTime", Three."Lookup Decimal", Three."Lookup Boolean"));
    end;

    local procedure Looked(KeyName: Text; T: Text; C: Text; I: Integer; D: Date; S: DateTime; A: Decimal; F: Boolean): Text
    begin
        case KeyName of
            'T':
                exit(T);
            'C':
                exit(C);
            'D':
                exit(Format(D, 0, '<Year4>'));
            'S':
                exit(Format(S, 0, '<Year4>'));
            'A':
                exit(Format(A, 0, 9));
            'F':
                exit(Format(F, 0, 2));
            'I+C':
                exit(Format(I, 0, 9) + C);
        end;
        exit(Format(I, 0, 9));
    end;

    // The row as 'A30' when the variable holds the lookup value that its source has, else 'A30!'.
    local procedure RowChecked(KeyName: Text): Text
    var
        Source: Record "REC KPK Source";
        SourceCode: Code[10];
        Shown: Text;
        Id: Text;
    begin
        if OnRef then
            SourceCode := Ref.Field(3).Value()
        else
            if Fields = 2 then
                SourceCode := Two."Source Code"
            else
                SourceCode := Three."Source Code";
        if not Source.Get(SourceCode) then
            Clear(Source);
        Shown := Row(KeyName);
        Id := Shown.Split('=').Get(1);
        if Shown = Id + '=' + Looked(KeyName, Source."Lookup Text", Source."Lookup Code", Source."Lookup Integer", Source."Lookup Date",
            Source."Lookup DateTime", Source."Lookup Decimal", Source."Lookup Boolean")
        then
            exit(Id);
        exit(Id + '!');
    end;

    // The rows from a find on, by Next(By) until it answers 0.
    local procedure Rows(Which: Text; By: Integer; KeyName: Text) Result: List of [Text]
    begin
        if Which <> '' then
            if not Find(Which) then
                exit;
        Result.Add(RowChecked(KeyName));
        while Step(By) <> 0 do
            Result.Add(RowChecked(KeyName));
    end;

    local procedure Join(All: List of [Text]; Backwards: Boolean) Result: Text
    var
        Part: Text;
    begin
        if Backwards then
            All.Reverse();
        foreach Part in All do
            Result += ' ' + Part;
        Result := Result.Trim();
        if Result = '' then
            Result := '-';
    end;

    [TryFunction]
    local procedure TryWalk(KeyName: Text; var Forward: Text; var Deviations: Text)
    var
        Other: Text;
    begin
        Forward := Join(Rows('Set', 1, KeyName), false);
        if Forward <> '-' then begin
            Other := Join(Rows('', -1, KeyName), true);
            if Other <> Forward then
                Deviations += ' back[' + Other + ']';
        end;
        Other := Join(Rows('First', 1, KeyName), false);
        if Other <> Forward then
            Deviations += ' first[' + Other + ']';
        Other := Join(Rows('Last', -1, KeyName), true);
        if Other <> Forward then
            Deviations += ' last[' + Other + ']';
    end;

    // All walks of one key: the rows of FindSet with Next, ascending and with SetAscending(false), and every walk that
    // does not give the same rows: Next(-1) from the end, FindFirst, FindLast with Next(-1), Ascending(false), a RecordRef.
    // Not SetView with SetAscending(false): the view's text turns the whole key, which is a rule of the view.
    procedure Walk(PrimaryKeyFields: Integer; KeyName: Text; Filters: Text) Result: Text
    var
        Carrier: Integer;
        Direction: Integer;
        Forward: Text;
        Deviations: Text;
        Shown: Text;
        First: Array[3] of Text;
        Mirrored: List of [Text];
    begin
        for Carrier := 1 to 3 do
            for Direction := 1 to 3 do
              if (Carrier <> 2) or (Direction <> 3) then begin
                Start(PrimaryKeyFields, Carrier, KeyName, Filters, Direction);
                Forward := '';
                Deviations := '';
                ClearLastError();
                if TryWalk(KeyName, Forward, Deviations) then
                    Shown := Forward + Deviations
                else
                    Shown := Forward + Deviations + ' ERR ' + GetLastErrorText();
                if Carrier = 1 then begin
                    First[Direction] := Shown;
                    case Direction of
                        1, 3:
                            Result += ' | ' + Shown;
                        2:
                            begin
                                Mirrored := First[1].Split(' ');
                                if Join(Mirrored, true) <> Shown then
                                    Result += ' | desc ' + Shown;
                            end;
                    end;
                end else
                    if Shown <> First[Direction] then
                        Result += ' | carrier ' + Format(Carrier) + '/' + Format(Direction) + ' ' + Shown;
            end;
        Result := CopyStr(Result, 4);
    end;

    // The calls of Calls one after the other on the Record of two key fields: each with its answer and the row it leaves.
    procedure Methods(KeyName: Text; Filters: Text; Calls: Text) Result: Text
    var
        Call: Text;
    begin
        Initialize();
        Start(2, 1, KeyName, Filters, 1);
        foreach Call in Calls.Split(' ') do
            Result += ' ' + Call + ':' + OneCall(Call) + '@' + Row(KeyName);
        Result := Result.Trim();
    end;

    local procedure OneCall(Call: Text): Text
    var
        Other: Record "REC KPK Two Line";
        LineNo: Integer;
        Value: Text;
    begin
        if Call.Contains('/') then begin
            Value := Call.Split('/').Get(2);
            if not Evaluate(LineNo, Value.Substring(2)) then
                LineNo := 0;
        end;
        case Call.Split('/').Get(1) of
            'First', 'Last', 'Set':
                exit(Format(Find(Call), 0, 2));
            'Next':
                exit(Format(Two.Next()));
            'Back':
                exit(Format(Two.Next(-1)));
            'Get':
                exit(Format(Two.Get(Value.Substring(1, 1), LineNo), 0, 2));
            'BySystemId':
                begin
                    Other.Get(Value.Substring(1, 1), LineNo);
                    exit(Format(Two.GetBySystemId(Other.SystemId), 0, 2));
                end;
            'Count':
                exit(Format(Two.Count()));
            'IsEmpty':
                exit(Format(Two.IsEmpty(), 0, 2));
            'CalcSums':
                begin
                    Two.CalcSums("Unique No.");
                    exit(Format(Two."Unique No."));
                end;
            'Modify':
                begin
                    Two.Stored += 1;
                    exit(Format(Two.Modify(), 0, 2));
                end;
            'Source':
                begin
                    Two.Validate("Source Code", CopyStr(Value, 1, 10));
                    exit(Format(Two.Modify(), 0, 2));
                end;
            'Rename':
                exit(Format(Two.Rename(Value.Substring(1, 1), LineNo), 0, 2));
            'Delete':
                exit(Format(Two.Delete(), 0, 2));
            'DeleteAll':
                Two.DeleteAll();
            'ModifyAll':
                Two.ModifyAll(Stored, 5);
            'Copy':
                begin
                    Other.Copy(Two);
                    Two.Copy(Other);
                end;
            'AutoCalc':
                Two.SetAutoCalcFields("Lookup Text");
            'Group2':
                Two.FilterGroup(2);
            'Group0':
                Two.FilterGroup(0);
            'DocOff':
                Two.SetRange("Document No.");
            'LineOff':
                Two.SetRange("Line No.");
            'On':
                SetOneFilter(Value);
            else
                exit(Format(Two.Find(Call), 0, 2));
        end;
    end;

    // The lines of the table in primary key order as 'A30 LOW 0'.
    procedure Lines() Result: Text
    var
        L: Record "REC KPK Two Line";
    begin
        if L.FindSet() then
            repeat
                Result += ' ' + L."Document No." + Format(L."Line No.") + L."Source Code" + Format(L.Stored);
            until L.Next() = 0;
    end;

    // One read while the lookup source may not be read, from line A30.
    procedure Denied(KeyName: Text; Filters: Text; Which: Text) Result: Text
    var
        Mock: Codeunit "Permissions Mock";
        Found: Text;
    begin
        Initialize();
        Start(2, 1, KeyName, Filters, 1);
        Two.Get('A', 30);
        Mock.Start();
        Mock.Set('REC KPK None');
        ClearLastError();
        if TryRead(Which, Found) then
            Result := Found
        else
            Result := 'ERR ' + GetLastErrorCode();
        Result += '@' + Row(KeyName);
        Mock.ClearAssignments();
        Mock.Stop();
    end;

    [TryFunction]
    local procedure TryRead(Which: Text; var Found: Text)
    begin
        Found := OneCall(Which);
    end;
}
