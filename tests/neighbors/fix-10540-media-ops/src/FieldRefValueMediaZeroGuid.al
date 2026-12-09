// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/fieldref/fieldref-value-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160); self-contained objects 75845 - 75848
// Probe: runner issue 10540. FieldRef.Value (assignment, the Value method call and Validate) on a Media field and on a MediaSet
//        field with Text and Guid values: the textual zero GUID with and without braces, an empty text, a random GUID as text
//        with and without braces, a text that is no GUID, the null Guid, a random Guid, and (after an import) the field's own
//        id as Guid and as Text. Per case: whether BC raises (and the error text), what the field then shows (HasValue,
//        null MediaId, MediaSet Count), what the FieldRef reads back, whether a Modify and a re-read keep it, and whether the
//        Tenant Media row of the cleared media is still there. Stored table rows, a temporary record variable and a table
//        with TableType = Temporary.
//        Media ids are GUIDs and are never printed: relations only.
// Facts (BC 27.5, 28.5 and 29.0, all the same): no value is refused except an empty Text and a Text that is no GUID
//        (InvalidGuidFormat). The zero GUID as Text with or without braces, as Guid, through Validate and through the Value method call
//        leaves an empty field (HasValue No, null MediaId, MediaSet Count 0). The FieldRef reads back a 38 character GUID text that equals
//        the zero GUID with braces. A random GUID is stored as the field's id (null MediaId No, HasValue No, Count 0) and replaces a held
//        media: the Tenant Media row of the replaced id is gone. Clearing with the zero GUID deletes that row too; assigning the field's
//        own id keeps it.
// BC versions: 27, 28, 29

table 75845 "LT MZ Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 75846 "LT MZ Temp Row"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 75847 "LT MZ Step"
{
    var
        Storage: Text;
        Target: Text;
        Prepare: Text;
        Kind: Text;
        Result: Text;
        AssignedGuid: Guid;
        OldId: Guid;
        OldItem1: Guid;
        OldItem2: Guid;

    procedure SetStep(NewStorage: Text; NewTarget: Text; NewPrepare: Text; NewKind: Text)
    begin
        Storage := NewStorage;
        Target := NewTarget;
        Prepare := NewPrepare;
        Kind := NewKind;
        Result := '';
    end;

    procedure GetResult(): Text
    begin
        exit(Result);
    end;

    local procedure TextStream(var TempBlob: Codeunit "Temp Blob"; var InS: InStream)
    var
        OutS: OutStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('mz content');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
    end;

    local procedure Describe(var Row: Record "LT MZ Row"): Text
    begin
        exit('pic hv=' + Format(Row.Pic.HasValue()) + ' null=' + Format(IsNullGuid(Row.Pic.MediaId())) +
            ' pics n=' + Format(Row.Pics.Count()) + ' null=' + Format(IsNullGuid(Row.Pics.MediaId())));
    end;

    local procedure DescribeTemp(var Row: Record "LT MZ Temp Row"): Text
    begin
        exit('pic hv=' + Format(Row.Pic.HasValue()) + ' null=' + Format(IsNullGuid(Row.Pic.MediaId())) +
            ' pics n=' + Format(Row.Pics.Count()) + ' null=' + Format(IsNullGuid(Row.Pics.MediaId())));
    end;

    local procedure ImportInto(var Row: Record "LT MZ Row")
    var
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
    begin
        if Prepare <> 'imported' then
            exit;
        if Target = 'pic' then begin
            TextStream(TempBlob, InS);
            Row.Pic.ImportStream(InS, 'd');
            OldId := Row.Pic.MediaId();
        end else begin
            TextStream(TempBlob, InS);
            Row.Pics.ImportStream(InS, 'a');
            TextStream(TempBlob, InS);
            Row.Pics.ImportStream(InS, 'b');
            OldId := Row.Pics.MediaId();
            OldItem1 := Row.Pics.Item(1);
            OldItem2 := Row.Pics.Item(2);
        end;
    end;

    local procedure ImportIntoTemp(var Row: Record "LT MZ Temp Row")
    var
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
    begin
        if Prepare <> 'imported' then
            exit;
        if Target = 'pic' then begin
            TextStream(TempBlob, InS);
            Row.Pic.ImportStream(InS, 'd');
            OldId := Row.Pic.MediaId();
        end else begin
            TextStream(TempBlob, InS);
            Row.Pics.ImportStream(InS, 'a');
            TextStream(TempBlob, InS);
            Row.Pics.ImportStream(InS, 'b');
            OldId := Row.Pics.MediaId();
            OldItem1 := Row.Pics.Item(1);
            OldItem2 := Row.Pics.Item(2);
        end;
    end;

    local procedure Assign(var RecRef: RecordRef)
    var
        FR: FieldRef;
        NullGuid: Guid;
        FieldNumber: Integer;
        Zero: Text;
        Plain: Text;
    begin
        if Target = 'pic' then
            FieldNumber := 2
        else
            FieldNumber := 3;
        FR := RecRef.Field(FieldNumber);
        Zero := '{00000000-0000-0000-0000-000000000000}';
        Plain := '00000000-0000-0000-0000-000000000000';
        case Kind of
            'text braces zero':
                FR.Value := Zero;
            'text plain zero':
                FR.Value := Plain;
            'text empty':
                FR.Value := '';
            'text braces random':
                begin
                    AssignedGuid := CreateGuid();
                    FR.Value := Format(AssignedGuid);
                end;
            'text plain random':
                begin
                    AssignedGuid := CreateGuid();
                    FR.Value := Format(AssignedGuid, 0, 4);
                end;
            'text garbage':
                FR.Value := 'not a guid';
            'guid zero':
                FR.Value := NullGuid;
            'guid random':
                begin
                    AssignedGuid := CreateGuid();
                    FR.Value := AssignedGuid;
                end;
            'guid own':
                FR.Value := OldId;
            'text own':
                FR.Value := Format(OldId);
            'validate text zero':
                FR.Validate(Zero);
            'validate guid zero':
                FR.Validate(NullGuid);
            'method text zero':
                FR.Value(Zero);
            'method guid zero':
                FR.Value(NullGuid);
        end;
    end;

    // What the FieldRef reads back, as relations to the assigned value (the ids themselves are never printed).
    local procedure ReadBack(var RecRef: RecordRef): Text
    var
        FR: FieldRef;
        V: Variant;
        G: Guid;
        FieldNumber: Integer;
    begin
        if Target = 'pic' then
            FieldNumber := 2
        else
            FieldNumber := 3;
        FR := RecRef.Field(FieldNumber);
        V := FR.Value;
        if not V.IsGuid() then
            exit('rb other text=' + Format(V.IsText()) + ' len=' + Format(StrLen(Format(V))) +
                ' zero=' + Format(Format(V) = '{00000000-0000-0000-0000-000000000000}') + ' assigned=' + Format(Format(V) = Format(AssignedGuid)));
        G := V;
        exit('rb guid null=' + Format(IsNullGuid(G)) + ' assigned=' + Format(G = AssignedGuid) + ' old=' + Format(G = OldId));
    end;

    local procedure OldRows(): Text
    var
        TM: Record "Tenant Media";
        Rows: Text;
    begin
        if Prepare <> 'imported' then
            exit('');
        if Target = 'pic' then
            exit(' / old tm=' + Format(TM.Get(OldId)));
        Rows := ' / old tm 1=' + Format(TM.Get(OldItem1));
        Rows += ' 2=' + Format(TM.Get(OldItem2));
        exit(Rows);
    end;

    local procedure CleanOld()
    var
        TM: Record "Tenant Media";
    begin
        if Prepare <> 'imported' then
            exit;
        if Target = 'pic' then begin
            if TM.Get(OldId) then
                TM.Delete();
            exit;
        end;
        if TM.Get(OldItem1) then
            TM.Delete();
        if TM.Get(OldItem2) then
            TM.Delete();
    end;

    trigger OnRun()
    var
        Stored: Record "LT MZ Row";
        TempVar: Record "LT MZ Row" temporary;
        TempTab: Record "LT MZ Temp Row";
        RecRef: RecordRef;
        Ok: Boolean;
    begin
        case Storage of
            'stored':
                begin
                    Stored.DeleteAll();
                    Stored.Init();
                    Stored.Id := 1;
                    Stored.Insert();
                    ImportInto(Stored);
                    Stored.Modify();
                    RecRef.GetTable(Stored);
                    Assign(RecRef);
                    Result := ReadBack(RecRef);
                    RecRef.SetTable(Stored);
                    Result += ' / ' + Describe(Stored);
                    Ok := RecRef.Modify();
                    Result += ' / mod=' + Format(Ok);
                    Clear(Stored);
                    Stored.Get(1);
                    Result += ' / get: ' + Describe(Stored) + OldRows();
                    Stored.Delete();
                end;
            'temp var':
                begin
                    TempVar.Init();
                    TempVar.Id := 1;
                    TempVar.Insert();
                    ImportInto(TempVar);
                    TempVar.Modify();
                    RecRef.GetTable(TempVar);
                    Assign(RecRef);
                    Result := ReadBack(RecRef);
                    RecRef.SetTable(TempVar);
                    Result += ' / ' + Describe(TempVar);
                    Ok := RecRef.Modify();
                    Result += ' / mod=' + Format(Ok);
                    Clear(TempVar);
                    TempVar.Get(1);
                    Result += ' / get: ' + Describe(TempVar) + OldRows();
                end;
            'temp table':
                begin
                    TempTab.Init();
                    TempTab.Id := 1;
                    TempTab.Insert();
                    ImportIntoTemp(TempTab);
                    TempTab.Modify();
                    RecRef.GetTable(TempTab);
                    Assign(RecRef);
                    Result := ReadBack(RecRef);
                    RecRef.SetTable(TempTab);
                    Result += ' / ' + DescribeTemp(TempTab);
                    Ok := RecRef.Modify();
                    Result += ' / mod=' + Format(Ok);
                    Clear(TempTab);
                    TempTab.Get(1);
                    Result += ' / get: ' + DescribeTemp(TempTab) + OldRows();
                end;
        end;
        CleanOld();
    end;
}

codeunit 75848 "LT FieldRef Media Zero Guid"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    // Every case runs in a codeunit of its own: an error BC raises is observed and the test goes on, and the writes of a
    // failed case are rolled back.
    local procedure RunKind(Storage: Text; Target: Text; Prepare: Text; Kind: Text)
    var
        Step: Codeunit "LT MZ Step";
    begin
        Step.SetStep(Storage, Target, Prepare, Kind);
        ClearLastError();
        if Step.Run() then
            Observer.Observe(Kind, 'ok: ' + Step.GetResult())
        else
            Observer.Observe(Kind, 'error: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;

    local procedure ZeroKinds(Storage: Text; Target: Text; Prepare: Text)
    begin
        RunKind(Storage, Target, Prepare, 'text braces zero');
        RunKind(Storage, Target, Prepare, 'text plain zero');
        RunKind(Storage, Target, Prepare, 'text empty');
        RunKind(Storage, Target, Prepare, 'text garbage');
        RunKind(Storage, Target, Prepare, 'guid zero');
        RunKind(Storage, Target, Prepare, 'validate text zero');
        RunKind(Storage, Target, Prepare, 'validate guid zero');
        RunKind(Storage, Target, Prepare, 'method text zero');
        RunKind(Storage, Target, Prepare, 'method guid zero');
    end;

    local procedure RandomKinds(Storage: Text; Target: Text; Prepare: Text)
    begin
        RunKind(Storage, Target, Prepare, 'text braces random');
        RunKind(Storage, Target, Prepare, 'text plain random');
        RunKind(Storage, Target, Prepare, 'guid random');
    end;

    local procedure OwnKinds(Storage: Text; Target: Text; Prepare: Text)
    begin
        RunKind(Storage, Target, Prepare, 'guid own');
        RunKind(Storage, Target, Prepare, 'text own');
    end;

    [Test]
    procedure Media_Stored_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('stored', 'pic', 'none');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Stored_RandomKinds()
    begin
        Clear(Observer);
        RandomKinds('stored', 'pic', 'none');
        Observer.Expect('text braces random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Expect('text plain random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Expect('guid random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_TempVar_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('temp var', 'pic', 'none');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_TempVar_RandomKinds()
    begin
        Clear(Observer);
        RandomKinds('temp var', 'pic', 'none');
        Observer.Expect('text braces random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Expect('text plain random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Expect('guid random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_TempTable_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('temp table', 'pic', 'none');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_TempTable_RandomKinds()
    begin
        Clear(Observer);
        RandomKinds('temp table', 'pic', 'none');
        Observer.Expect('text braces random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Expect('text plain random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Expect('guid random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Stored_Imported_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('stored', 'pic', 'imported');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=No');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=No');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=No');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=No');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=No');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=No');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=No');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Stored_Imported_OwnAndRandomKinds()
    begin
        Clear(Observer);
        OwnKinds('stored', 'pic', 'imported');
        RandomKinds('stored', 'pic', 'imported');
        Observer.Expect('guid own', 'ok: rb other text=No len=38 zero=No assigned=No / pic hv=Yes null=No pics n=0 null=Yes / mod=Yes / get: pic hv=Yes null=No pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('text own', 'ok: rb other text=No len=38 zero=No assigned=No / pic hv=Yes null=No pics n=0 null=Yes / mod=Yes / get: pic hv=Yes null=No pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('text braces random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes / old tm=No');
        Observer.Expect('text plain random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes / old tm=No');
        Observer.Expect('guid random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=No pics n=0 null=Yes / mod=Yes / get: pic hv=No null=No pics n=0 null=Yes / old tm=No');
        Observer.Verify();
    end;

    [Test]
    procedure Media_TempVar_Imported_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('temp var', 'pic', 'imported');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_TempVar_Imported_OwnKinds()
    begin
        Clear(Observer);
        OwnKinds('temp var', 'pic', 'imported');
        Observer.Expect('guid own', 'ok: rb other text=No len=38 zero=No assigned=No / pic hv=Yes null=No pics n=0 null=Yes / mod=Yes / get: pic hv=Yes null=No pics n=0 null=Yes / old tm=Yes');
        Observer.Expect('text own', 'ok: rb other text=No len=38 zero=No assigned=No / pic hv=Yes null=No pics n=0 null=Yes / mod=Yes / get: pic hv=Yes null=No pics n=0 null=Yes / old tm=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Stored_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('stored', 'pics', 'none');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Stored_RandomKinds()
    begin
        Clear(Observer);
        RandomKinds('stored', 'pics', 'none');
        Observer.Expect('text braces random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No');
        Observer.Expect('text plain random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No');
        Observer.Expect('guid random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_TempVar_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('temp var', 'pics', 'none');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_TempTable_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('temp table', 'pics', 'none');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_TempTable_RandomKinds()
    begin
        Clear(Observer);
        RandomKinds('temp table', 'pics', 'none');
        Observer.Expect('text braces random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No');
        Observer.Expect('text plain random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No');
        Observer.Expect('guid random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Stored_Imported_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('stored', 'pics', 'imported');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=No 2=No');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=No 2=No');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=No 2=No');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=No 2=No');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=No 2=No');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=No 2=No');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=No 2=No');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Stored_Imported_OwnAndRandomKinds()
    begin
        Clear(Observer);
        OwnKinds('stored', 'pics', 'imported');
        RandomKinds('stored', 'pics', 'imported');
        Observer.Expect('guid own', 'ok: rb other text=No len=38 zero=No assigned=No / pic hv=No null=Yes pics n=2 null=No / mod=Yes / get: pic hv=No null=Yes pics n=2 null=No / old tm 1=Yes 2=Yes');
        Observer.Expect('text own', 'ok: rb other text=No len=38 zero=No assigned=No / pic hv=No null=Yes pics n=2 null=No / mod=Yes / get: pic hv=No null=Yes pics n=2 null=No / old tm 1=Yes 2=Yes');
        Observer.Expect('text braces random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No / old tm 1=No 2=No');
        Observer.Expect('text plain random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No / old tm 1=No 2=No');
        Observer.Expect('guid random', 'ok: rb other text=No len=38 zero=No assigned=Yes / pic hv=No null=Yes pics n=0 null=No / mod=Yes / get: pic hv=No null=Yes pics n=0 null=No / old tm 1=No 2=No');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_TempVar_Imported_ZeroKinds()
    begin
        Clear(Observer);
        ZeroKinds('temp var', 'pics', 'imported');
        Observer.Expect('text braces zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=Yes 2=Yes');
        Observer.Expect('text plain zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=Yes 2=Yes');
        Observer.Expect('text empty', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('text garbage', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=Yes 2=Yes');
        Observer.Expect('validate text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=Yes 2=Yes');
        Observer.Expect('validate guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=Yes 2=Yes');
        Observer.Expect('method text zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=Yes 2=Yes');
        Observer.Expect('method guid zero', 'ok: rb other text=No len=38 zero=Yes assigned=Yes / pic hv=No null=Yes pics n=0 null=Yes / mod=Yes / get: pic hv=No null=Yes pics n=0 null=Yes / old tm 1=Yes 2=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_TempVar_Imported_OwnKinds()
    begin
        Clear(Observer);
        OwnKinds('temp var', 'pics', 'imported');
        Observer.Expect('guid own', 'ok: rb other text=No len=38 zero=No assigned=No / pic hv=No null=Yes pics n=2 null=No / mod=Yes / get: pic hv=No null=Yes pics n=2 null=No / old tm 1=Yes 2=Yes');
        Observer.Expect('text own', 'ok: rb other text=No len=38 zero=No assigned=No / pic hv=No null=Yes pics n=2 null=No / mod=Yes / get: pic hv=No null=Yes pics n=2 null=No / old tm 1=Yes 2=Yes');
        Observer.Verify();
    end;
}
