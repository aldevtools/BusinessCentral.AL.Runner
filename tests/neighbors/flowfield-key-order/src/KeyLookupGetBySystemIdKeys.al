// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-getbysystemid-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); Permissions Mock (codeunit 131006) from the dependency; own tables 71597 and 71598,
//   permission sets 71597 to 71599, codeunits 71599 to 71601.
// local object: the CalcFormula definitions are what the tests measure (a lookup of each of seven field types), and the permission
//   sets name the tables of this file.
// Probe (al-runner issue 6924): GetBySystemId on a variable keyed on Lookup FlowFields, then Next and Next(-1). Every test runs the
//   same cells on a Record (carrier 1), a RecordRef keyed by GetTable (2) and a RecordRef keyed by SetView (3).
//   Keys: one lookup, a lookup after a stored field, two lookups, three lookups, and one lookup of each of seven types, with the
//   source row present or missing, with and without a filter on the lookup, before and after FindSet. Every lookup field of the
//   table is read after the row. Then the read with the lookup source readable directly, indirectly and not at all.
// BC versions: measured on a local BC 28.5 only.

table 71597 "REC GBM Source"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Group Code"; Code[20]) { }
        field(3; "Group Text"; Text[20]) { }
        field(4; "Group No."; Integer) { }
        field(5; "Group Amount"; Decimal) { }
        field(6; "Group Flag"; Boolean) { }
        field(7; "Group Date"; Date) { }
        field(8; "Group Time"; DateTime) { }
    }

    keys { key(PK; "Line No.") { Clustered = true; } }
}

table 71598 "REC GBM Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Source Line No."; Integer) { }
        field(3; Stored; Integer) { }
        field(10; "Group Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBM Source"."Group Code" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(11; "Group Text"; Text[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBM Source"."Group Text" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(12; "Group No."; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBM Source"."Group No." where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(13; "Group Amount"; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBM Source"."Group Amount" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(14; "Group Flag"; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBM Source"."Group Flag" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(15; "Group Date"; Date)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBM Source"."Group Date" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(16; "Group Time"; DateTime)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBM Source"."Group Time" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 71597 "REC GBM Direct"
{
    Assignable = true;
    Permissions = tabledata "REC GBM Line" = R, tabledata "REC GBM Source" = R;
}

permissionset 71598 "REC GBM Indirect"
{
    Assignable = true;
    Permissions = tabledata "REC GBM Line" = R, tabledata "REC GBM Source" = r;
}

permissionset 71599 "REC GBM None"
{
    Assignable = true;
    Permissions = tabledata "REC GBM Line" = R;
}

codeunit 71599 "REC GBM Data"
{
    procedure Initialize(Missing: Boolean)
    var
        S: Record "REC GBM Source";
        L: Record "REC GBM Line";
    begin
        S.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'G2', 2, 2);
        AddRow(2, '10', 10, 1);
        AddRow(3, 'G2', 2, 2);
        AddRow(4, '', 0, 1);
        AddRow(5, 'G10', 30, 2);
        AddRow(6, '9', 9, 1);
        AddRow(7, 'G2', 2, 2);
        if Missing then begin
            L.Id := 8;
            L."Source Line No." := 999;
            L.Stored := 2;
            L.Insert();
        end;
    end;

    local procedure AddRow(Id: Integer; Group: Text[20]; GroupNo: Integer; Stored: Integer)
    var
        S: Record "REC GBM Source";
        L: Record "REC GBM Line";
    begin
        S."Line No." := Id * 10;
        S."Group Code" := Group;
        S."Group Text" := Group;
        S."Group No." := GroupNo;
        S."Group Amount" := GroupNo + 0.5;
        S."Group Flag" := GroupNo > 9;
        S."Group Date" := DMY2Date(1, 1, 2026) + GroupNo;
        S."Group Time" := CreateDateTime(S."Group Date", 120000T);
        S.Insert();
        L.Id := Id;
        L."Source Line No." := Id * 10;
        L.Stored := Stored;
        L.Insert();
    end;

    local procedure F(Value: Variant): Text
    var
        D: Date;
        DT: DateTime;
    begin
        if Value.IsDate() then begin
            D := Value;
            if D = 0D then
                exit('');
            exit(Format(D, 0, 9));
        end;
        if Value.IsDateTime() then begin
            DT := Value;
            if DT = 0DT then
                exit('');
            exit(Format(DT2Date(DT), 0, 9) + 'T' + Format(DT2Time(DT), 0, 9));
        end;
        exit(Format(Value, 0, 9));
    end;

    // Every lookup field of the buffer: Code,Text,Integer,Decimal,Boolean,Date,DateTime.
    local procedure Values(var L: Record "REC GBM Line"): Text
    begin
        exit(F(L."Group Code") + ',' + F(L."Group Text") + ',' + F(L."Group No.") + ',' + F(L."Group Amount") + ',' +
          F(L."Group Flag") + ',' + F(L."Group Date") + ',' + F(L."Group Time"));
    end;

    local procedure Values(var Ref: RecordRef) Result: Text
    var
        No: Integer;
    begin
        for No := 10 to 16 do begin
            if No > 10 then
                Result += ',';
            Result += F(Ref.Field(No).Value());
        end;
    end;

    local procedure SetKey(var L: Record "REC GBM Line"; KeyName: Text)
    begin
        case KeyName of
            '10':
                L.SetCurrentKey("Group Code");
            '11':
                L.SetCurrentKey("Group Text");
            '12':
                L.SetCurrentKey("Group No.");
            '13':
                L.SetCurrentKey("Group Amount");
            '14':
                L.SetCurrentKey("Group Flag");
            '15':
                L.SetCurrentKey("Group Date");
            '16':
                L.SetCurrentKey("Group Time");
            'S2':
                L.SetCurrentKey(Stored, "Group Text");
            'S3':
                L.SetCurrentKey("Group Text", "Group No.");
            'S4':
                L.SetCurrentKey("Group Code", "Group No.", "Group Flag");
        end;
    end;

    local procedure View(KeyName: Text): Text
    begin
        case KeyName of
            '10':
                exit('SORTING("Group Code")');
            '11':
                exit('SORTING("Group Text")');
            '12':
                exit('SORTING("Group No.")');
            '13':
                exit('SORTING("Group Amount")');
            '14':
                exit('SORTING("Group Flag")');
            '15':
                exit('SORTING("Group Date")');
            '16':
                exit('SORTING("Group Time")');
            'S2':
                exit('SORTING(Stored,"Group Text")');
            'S3':
                exit('SORTING("Group Text","Group No.")');
            'S4':
                exit('SORTING("Group Code","Group No.","Group Flag")');
        end;
    end;

    local procedure SystemIdOfRow(Id: Integer): Guid
    var
        L: Record "REC GBM Line";
    begin
        L.Get(Id);
        exit(L.SystemId);
    end;

    // The filter is on the lookup FlowField of the key, to the value that row 3 has.
    local procedure FilterRec(var L: Record "REC GBM Line"; KeyName: Text)
    begin
        case KeyName of
            '10':
                L.SetRange("Group Code", 'G2');
            '11':
                L.SetRange("Group Text", 'G2');
            '12':
                L.SetRange("Group No.", 2);
            '13':
                L.SetRange("Group Amount", 2.5);
            '14':
                L.SetRange("Group Flag", false);
            '15':
                L.SetRange("Group Date", DMY2Date(3, 1, 2026));
            '16':
                L.SetRange("Group Time", CreateDateTime(DMY2Date(3, 1, 2026), 120000T));
        end;
    end;

    local procedure KeyRec(var L: Record "REC GBM Line"; KeyName: Text; Filtered: Boolean)
    begin
        SetKey(L, KeyName);
        if Filtered then
            FilterRec(L, KeyName);
    end;

    local procedure KeyRef(var Ref: RecordRef; Carrier: Integer; KeyName: Text; Filtered: Boolean)
    var
        L: Record "REC GBM Line";
        No: Integer;
    begin
        if Carrier = 2 then begin
            KeyRec(L, KeyName, Filtered);
            Ref.GetTable(L);
            exit;
        end;
        Ref.Open(Database::"REC GBM Line");
        Ref.SetView(View(KeyName));
        if not Filtered then
            exit;
        Evaluate(No, KeyName);
        case No of
            10, 11:
                Ref.Field(No).SetRange('G2');
            12:
                Ref.Field(No).SetRange(2);
            13:
                Ref.Field(No).SetRange(2.5);
            14:
                Ref.Field(No).SetRange(false);
            15:
                Ref.Field(No).SetRange(DMY2Date(3, 1, 2026));
            16:
                Ref.Field(No).SetRange(CreateDateTime(DMY2Date(3, 1, 2026), 120000T));
        end;
    end;

    local procedure WalkRec(var L: Record "REC GBM Line"; Step: Integer) Result: Text
    var
        N: Integer;
    begin
        while (N < 10) and (L.Next(Step) <> 0) do begin
            Result += Format(L.Id);
            N += 1;
        end;
    end;

    local procedure WalkRef(var Ref: RecordRef; Step: Integer) Result: Text
    var
        N: Integer;
    begin
        while (N < 10) and (Ref.Next(Step) <> 0) do begin
            Result += Format(Ref.Field(1).Value());
            N += 1;
        end;
    end;

    // One read of row Row on a fresh variable, then the walk from it forward, and after a second read backward.
    procedure Read(Carrier: Integer; KeyName: Text; Filtered: Boolean; AfterFindSet: Boolean; Row: Integer; WithValues: Boolean): Text
    var
        L: Record "REC GBM Line";
        Ref: RecordRef;
        Found: Boolean;
        Result: Text;
        Id: Guid;
    begin
        Id := SystemIdOfRow(Row);
        if Carrier = 1 then begin
            KeyRec(L, KeyName, Filtered);
            if AfterFindSet then
                L.FindSet();
            Found := L.GetBySystemId(Id);
            Result := Format(Found, 0, 2) + ' ' + Format(L.Id);
            if WithValues then
                Result += ' [' + Values(L) + ']';
            Result += ' n=' + WalkRec(L, 1);
            L.GetBySystemId(Id);
            exit(Result + ' p=' + WalkRec(L, -1));
        end;
        KeyRef(Ref, Carrier, KeyName, Filtered);
        if AfterFindSet then
            Ref.FindSet();
        Found := Ref.GetBySystemId(Id);
        Result := Format(Found, 0, 2) + ' ' + Format(Ref.Field(1).Value());
        if WithValues then
            Result += ' [' + Values(Ref) + ']';
        Result += ' n=' + WalkRef(Ref, 1);
        Ref.GetBySystemId(Id);
        exit(Result + ' p=' + WalkRef(Ref, -1));
    end;

    [TryFunction]
    local procedure TryFind(var L: Record "REC GBM Line"; var Ref: RecordRef; Carrier: Integer)
    begin
        if Carrier = 1 then
            L.FindSet()
        else
            Ref.FindSet();
    end;

    [TryFunction]
    local procedure TryRead(var L: Record "REC GBM Line"; var Ref: RecordRef; Carrier: Integer; Id: Guid; var Found: Boolean)
    begin
        if Carrier = 1 then
            Found := L.GetBySystemId(Id)
        else
            Found := Ref.GetBySystemId(Id);
    end;

    [TryFunction]
    local procedure TryNext(var L: Record "REC GBM Line"; var Ref: RecordRef; Carrier: Integer; Way: Integer; var Moved: Integer)
    begin
        if Carrier = 1 then
            Moved := L.Next(Way)
        else
            Moved := Ref.Next(Way);
    end;

    local procedure Failure() Result: Text
    begin
        Result := 'ERR ' + GetLastErrorCode();
        ClearLastError();
    end;

    local procedure ReadOne(var L: Record "REC GBM Line"; var Ref: RecordRef; Carrier: Integer; Id: Guid): Text
    var
        Found: Boolean;
        Result: Text;
    begin
        if TryRead(L, Ref, Carrier, Id, Found) then
            Result := Format(Found, 0, 2)
        else
            Result := Failure();
        if Carrier = 1 then
            exit(Result + ' row=' + Format(L.Id) + ' src=' + Format(L."Source Line No.") + ' [' + Values(L) + ']');
        exit(Result + ' row=' + Format(Ref.Field(1).Value()) + ' src=' + Format(Ref.Field(2).Value()) + ' [' + Values(Ref) + ']');
    end;

    local procedure StepOne(var L: Record "REC GBM Line"; var Ref: RecordRef; Carrier: Integer; Way: Integer): Text
    var
        Moved: Integer;
    begin
        if not TryNext(L, Ref, Carrier, Way, Moved) then
            exit(Failure());
        if Carrier = 1 then
            exit(Format(Moved) + ':' + Format(L.Id));
        exit(Format(Moved) + ':' + Format(Ref.Field(1).Value()));
    end;

    // The read of row 3 under permission set SetName: Boolean, stored fields, the lookups, one Next, and one Next(-1)
    // after another read. Walk: 0 no walk, 1 FindSet under the set, 2 FindSet before the set is assigned.
    procedure Permission(Carrier: Integer; SetName: Text; Walk: Integer) Result: Text
    var
        L: Record "REC GBM Line";
        Ref: RecordRef;
        Mock: Codeunit "Permissions Mock";
        Id: Guid;
        WasStarted: Boolean;
    begin
        Id := SystemIdOfRow(3);
        if Carrier = 1 then
            SetKey(L, '11')
        else
            KeyRef(Ref, Carrier, '11', false);
        if Walk = 2 then
            TryFind(L, Ref, Carrier);
        WasStarted := Mock.IsStarted();
        if not WasStarted then
            Mock.Start();
        Mock.Set(CopyStr('REC GBM ' + SetName, 1, 20));
        if Walk = 1 then
            if TryFind(L, Ref, Carrier) then
                Result := 'find=ok '
            else
                Result := 'find=' + Failure() + ' ';
        Result += ReadOne(L, Ref, Carrier, Id);
        Result += ' n=' + StepOne(L, Ref, Carrier, 1);
        ReadOne(L, Ref, Carrier, Id);
        Result += ' p=' + StepOne(L, Ref, Carrier, -1);
        Mock.ClearAssignments();
        if not WasStarted then
            Mock.Stop();
    end;

    local procedure State(var L: Record "REC GBM Line"; var Ref: RecordRef; Carrier: Integer): Text
    begin
        if Carrier = 1 then
            exit(Format(L.Id) + '[' + Values(L) + ']');
        exit(Format(Ref.Field(1).Value()) + '[' + Values(Ref) + ']');
    end;

    local procedure Move(var L: Record "REC GBM Line"; var Ref: RecordRef; Carrier: Integer; Way: Integer): Text
    var
        Moved: Integer;
    begin
        if not TryNext(L, Ref, Carrier, Way, Moved) then
            exit(Failure() + ' ' + State(L, Ref, Carrier));
        exit(Format(Moved) + ':' + State(L, Ref, Carrier));
    end;

    [TryFunction]
    local procedure TryGet(var L: Record "REC GBM Line")
    begin
        L.Get(3);
    end;

    [TryFunction]
    local procedure TryWhich(var L: Record "REC GBM Line"; Which: Text)
    begin
        L.Find(Which);
    end;

    // Rows walked under the None set. Mode 0: FindSet, Count Next, one Next(-1). 1: FindSet before the set, Count Next.
    // 3: FindLast. 4: as 0 with a filter on the Text lookup.
    procedure Walked(Carrier: Integer; KeyName: Text; Mode: Integer; Count: Integer) Result: Text
    var
        L: Record "REC GBM Line";
        Ref: RecordRef;
        Mock: Codeunit "Permissions Mock";
        No: Integer;
    begin
        if Carrier = 1 then begin
            SetKey(L, KeyName);
            if Mode = 4 then
                L.SetRange("Group Text", 'G2');
        end else
            KeyRef(Ref, Carrier, KeyName, Mode = 4);
        if Mode = 1 then
            TryFind(L, Ref, Carrier);
        Mock.Start();
        Mock.Set('REC GBM None');
        case Mode of
            0, 4:
                if not TryFind(L, Ref, Carrier) then
                    Result := Failure() + ' ';
            3:
                if Carrier = 1 then
                    L.FindLast()
                else
                    Ref.FindLast();
        end;
        Result += State(L, Ref, Carrier);
        for No := 1 to Count do
            Result += ' ' + Move(L, Ref, Carrier, 1);
        if Mode = 0 then
            Result += ' p ' + Move(L, Ref, Carrier, -1);
        Mock.ClearAssignments();
        Mock.Stop();
    end;

    // Get(3) (Which empty) or Find(Which) of row 3 under the Code lookup key and the None set, then one Next.
    procedure RowRead(Which: Text) Result: Text
    var
        L: Record "REC GBM Line";
        Ref: RecordRef;
        Mock: Codeunit "Permissions Mock";
        Ok: Boolean;
    begin
        SetKey(L, '10');
        if Which <> '' then
            L.Get(3);
        Mock.Start();
        Mock.Set('REC GBM None');
        if Which = '' then
            Ok := TryGet(L)
        else
            Ok := TryWhich(L, Which);
        if Ok then
            Result := 'ok '
        else
            Result := Failure() + ' ';
        Result += State(L, Ref, 1) + ' ' + Move(L, Ref, 1, 1);
        Mock.ClearAssignments();
        Mock.Stop();
    end;
}

codeunit 71602 "REC GBM Walk Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "REC GBM Data";
        Observer: Codeunit "Probe Observer";

    local procedure Cell(Carrier: Integer; KeyName: Text; Mode: Integer; Count: Integer; Expected: Text)
    begin
        Data.Initialize(false);
        Observer.Observe('walk', Data.Walked(Carrier, KeyName, Mode, Count));
        Observer.Expect('walk', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure SourceNotReadable_TextAndCodeWalk_FillsTheLookups()
    var
        Carrier: Integer;
    begin
        for Carrier := 1 to 2 do
            Cell(Carrier, '11', 0, 7,
              '4[,,0,0,false,,] 1:2[,10,0,0,false,,] 1:6[,9,0,0,false,,] 1:5[,G10,0,0,false,,] 1:1[,G2,0,0,false,,] 1:3[,G2,0,0,false,,] 1:7[,G2,0,0,false,,] 0:7[,G2,0,0,false,,] p -1:3[,G2,0,0,false,,]');
        Cell(3, '10', 0, 7,
          '4[,,0,0,false,,] 1:2[10,,0,0,false,,] 1:6[9,,0,0,false,,] 1:5[G10,,0,0,false,,] 1:1[G2,,0,0,false,,] 1:3[G2,,0,0,false,,] 1:7[G2,,0,0,false,,] 0:7[G2,,0,0,false,,] p -1:3[G2,,0,0,false,,]');
    end;

    [Test]
    procedure SourceNotReadable_OtherTypesWalk_FillsTheLookup()
    begin
        Cell(1, '12', 0, 7,
          '4[,,0,0,false,,] 1:1[,,2,0,false,,] 1:3[,,2,0,false,,] 1:7[,,2,0,false,,] 1:6[,,9,0,false,,] 1:2[,,10,0,false,,] 1:5[,,30,0,false,,] 0:5[,,30,0,false,,] p -1:2[,,10,0,false,,]');
        Cell(1, '13', 0, 7,
          '4[,,0,0.5,false,,] 1:1[,,0,2.5,false,,] 1:3[,,0,2.5,false,,] 1:7[,,0,2.5,false,,] 1:6[,,0,9.5,false,,] 1:2[,,0,10.5,false,,] 1:5[,,0,30.5,false,,] 0:5[,,0,30.5,false,,] p -1:2[,,0,10.5,false,,]');
        Cell(1, '14', 0, 7,
          '1[,,0,0,false,,] 1:3[,,0,0,false,,] 1:4[,,0,0,false,,] 1:6[,,0,0,false,,] 1:7[,,0,0,false,,] 1:2[,,0,0,true,,] 1:5[,,0,0,true,,] 0:5[,,0,0,true,,] p -1:2[,,0,0,true,,]');
        Cell(1, '15', 0, 3,
          '4[,,0,0,false,2026-01-01,] 1:1[,,0,0,false,2026-01-03,] 1:3[,,0,0,false,2026-01-03,] 1:7[,,0,0,false,2026-01-03,] p -1:3[,,0,0,false,2026-01-03,]');
        Cell(1, '16', 0, 3,
          '4[,,0,0,false,,2026-01-01T12:00:00] 1:1[,,0,0,false,,2026-01-03T12:00:00] 1:3[,,0,0,false,,2026-01-03T12:00:00] 1:7[,,0,0,false,,2026-01-03T12:00:00] p -1:3[,,0,0,false,,2026-01-03T12:00:00]');
    end;

    [Test]
    procedure SourceNotReadable_SeveralAndStoredFirstWalk_FillsTheLookups()
    begin
        Cell(1, 'S3', 0, 3, '4[,,0,0,false,,] 1:2[,10,10,0,false,,] 1:6[,9,9,0,false,,] 1:5[,G10,30,0,false,,] p -1:6[,9,9,0,false,,]');
        Cell(1, 'S2', 0, 3, '4[,,0,0,false,,] 1:2[,10,0,0,false,,] 1:6[,9,0,0,false,,] 1:5[,G10,0,0,false,,] p -1:6[,9,0,0,false,,]');
    end;

    [Test]
    procedure SourceNotReadable_FilteredWalk_SelectsAndFills()
    var
        Carrier: Integer;
    begin
        for Carrier := 1 to 2 do
            Cell(Carrier, '11', 4, 3, '1[,G2,0,0,false,,] 1:3[,G2,0,0,false,,] 1:7[,G2,0,0,false,,] 0:7[,G2,0,0,false,,]');
    end;

    [Test]
    procedure SourceNotReadable_FindSetBeforeAndFindLast_FillTheLookup()
    begin
        Cell(1, '11', 1, 2, '4[,,0,0,false,,] 1:2[,10,0,0,false,,] 1:6[,9,0,0,false,,]');
        Cell(1, '11', 3, 0, '7[,G2,0,0,false,,]');
    end;

    [Test]
    procedure SourceNotReadable_GetAndFindEquals_RaiseAndNextGoesOn()
    begin
        Data.Initialize(false);
        Observer.Observe('get', Data.RowRead(''));
        Observer.Observe('find', Data.RowRead('='));
        Observer.Expect('get', 'ERR DB:ClientReadDenied 3[,,0,0,false,,] 1:4[,,0,0,false,,]');
        Observer.Expect('find', 'ERR DB:ClientReadDenied 3[,,0,0,false,,] 1:4[,,0,0,false,,]');
        Observer.Verify();
    end;

    [Test]
    procedure SourceNotReadable_FindMinus_ReadsTheFirstRow()
    begin
        Data.Initialize(false);
        Observer.Observe('first', Data.RowRead('-'));
        Observer.Expect('first', 'ok 4[,,0,0,false,,] 1:2[10,,0,0,false,,]');
        Observer.Verify();
    end;
}

codeunit 71600 "REC GBM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Shape(KeyName: Text; Third: Text; Fifth: Text)
    var
        Data: Codeunit "REC GBM Data";
        Observer: Codeunit "Probe Observer";
        Carrier: Integer;
    begin
        Data.Initialize(false);
        for Carrier := 1 to 3 do begin
            Observer.Observe('walk0', Data.Read(Carrier, KeyName, false, false, 3, true));
            Observer.Observe('walk0r5', Data.Read(Carrier, KeyName, false, false, 5, true));
            Observer.Observe('walk1', Data.Read(Carrier, KeyName, false, true, 5, true));
            Observer.Expect('walk0', Third);
            Observer.Expect('walk0r5', Fifth);
            Observer.Expect('walk1', Fifth);
            Observer.Verify();
        end;
    end;

    // a: row 3 before any walk; b: row 5 (flag true); c: row 8, no source row; d: row 5 after FindSet. With the filter on
    // the lookup: e: row 5, outside it; f: row 3, inside it, after FindSet; g: row 8 after FindSet.
    local procedure Type(KeyName: Text; A: Text; B: Text; C: Text; E: Text; F: Text; G: Text)
    var
        Data: Codeunit "REC GBM Data";
        Observer: Codeunit "Probe Observer";
        Carrier: Integer;
    begin
        Data.Initialize(true);
        for Carrier := 1 to 3 do begin
            Observer.Observe('a', Data.Read(Carrier, KeyName, false, false, 3, true));
            Observer.Observe('b', Data.Read(Carrier, KeyName, false, false, 5, true));
            Observer.Observe('c', Data.Read(Carrier, KeyName, false, false, 8, true));
            Observer.Observe('d', Data.Read(Carrier, KeyName, false, true, 5, true));
            Observer.Observe('e', Data.Read(Carrier, KeyName, true, false, 5, true));
            Observer.Observe('f', Data.Read(Carrier, KeyName, true, true, 3, true));
            Observer.Observe('g', Data.Read(Carrier, KeyName, true, true, 8, false));
            Observer.Expect('a', A);
            Observer.Expect('b', B);
            Observer.Expect('c', C);
            Observer.Expect('d', B);
            Observer.Expect('e', E);
            Observer.Expect('f', F);
            Observer.Expect('g', G);
            Observer.Verify();
        end;
    end;

    [Test]
    procedure GetBySystemId_OneTextLookup_FillsIt()
    begin
        Shape('11', '1 3 [,G2,0,0,false,,] n=7 p=15624', '1 5 [,G10,0,0,false,,] n=137 p=624');
    end;

    [Test]
    procedure GetBySystemId_LookupAfterStoredField_FillsIt()
    begin
        Shape('S2', '1 3 [,G2,0,0,false,,] n=7 p=15624', '1 5 [,G10,0,0,false,,] n=137 p=624');
    end;

    [Test]
    procedure GetBySystemId_TwoLookups_FillsBoth()
    begin
        Shape('S3', '1 3 [,G2,2,0,false,,] n=7 p=15624', '1 5 [,G10,30,0,false,,] n=137 p=624');
    end;

    [Test]
    procedure GetBySystemId_ThreeLookups_FillsAll()
    begin
        Shape('S4', '1 3 [G2,,2,0,false,,] n=7 p=15624', '1 5 [G10,,30,0,true,,] n=137 p=624');
    end;

    [Test]
    procedure GetBySystemId_CodeLookupKey()
    begin
        Type('10', '1 3 [G2,,0,0,false,,] n=7 p=156284', '1 5 [G10,,0,0,false,,] n=137 p=6284', '1 8 [,,0,0,false,,] n=265137 p=4',
          '1 5 [G10,,0,0,false,,] n=137 p=', '1 3 [G2,,0,0,false,,] n=7 p=1', '1 8 n=137 p=');
    end;

    [Test]
    procedure GetBySystemId_TextLookupKey()
    begin
        Type('11', '1 3 [,G2,0,0,false,,] n=7 p=156284', '1 5 [,G10,0,0,false,,] n=137 p=6284', '1 8 [,,0,0,false,,] n=265137 p=4',
          '1 5 [,G10,0,0,false,,] n=137 p=', '1 3 [,G2,0,0,false,,] n=7 p=1', '1 8 n=137 p=');
    end;

    [Test]
    procedure GetBySystemId_IntegerLookupKey()
    begin
        Type('12', '1 3 [,,2,0,false,,] n=7625 p=184', '1 5 [,,30,0,false,,] n= p=2673184', '1 8 [,,0,0,false,,] n=137625 p=4',
          '1 5 [,,30,0,false,,] n= p=731', '1 3 [,,2,0,false,,] n=7 p=1', '1 8 n=137 p=');
    end;

    [Test]
    procedure GetBySystemId_DecimalLookupKey()
    begin
        Type('13', '1 3 [,,0,2.5,false,,] n=7625 p=148', '1 5 [,,0,30.5,false,,] n= p=2673148', '1 8 [,,0,0,false,,] n=4137625 p=',
          '1 5 [,,0,30.5,false,,] n= p=731', '1 3 [,,0,2.5,false,,] n=7 p=1', '1 8 n=137 p=');
    end;

    [Test]
    procedure GetBySystemId_BooleanLookupKey()
    begin
        Type('14', '1 3 [,,0,0,false,,] n=467825 p=1', '1 5 [,,0,0,true,,] n= p=2876431', '1 8 [,,0,0,false,,] n=25 p=76431',
          '1 5 [,,0,0,true,,] n= p=876431', '1 3 [,,0,0,false,,] n=4678 p=1', '1 8 n= p=76431');
    end;

    [Test]
    procedure GetBySystemId_DateLookupKey()
    begin
        Type('15', '1 3 [,,0,0,false,2026-01-03,] n=7625 p=148', '1 5 [,,0,0,false,2026-01-31,] n= p=2673148',
          '1 8 [,,0,0,false,,] n=4137625 p=', '1 5 [,,0,0,false,2026-01-31,] n= p=731', '1 3 [,,0,0,false,2026-01-03,] n=7 p=1',
          '1 8 n=137 p=');
    end;

    [Test]
    procedure GetBySystemId_DateTimeLookupKey()
    begin
        Type('16', '1 3 [,,0,0,false,,2026-01-03T12:00:00] n=7625 p=148', '1 5 [,,0,0,false,,2026-01-31T12:00:00] n= p=2673148',
          '1 8 [,,0,0,false,,] n=4137625 p=', '1 5 [,,0,0,false,,2026-01-31T12:00:00] n= p=731',
          '1 3 [,,0,0,false,,2026-01-03T12:00:00] n=7 p=1', '1 8 n=137 p=');
    end;
}

codeunit 71601 "REC GBM Perm Tests"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    local procedure Cell(SetName: Text; Read: Text)
    var
        Data: Codeunit "REC GBM Data";
        Observer: Codeunit "Probe Observer";
        Carrier: Integer;
    begin
        Data.Initialize(false);
        for Carrier := 1 to 3 do begin
            Observer.Observe('w0', Data.Permission(Carrier, SetName, 0));
            Observer.Observe('w1', Data.Permission(Carrier, SetName, 1));
            Observer.Observe('w2', Data.Permission(Carrier, SetName, 2));
            Observer.Expect('w0', Read);
            Observer.Expect('w1', 'find=ok ' + Read);
            Observer.Expect('w2', Read);
            Observer.Verify();
        end;
    end;

    [Test]
    procedure GetBySystemId_SourceReadable_FillsTheLookup()
    begin
        Cell('Direct', '1 row=3 src=30 [,G2,0,0,false,,] n=1:7 p=-1:1');
    end;

    [Test]
    procedure GetBySystemId_SourceReadableIndirectly_FillsTheLookup()
    begin
        Cell('Indirect', '1 row=3 src=30 [,G2,0,0,false,,] n=1:7 p=-1:1');
    end;

    [Test]
    procedure GetBySystemId_SourceNotReadable_LoadsTheRowAndRaises()
    begin
        Cell('None', 'ERR DB:ClientReadDenied row=3 src=30 [,,0,0,false,,] n=1:4 p=0:3');
    end;
}
