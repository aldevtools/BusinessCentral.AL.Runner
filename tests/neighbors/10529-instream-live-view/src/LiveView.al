table 50100 "N LV Rec"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(3; Data2; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// An InStream created before the Blob is replaced (al-runner issue 10529). One test per shape: the served ones assert what BC
// returned (corpus PR 2077), the neighbors report what the runner answers (a failure whose message holds the value).
codeunit 50101 "N LV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Fill(var Rec: Record "N LV Rec"; RowId: Integer; Txt: Text)
    var
        Out: OutStream;
    begin
        Rec.Init();
        Rec.Id := RowId;
        Rec.Insert();
        if Txt <> '' then begin
            Rec.Data.CreateOutStream(Out);
            Out.WriteText(Txt);
            Rec.Modify();
        end;
    end;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('expected [%1] but was [%2]', Want, Got);
    end;

    // The runner's answer, shown as the failure message of a shape no cell measured.
    local procedure Show(Got: Text)
    begin
        Error('answer [%1]', Got);
    end;

    local procedure Prepare(var Rec: Record "N LV Rec"; var Other: Record "N LV Rec"; var S: InStream; Old: Text)
    begin
        Rec.DeleteAll();
        Other.DeleteAll();
        Fill(Rec, 1, Old);
        Fill(Other, 2, 'hello');
        Other.CalcFields(Data);
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(S);
    end;

    // --- served: the reader sees the new content from its position (assumption instream-live-view)

    [Test]
    procedure Assign_Stored_ReaderUnread()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        Rec.Data := Other.Data;
        S.ReadText(T);
        Expect('hello', T);
    end;

    [Test]
    procedure Assign_Stored_ReaderPartlyRead()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        S.ReadText(T, 2);
        Rec.Data := Other.Data;
        S.ReadText(T);
        Expect('llo', T);
    end;

    [Test]
    procedure Assign_Stored_EmptyTarget()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, '');
        Rec.Data := Other.Data;
        S.ReadText(T);
        Expect('hello', T);
    end;

    [Test]
    procedure Assign_TemporaryTarget()
    var
        Rec: Record "N LV Rec" temporary;
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Other.DeleteAll();
        Fill(Rec, 1, 'abcdef');
        Fill(Other, 2, 'hello');
        Other.CalcFields(Data);
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(S);
        Rec.Data := Other.Data;
        S.ReadText(T);
        Expect('hello', T);
    end;

    [Test]
    procedure TempBlob_FromFieldRef_ReporterRepro()
    var
        TB: Codeunit "Temp Blob";
        Src: Record "N LV Rec";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Out: OutStream;
        S: InStream;
        T: Text;
    begin
        Src.DeleteAll();
        Fill(Src, 1, 'hello');
        TB.CreateOutStream(Out);
        Out.WriteText('abcdef');
        TB.CreateInStream(S);
        RecRef.GetTable(Src);
        FldRef := RecRef.Field(2);
        TB.FromFieldRef(FldRef);
        S.ReadText(T);
        Expect('hello', T);
    end;

    [Test]
    procedure TempBlob_FromRecord_EmptyBlob()
    var
        TB: Codeunit "Temp Blob";
        Src: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Src.DeleteAll();
        Fill(Src, 1, 'hello');
        TB.CreateInStream(S);
        TB.FromRecord(Src, Src.FieldNo(Data));
        S.ReadText(T);
        Expect('hello', T);
    end;

    [Test]
    procedure TempBlob_FromRecordRef_PartlyRead()
    var
        TB: Codeunit "Temp Blob";
        Src: Record "N LV Rec";
        RecRef: RecordRef;
        Out: OutStream;
        S: InStream;
        T: Text;
    begin
        Src.DeleteAll();
        Fill(Src, 1, 'hello');
        TB.CreateOutStream(Out);
        Out.WriteText('abcdef');
        TB.CreateInStream(S);
        S.ReadText(T, 2);
        RecRef.GetTable(Src);
        TB.FromRecordRef(RecRef, Src.FieldNo(Data));
        S.ReadText(T);
        Expect('llo', T);
    end;

    [Test]
    procedure TempBlob_Clear_DetachesTheReader()
    var
        TB: Codeunit "Temp Blob";
        Out: OutStream;
        Out2: OutStream;
        S: InStream;
        T: Text;
    begin
        TB.CreateOutStream(Out);
        Out.WriteText('abcdef');
        TB.CreateInStream(S);
        Clear(TB);
        TB.CreateOutStream(Out2);
        Out2.WriteText('hello');
        T := 'unset';
        S.ReadText(T);
        Expect('', T);
    end;

    // --- refused: the reader stands past the end of the new content, where BC reads freed memory

    [Test]
    procedure Assign_ReaderReadToEnd_ThenShorterContent()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        S.ReadText(T);
        Rec.Data := Other.Data;
        S.ReadText(T);
        Show(T);
    end;

    [Test]
    procedure TempBlob_FromFieldRef_EmptySource_PartlyRead()
    var
        TB: Codeunit "Temp Blob";
        Src: Record "N LV Rec";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Out: OutStream;
        S: InStream;
        T: Text;
    begin
        Src.DeleteAll();
        Fill(Src, 1, '');
        TB.CreateOutStream(Out);
        Out.WriteText('abcdef');
        TB.CreateInStream(S);
        S.ReadText(T, 2);
        RecRef.GetTable(Src);
        FldRef := RecRef.Field(2);
        TB.FromFieldRef(FldRef);
        S.ReadText(T);
        Show(T);
    end;

    [Test]
    procedure CalcFields_ReaderReadToEnd_ThenShorterContent()
    var
        Rec: Record "N LV Rec";
        Rec2: Record "N LV Rec";
        Other: Record "N LV Rec";
        Out: OutStream;
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        S.ReadText(T);
        Rec2.Get(1);
        Rec2.Data.CreateOutStream(Out);
        Out.WriteText('hello');
        Rec2.Modify();
        Rec.CalcFields(Data);
        S.ReadText(T);
        Show(T);
    end;

    // --- neighbors: the answer of main stays

    [Test]
    procedure Assign_SourceNotLoaded()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        Other.Get(2);
        Rec.Data := Other.Data;
        S.ReadText(T);
        Show(T);
    end;

    [Test]
    procedure Assign_FromAnotherFieldOfTheSameRecord()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        Out: OutStream;
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        Rec.Data2.CreateOutStream(Out);
        Out.WriteText('hello');
        Rec.Data := Rec.Data2;
        S.ReadText(T);
        Show(T);
    end;

    [Test]
    procedure FieldRefValue_Assign()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        RecRef: RecordRef;
        FldRef: FieldRef;
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        RecRef.GetTable(Rec);
        FldRef := RecRef.Field(2);
        FldRef.Value := Other.Data;
        S.ReadText(T);
        Show(T);
    end;

    [Test]
    procedure RecordAssignment_WholeRecord()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        Rec := Other;
        S.ReadText(T);
        Show(T);
    end;

    [Test]
    procedure RecordFromVariant()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        V: Variant;
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        V := Other;
        Rec := V;
        S.ReadText(T);
        Show(T);
    end;

    [Test]
    procedure TransferFields_ReaderKeepsOldContent()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        Rec.TransferFields(Other, false);
        S.ReadText(T);
        Expect('abcdef', T);
    end;

    [Test]
    procedure Get_ReaderKeepsOldContent()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        Rec.Get(2);
        S.ReadText(T);
        Expect('abcdef', T);
    end;

    [Test]
    procedure AfterDelete_ReaderRead()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdef');
        Rec.Delete();
        Rec.Data := Other.Data;
        S.ReadText(T);
        Show(T);
    end;

    local procedure ClearIt(var TB: Codeunit "Temp Blob")
    begin
        Clear(TB);
    end;

    [Test]
    procedure TempBlob_Clear_ThroughVarParameter()
    var
        TB: Codeunit "Temp Blob";
        Out: OutStream;
        S: InStream;
        T: Text;
    begin
        TB.CreateOutStream(Out);
        Out.WriteText('abcdef');
        TB.CreateInStream(S);
        ClearIt(TB);
        S.ReadText(T);
        Show(T);
    end;

    [Test]
    procedure TempBlob_Clear_WithAnAlias()
    var
        TB: Codeunit "Temp Blob";
        Alias: Codeunit "Temp Blob";
        Out: OutStream;
        S: InStream;
        T: Text;
    begin
        TB.CreateOutStream(Out);
        Out.WriteText('abcdef');
        TB.CreateInStream(S);
        Alias := TB;
        Clear(TB);
        S.ReadText(T);
        Show(T);
    end;
}
