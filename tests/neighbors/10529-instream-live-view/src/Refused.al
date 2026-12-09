// The reads past the end of the new content: BC returns bytes of freed memory, the runner refuses (assumption instream-live-view).
// Own codeunit: a refused test marks the tests that run after it in the same codeunit.
codeunit 50102 "N LV Refused"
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
}

// A consumer that reads the rest of the stream refuses like ReadText. One codeunit each: a refused test marks the tests after it.
codeunit 50104 "N LV Refused Xml"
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

    [Test]
    procedure XmlDocumentReadFrom_ReaderReadToEnd_ThenShorterContent()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        Doc: XmlDocument;
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, '<abcdefghijkl/>');
        S.ReadText(T);
        Rec.Data := Other.Data;
        if XmlDocument.ReadFrom(S, Doc) then
            Show('read');
        Show('not read');
    end;
}

// A consumer that reads the rest of the stream refuses like ReadText. One codeunit each: a refused test marks the tests after it.
codeunit 50105 "N LV Refused Media"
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

    [Test]
    procedure MediaImportStream_ReaderReadToEnd_ThenShorterContent()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, 'abcdefghijkl');
        S.ReadText(T);
        Rec.Data := Other.Data;
        Other.Pic.ImportStream(S, 'n');
        Show('imported');
    end;
}

// A consumer that reads the rest of the stream refuses like ReadText. One codeunit each: a refused test marks the tests after it.
codeunit 50106 "N LV Refused Port"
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

    [Test]
    procedure XmlPortImport_ReaderReadToEnd_ThenShorterContent()
    var
        Rec: Record "N LV Rec";
        Other: Record "N LV Rec";
        S: InStream;
        T: Text;
    begin
        Prepare(Rec, Other, S, '<Root>abcdefghijkl</Root>');
        S.ReadText(T);
        Rec.Data := Other.Data;
        Xmlport.Import(50103, S);
        Show('imported');
    end;
}

xmlport 50103 "N LV Port"
{
    Format = Xml;
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            textelement(Inner) { MinOccurs = Zero; }
        }
    }
}
