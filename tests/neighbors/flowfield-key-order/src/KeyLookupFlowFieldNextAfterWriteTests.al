// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-next-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); the tables of KeyLookupFlowFieldPartialKey.al, test codeunit 71463
// Probe (al-runner 10555): Next and Next(-1) under a lookup FlowField key after a write. The walk is FindSet and one Next on
//   document B, whose three rows hold A1, M1 and Z9 (-5, 3 and 7). Each value is the answers of Next, Next, Next(-1) and,
//   after the '/', from a second run, of Next(-1), Next(-1), Next, each with the row the variable then holds.
// BC versions: measured on a local BC 28.5 only.
codeunit 71463 "REC KPK Write Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Line: Record "REC KPK Two Line";
        Ref: RecordRef;
        OnRef: Boolean;
        Mode: Integer;
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure AssignedFieldKeepsRow_Code()
    begin
        AssignedFields('C', false);
    end;

    [Test]
    procedure AssignedFieldKeepsRow_RecordRef()
    begin
        AssignedFields('C', true);
    end;

    [Test]
    procedure AssignedFieldKeepsRow_Integer()
    begin
        Prepare(false, 0);
        Check('I', 'Same', '1@B20=7 0@B20=7 -1@B30=3/-1@B10=-5 0@B10=-5 1@B30=3');
        Check('I', 'StOut', '1@B20=7 0@B20=7 -1@B30=3/-1@B10=-5 0@B10=-5 1@B30=3');
        Check('I', 'LineUp', '1@B20=7 0@B20=7 -1@B30=3/-1@B30=3 -1@B10=-5 1@B30=3');
        Check('I', 'DocUp', '1@B20=7 0@B20=7 -1@B30=3/-1@B30=3 -1@B10=-5 1@B30=3');
        Check('I', 'LineDown', '1@B30=3 1@B20=7 -1@B30=3/-1@B10=-5 0@B10=-5 1@B30=3');
        Check('I', 'DocDown', '1@B30=3 1@B20=7 -1@B30=3/-1@B10=-5 0@B10=-5 1@B30=3');
        Check('I', 'FlwUp', '0@B30=99 0@B30=99 -1@B20=7/-1@B20=7 -1@B30=3 1@B20=7');
        Check('I', 'FlwDown', '1@B10=-5 1@B30=3 -1@B10=-5/0@B30=-99 0@B30=-99 1@B10=-5');
        Observer.Verify();
    end;

    [Test]
    procedure AssignedStoredKeyField_Code()
    begin
        Prepare(false, 1);
        Check('C', 'StUp', '0@B30=M1 0@B30=M1 -1@B20=Z9/-1@B20=Z9 -1@B30=M1 1@B20=Z9');
        Check('C', 'StOut', '0@B30=M1 0@B30=M1 -1@B20=Z9/-1@B20=Z9 -1@B30=M1 1@B20=Z9');
        Check('C', 'StDown', '1@B10=A1 1@B30=M1 -1@B10=A1/0@B30=M1 0@B30=M1 1@B10=A1');
        Observer.Verify();
    end;

    [Test]
    procedure AssignedStoredKeyField_Integer()
    begin
        Prepare(false, 1);
        Check('I', 'StUp', '0@B30=3 0@B30=3 -1@B20=7/-1@B20=7 -1@B30=3 1@B20=7');
        Check('I', 'StOut', '0@B30=3 0@B30=3 -1@B20=7/-1@B20=7 -1@B30=3 1@B20=7');
        Check('I', 'StDown', '1@B10=-5 1@B30=3 -1@B10=-5/0@B30=3 0@B30=3 1@B10=-5');
        Observer.Verify();
    end;

    [Test]
    procedure AssignedFilteredField_Code()
    begin
        Prepare(false, 2);
        Check('C', 'StUp', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check('C', 'StOut', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Observer.Verify();
    end;

    [Test]
    procedure ModifyThatMovesNoRow_Code()
    begin
        Prepare(false, 0);
        Check('C', 'ModSame', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check('C', 'Field', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Observer.Verify();
    end;

    [Test]
    procedure WriteThatMovesARow_Code()
    begin
        Prepare(false, 0);
        Check('C', 'ModFwd', '1@B20=Z9 1@B30=ZZ -1@B20=Z9/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check('C', 'SourceFwd', '1@B20=Z9 1@B30=ZZ -1@B20=Z9/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check('C', 'OtherFwd', '1@B20=Z9 1@B30=ZZ -1@B20=Z9/-1@B10=A1 0@B10=A1 1@B20=Z9');
        Check('C', 'Del', '1@B20=Z9 0@B20=Z9 -1@B10=A1/-1@B10=A1 0@B10=A1 1@B20=Z9');
        Observer.Verify();
    end;

    [Test]
    procedure SourceOfFilteredFlowField_Integer()
    begin
        Prepare(false, 3);
        Check('I', 'CurIn', '1@B20=7 0@B20=7 -1@B30=3/-1@B10=-5 0@B10=-5 1@B30=3');
        Observer.Verify();
    end;

    [Test]
    procedure SourceOfFilteredFlowField_Code()
    begin
        Prepare(false, 3);
        Check('C', 'CurIn', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check('C', 'CurOut', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Observer.Verify();
    end;

    local procedure AssignedFields(KeyName: Text; ThroughRef: Boolean)
    begin
        Prepare(ThroughRef, 0);
        Check(KeyName, 'Same', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check(KeyName, 'StOut', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check(KeyName, 'LineUp', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B30=M1 -1@B10=A1 1@B30=M1');
        Check(KeyName, 'DocUp', '1@B20=Z9 0@B20=Z9 -1@B30=M1/-1@B30=M1 -1@B10=A1 1@B30=M1');
        Check(KeyName, 'LineDown', '1@B30=M1 1@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check(KeyName, 'DocDown', '1@B30=M1 1@B20=Z9 -1@B30=M1/-1@B10=A1 0@B10=A1 1@B30=M1');
        Check(KeyName, 'FlwUp', '0@B30=ZZZ 0@B30=ZZZ -1@B20=Z9/-1@B20=Z9 -1@B30=M1 1@B20=Z9');
        Check(KeyName, 'FlwDown', '1@B10=A1 1@B30=M1 -1@B10=A1/0@B30= 0@B30= 1@B10=A1');
        Observer.Verify();
    end;

    local procedure Prepare(ThroughRef: Boolean; CellMode: Integer)
    begin
        Clear(Observer);
        OnRef := ThroughRef;
        Mode := CellMode;
    end;

    local procedure Check(KeyName: Text; WriteName: Text; Expected: Text)
    begin
        Observer.Observe(WriteName, AfterWrite(KeyName, WriteName, 1) + '/' + AfterWrite(KeyName, WriteName, -1));
        Observer.Expect(WriteName, Expected);
    end;

    local procedure AfterWrite(KeyName: Text; WriteName: Text; By: Integer): Text
    begin
        Seed();
        Start(KeyName);
        if OnRef then
            Ref.FindSet()
        else
            Line.FindSet();
        Step(1, KeyName);
        DoWrite(WriteName, KeyName);
        exit(Step(By, KeyName) + ' ' + Step(By, KeyName) + ' ' + Step(-By, KeyName));
    end;

    local procedure Seed()
    var
        Source: Record "REC KPK Source";
        L: Record "REC KPK Two Line";
    begin
        L.DeleteAll();
        Source.DeleteAll();
        AddSource('LOW', 'A1', -5);
        AddSource('MID', 'M1', 3);
        AddSource('HIGH', 'Z9', 7);
        AddSource('TOP', 'ZZ', 9);
        AddSource('DEEP', '', -9);
        AddLine('A', 10, 'HIGH');
        AddLine('B', 10, 'LOW');
        AddLine('B', 20, 'HIGH');
        AddLine('B', 30, 'MID');
        AddLine('N', 10, 'LOW');
    end;

    local procedure AddSource(SourceCode: Code[10]; C: Code[20]; I: Integer)
    var
        Source: Record "REC KPK Source";
    begin
        Source."Code" := SourceCode;
        Source."Lookup Code" := C;
        Source."Lookup Integer" := I;
        Source.Insert();
    end;

    local procedure AddLine(DocumentNo: Code[20]; LineNo: Integer; SourceCode: Code[10])
    var
        L: Record "REC KPK Two Line";
    begin
        L.SetCurrentKey("Unique No.");
        if L.FindLast() then;
        L."Unique No." += 1;
        L."Document No." := DocumentNo;
        L."Line No." := LineNo;
        L."Source Code" := SourceCode;
        L.Insert();
    end;

    // Mode 0: sort by the FlowField. 1: sort by Stored and the FlowField. 2: and a filter on Stored. 3: and a filter on
    // another FlowField.
    local procedure Start(KeyName: Text)
    begin
        Clear(Line);
        Clear(Ref);
        if KeyName = 'C' then begin
            if Mode = 1 then
                Line.SetCurrentKey(Stored, "Lookup Code")
            else
                Line.SetCurrentKey("Lookup Code");
            if Mode = 3 then
                Line.SetFilter("Lookup Integer", '<>100');
        end else begin
            if Mode = 1 then
                Line.SetCurrentKey(Stored, "Lookup Integer")
            else
                Line.SetCurrentKey("Lookup Integer");
            if Mode = 3 then
                Line.SetFilter("Lookup Code", '<>Q*');
        end;
        if Mode = 2 then
            Line.SetFilter(Stored, '..10');
        Line.SetRange("Document No.", 'B');
        if OnRef then
            Ref.GetTable(Line);
    end;

    local procedure Step(By: Integer; KeyName: Text): Text
    begin
        if OnRef then
            exit(Format(Ref.Next(By)) + '@' + Format(Ref.Field(1).Value()) + Format(Ref.Field(2).Value()) + '=' + Format(Ref.Field(11).Value()));
        if KeyName = 'C' then
            exit(Format(Line.Next(By)) + '@' + Line."Document No." + Format(Line."Line No.") + '=' + Line."Lookup Code");
        exit(Format(Line.Next(By)) + '@' + Line."Document No." + Format(Line."Line No.") + '=' + Format(Line."Lookup Integer"));
    end;

    local procedure DoWrite(Name: Text; KeyName: Text)
    var
        L: Record "REC KPK Two Line";
        Source: Record "REC KPK Source";
        Top: Record "REC KPK Source";
    begin
        if OnRef then
            Ref.SetTable(L)
        else
            L := Line;
        case Name of
            'Same':
                Assign(2, L."Line No.");
            'LineUp':
                Assign(2, L."Line No." + 5);
            'LineDown':
                Assign(2, L."Line No." - 5);
            'DocUp':
                Assign(1, 'ZZ');
            'DocDown':
                Assign(1, '0');
            'StUp':
                Assign(5, 5);
            'StDown':
                Assign(5, -5);
            'StOut':
                Assign(5, 99);
            'FlwUp':
                if KeyName = 'C' then
                    Assign(11, 'ZZZ')
                else
                    Assign(12, 99);
            'FlwDown':
                if KeyName = 'C' then
                    Assign(11, '')
                else
                    Assign(12, -99);
            'Field', 'ModSame', 'ModFwd':
                begin
                    if Name <> 'ModSame' then
                        Assign(3, 'TOP');
                    Assign(5, 1);
                    if Name <> 'Field' then
                        if OnRef then
                            Ref.Modify()
                        else
                            Line.Modify();
                end;
            'OtherFwd':
                begin
                    L.Get(L."Document No.", L."Line No.");
                    L."Source Code" := 'TOP';
                    L.Modify();
                end;
            'SourceFwd':
                begin
                    Source.Get(L."Source Code");
                    Top.Get('TOP');
                    Source."Lookup Code" := Top."Lookup Code";
                    Source."Lookup Integer" := Top."Lookup Integer";
                    Source.Modify();
                end;
            'Del':
                if OnRef then
                    Ref.Delete()
                else
                    Line.Delete();
            'CurIn':
                SourceWrite(L."Source Code", KeyName, false);
            'CurOut':
                SourceWrite(L."Source Code", KeyName, true);
        end;
    end;

    local procedure Assign(FieldNo: Integer; NewValue: Variant)
    var
        F: FieldRef;
        N: Integer;
        C: Code[20];
        S: Code[10];
    begin
        if OnRef then begin
            F := Ref.Field(FieldNo);
            F.Value := NewValue;
            exit;
        end;
        case FieldNo of
            1:
                begin
                    C := NewValue;
                    Line."Document No." := C;
                end;
            2:
                begin
                    N := NewValue;
                    Line."Line No." := N;
                end;
            3:
                begin
                    S := NewValue;
                    Line."Source Code" := S;
                end;
            5:
                begin
                    N := NewValue;
                    Line.Stored := N;
                end;
            11:
                begin
                    C := NewValue;
                    Line."Lookup Code" := C;
                end;
            12:
                begin
                    N := NewValue;
                    Line."Lookup Integer" := N;
                end;
        end;
    end;

    // The field of the source that only the filter reads.
    local procedure SourceWrite(SourceCode: Code[10]; KeyName: Text; Out: Boolean)
    var
        Source: Record "REC KPK Source";
    begin
        Source.Get(SourceCode);
        if KeyName = 'C' then begin
            if Out then
                Source."Lookup Integer" := 100
            else
                Source."Lookup Integer" := 50;
        end else
            if Out then
                Source."Lookup Code" := 'Q1'
            else
                Source."Lookup Code" := 'B1';
        Source.Modify();
    end;
}
