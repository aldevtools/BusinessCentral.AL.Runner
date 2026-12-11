// Neighbors of the replace of a Blob under a stream (al-runner issue 10529, review round 1): a record that holds the same buffer,
// an OutStream made before the replace, a consumer other than ReadText, a reader in a codeunit variable. Each test asserts what
// BC measured (corpus PR 2077, InStreamBeforeBlobWriteCells.al): on main the served ones fail, the neighbors pass on both.
codeunit 50103 "N LV Holders"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GRec: Record "N LV Rec";
        GOther: Record "N LV Rec";
        GS: InStream;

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

    local procedure Prepare(var Rec: Record "N LV Rec"; var Other: Record "N LV Rec"; var S: InStream)
    begin
        Rec.DeleteAll();
        Fill(Rec, 1, 'abcdef');
        Fill(Other, 2, 'hello');
        Other.CalcFields(Data);
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(S);
    end;

    local procedure ByValue(R: Record "N LV Rec"; Other: Record "N LV Rec")
    begin
        R.Data := Other.Data;
    end;

    local procedure ByVar(var R: Record "N LV Rec"; Other: Record "N LV Rec")
    begin
        R.Data := Other.Data;
    end;

    // --- neighbors: a record that holds the same buffer is no holder of the stream (Cells.al:227-357)

    [Test]
    procedure ByValueParameter_CallersEarlierReader()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S);
        ByValue(Rec, Other);
        S.ReadText(T);
        Expect('abcdef', T);
    end;

    [Test]
    procedure ByValueParameter_CallersNewReader()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        S2: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S);
        ByValue(Rec, Other);
        Rec.Data.CreateInStream(S2);
        S2.ReadText(T);
        Expect('abcdef', T);
    end;

    [Test]
    procedure RecordCopy_OriginalsReader()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        Dup: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S);
        Dup := Rec;
        Dup.Data := Other.Data;
        S.ReadText(T);
        Expect('abcdef', T);
    end;

    [Test]
    procedure TemporaryCopy_OriginalsReader()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        TDup: Record "N LV Rec" temporary;
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S);
        TDup.Copy(Rec);
        TDup.Data := Other.Data;
        S.ReadText(T);
        Expect('abcdef', T);
    end;

    // --- served: the record itself is assigned (Cells.al:246)

    [Test]
    procedure VarParameter_Reader()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S);
        ByVar(Rec, Other);
        S.ReadText(T);
        Expect('hello', T);
    end;

    // --- served: an OutStream made before the replace writes into the new content at its own position (Cells.al:495, :534, :604)

    [Test]
    procedure OutStreamBefore_Assign()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        Out: OutStream;
        S: InStream;
        T: Text;
    begin
        Rec.DeleteAll();
        Fill(Rec, 1, 'abcdef');
        Fill(Other, 2, 'hello');
        Other.CalcFields(Data);
        Rec.CalcFields(Data);
        Rec.Data.CreateOutStream(Out);
        Rec.Data.CreateInStream(S);
        Rec.Data := Other.Data;
        Out.WriteText('XY');
        S.ReadText(T);
        Expect('XYllo', T);
    end;

    [Test]
    procedure OutStreamBefore_FromFieldRef()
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
        Out.WriteText('XY');
        S.ReadText(T);
        Expect('hellofXY', T);
    end;

    [Test]
    procedure OutStreamBefore_ClearThenWrite()
    var
        TB: Codeunit "Temp Blob";
        Out: OutStream;
        Out2: OutStream;
        S: InStream;
        T: Text;
    begin
        TB.CreateOutStream(Out);
        Out.WriteText('abcdef');
        Clear(TB);
        TB.CreateOutStream(Out2);
        Out2.WriteText('hello');
        Out.WriteText('XY');
        TB.CreateInStream(S);
        S.ReadText(T);
        Expect('hello', T);
    end;

    // --- served: the earlier reader reads the new content in a consumer too (Cells.al:2426)

    [Test]
    procedure XmlDocumentReadFrom_EarlierReader()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        Doc: XmlDocument;
        Root: XmlElement;
        S: InStream;
    begin
        Rec.DeleteAll();
        Fill(Rec, 1, '<a/>');
        Fill(Other, 2, '<b/>');
        Other.CalcFields(Data);
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(S);
        Rec.Data := Other.Data;
        XmlDocument.ReadFrom(S, Doc);
        Doc.GetRoot(Root);
        Expect('b', Root.Name());
    end;

    // --- served: a reader in a codeunit variable follows in a later call (Cells.al:2612)

    local procedure Make()
    begin
        GRec.DeleteAll();
        GOther.DeleteAll();
        Fill(GRec, 1, 'abcdef');
        Fill(GOther, 2, 'hello');
        GOther.CalcFields(GOther.Data);
        GRec.CalcFields(GRec.Data);
        GRec.Data.CreateInStream(GS);
    end;

    local procedure Replace()
    begin
        GRec.Data := GOther.Data;
    end;

    [Test]
    procedure GlobalReader_AcrossProcedures()
    var
        T: Text;
    begin
        Make();
        Replace();
        GS.ReadText(T);
        Expect('hello', T);
    end;

    // --- served: Position of a reader that stands past the new end answers (Cells.al:865)

    [Test]
    procedure PastEnd_Position()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S);
        S.ReadText(T);
        Rec.Data := Other.Data;
        Expect('7', Format(S.Position()));
        Expect('5', Format(S.Length()));
    end;
}
