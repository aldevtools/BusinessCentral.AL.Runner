// CalcFields of a Blob field that holds a value nothing saved (al-runner issue 11730). Every test expects the
// value BC 28.5 gave for it. The cells of the corpus probe are in UnsavedBlobCells.al; the tests here hold other shapes around
// them. A test that fails on main and on the head names a shape the change leaves as it is.
table 50100 "NCB Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Key1; Integer) { }
        field(2; Content; Blob) { }
        field(3; Info; Text[30])
        {
            trigger OnValidate()
            begin
                if Info = 'run' then
                    if not Codeunit.Run(Codeunit::"NCB Fails", Rec) then;
                if Info in ['go', 'run'] then
                    AssignAndCalc();
            end;
        }
        field(4; Other; Blob) { }
        field(5; Plain; Blob) { Compressed = false; }
    }
    keys { key(PK; Key1) { Clustered = true; } }

    trigger OnInsert()
    begin
        if Info = 'err' then
            Error('fails');
    end;

    trigger OnModify()
    begin
        if Info = 'err' then
            Error('fails');
        if Info = 'go' then
            AssignAndCalc();
    end;

    trigger OnDelete()
    begin
        if Info = 'go' then
            AssignAndCalc();
    end;

    // Assigns 'hello' of a stored row, then CalcFields. OnValidate is on Info.
    procedure AssignAndCalc()
    var
        Src: Record "NCB Row";
        OutS: OutStream;
    begin
        Src.Key1 := 2;
        Src.Content.CreateOutStream(OutS);
        OutS.WriteText('hello');
        Src.Insert();
        Clear(Src);
        Src.Get(2);
        Src.CalcFields(Content);
        Rec.Content := Src.Content;
        Rec.CalcFields(Content);
    end;
}

tableextension 50102 "NCB Row Ext" extends "NCB Row"
{
    fields
    {
        field(50102; Added; Blob) { DataClassification = SystemMetadata; }
    }
}

page 50103 "NCB Card"
{
    PageType = Card;
    SourceTable = "NCB Row";

    layout
    {
        area(Content)
        {
            field(Key1; Rec.Key1) { }
            field(Info; Rec.Info)
            {
                trigger OnValidate()
                begin
                    if Rec.Info = 'page' then
                        Rec.AssignAndCalc();
                end;
            }
        }
    }
}

codeunit 50104 "NCB Fails"
{
    TableNo = "NCB Row";

    trigger OnRun()
    begin
        Error('fails');
    end;
}

codeunit 50106 "NCB Works"
{
    TableNo = "NCB Row";

    trigger OnRun()
    begin
        Rec.Info := 'run';
    end;
}

codeunit 50101 "NCB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ins_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Dirty_TempRow()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        W(Row, 'dirty');
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure GetEmpty_TempRow()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure GetEmpty_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure NotInserted_TempRow()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    [Test]
    procedure NotInserted_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    [Test]
    procedure GetEmpty_StreamWrite()
    var
        Row: Record "NCB Row";
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Ins_Variant()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
        V: Variant;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepTemp(Tmp);
        V := Tmp.Content;
        Row.Content := V;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Ins_FieldRefSource()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
        RR: RecordRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepTemp(Tmp);
        RR.GetTable(Tmp);
        Row.Content := RR.Field(2).Value;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Ins_ThenWrite()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        W(Row, 'zz');
        Row.CalcFields(Content);
        Expect(Row, 'zzllo');
    end;

    [Test]
    procedure Old_OtherClears()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Store(1, 'old');
        Row.Get(1);
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Change('');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The FieldRef.Value of a RecordRef that read the row.
    [Test]
    procedure RecordRefGet_ValueSet()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
    begin
        Reset();
        Store(1, '');
        PrepTemp(Tmp);
        RR.Open(Database::"NCB Row");
        Row.Key1 := 1;
        RR.Get(Row.RecordId);
        FR := RR.Field(2);
        FR.Value := Tmp.Content;
        FR.CalcField();
        RR.SetTable(Row);
        Expect(Row, 'hello');
    end;

    // HasValue and an InStream between: every cell reads HasValue between.
    [Test]
    procedure Ins_Calc_ReadBetween()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
        T: Text;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        T := Read(Row);
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Ins_Calc_OtherModifiesField()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        ChangeInfo();
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // CalcFields of the same variable in a procedure.
    [Test]
    procedure Ins_Calc_ByVarParameter()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        CalcByVar(Row);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Ins_Calc_TryFunction()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        if TryCalc(Row) then;
        Expect(Row, 'hello');
    end;

    // The used result of CalcFields.
    [Test]
    procedure Ins_Calc_ResultUsed()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        if not Row.CalcFields(Content) then Error('false');
        Expect(Row, 'hello');
    end;

    // CalcFields of the assigned Blob and another one.
    [Test]
    procedure Ins_Calc_TwoFields()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
        Other: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content, Other);
        Expect(Row, 'hello');
    end;

    // Another Blob field of the source.
    [Test]
    procedure Ins_Calc_OtherSourceField()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
        Other: Record "NCB Row";
        OutS: OutStream;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Src.Key1 := 2;
        Src.Other.CreateOutStream(OutS);
        OutS.WriteText('hello');
        Src.Insert();
        Clear(Src);
        Src.Get(2);
        Src.CalcFields(Other);
        Row.Content := Src.Other;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The variable used for a second row.
    [Test]
    procedure Loop_Insert_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Row.Modify();
        Clear(Src);
        Row.Init();
        Row.Key1 := 3;
        Row.Insert();
        Src.Get(2);
        Src.CalcFields(Content);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The row holds content: unchanged.
    [Test]
    procedure Old_TempRow_ReadsRow()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Store(1, 'old');
        Row.Get(1);
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, 'old');
    end;

    [Test]
    procedure Old_Calc_ReadsRow()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Store(1, 'old');
        Row.Get(1);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'old');
    end;

    [Test]
    procedure OldCalc_TempRow_ReadsRow()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Store(1, 'old');
        Row.Get(1);
        Row.CalcFields(Content);
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, 'old');
    end;

    [Test]
    procedure Ins_TempRow_OtherWritesBlob_ReadsRow()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Change('other');
        Row.CalcFields(Content);
        Expect(Row, 'other');
    end;

    // A filter on the target.
    [Test]
    procedure NotInserted_Filtered()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.SetRange(Info, 'x');
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // The target row read by FindFirst.
    [Test]
    procedure FindEmpty_TempRow()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Store(1, '');
        Row.FindFirst();
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The target loaded by CalcFields before.
    [Test]
    procedure GetEmptyCalc_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        Row.CalcFields(Content);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The target modified after its Insert.
    [Test]
    procedure InsModify_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Info := 'x';
        Row.Modify();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Modify between saves the value.
    [Test]
    procedure Ins_Calc_ModifyBetween_ReadsSavedBlob()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Modify();
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another field written between.
    [Test]
    procedure Ins_Calc_FieldWriteBetween()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Info := 'x';
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The key of another stored row with an empty Blob.
    [Test]
    procedure Ins_Calc_KeyChangedToEmptyRow()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Store(9, '');
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Key1 := 9;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The key of another stored row with content.
    [Test]
    procedure Ins_Calc_KeyChangedToOldRow()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Store(9, 'nine');
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Key1 := 9;
        Row.CalcFields(Content);
        Expect(Row, 'nine');
    end;

    // CalcFields of another Blob between.
    [Test]
    procedure Ins_Calc_OtherCalcFieldsBetween()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
        Other: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Other);
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Ins_Calc_SetRangeBetween()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.SetRange(Info, 'x');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Two WriteText after the assignment.
    [Test]
    procedure Ins_Calc_TwoWritesAfter()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
        OutS: OutStream;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Content.CreateOutStream(OutS);
        OutS.WriteText('z');
        OutS.WriteText('y');
        Row.CalcFields(Content);
        Expect(Row, 'zyllo');
    end;

    // The record copied after the assignment.
    [Test]
    procedure Ins_Calc_RecordCopied()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
        Other: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Other := Row;
        Other.CalcFields(Content);
        Row := Other;
        Expect(Row, 'hello');
    end;

    // A Variant copy of a stored source.
    [Test]
    procedure Ins_CalcVariant()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
        V: Variant;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        V := Src.Content;
        Row.Content := V;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Clear of the Blob after the assignment.
    [Test]
    procedure Ins_Cleared()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Clear(Row.Content);
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    [Test]
    procedure Ins_TransferFields_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.TransferFields(Src, false);
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Ins_Validate_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Validate(Content, Src.Content);
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The FieldRef.Value of a RecordRef that GetTable filled.
    [Test]
    procedure GetTable_ValueSet()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepTemp(Tmp);
        RR.GetTable(Row);
        FR := RR.Field(2);
        FR.Value := Tmp.Content;
        FR.CalcField();
        RR.SetTable(Row);
        Expect(Row, 'hello');
    end;

    // Two WriteText into the unread Blob.
    [Test]
    procedure GetEmpty_TwoWrites()
    var
        Row: Record "NCB Row";
        OutS: OutStream;
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        Row.Content.CreateOutStream(OutS);
        OutS.WriteText('hel');
        OutS.WriteText('lo');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // One WriteText over unread content.
    [Test]
    procedure GetOld_StreamWrite()
    var
        Row: Record "NCB Row";
    begin
        Reset();
        Store(1, 'old');
        Row.Get(1);
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, 'old');
    end;

    // The row read by FindFirst.
    [Test]
    procedure FindEmpty_StreamWrite()
    var
        Row: Record "NCB Row";
    begin
        Reset();
        Store(1, '');
        Row.FindFirst();
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A committed row.
    [Test]
    procedure GetEmpty_Committed_TempRow()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Store(1, '');
        Commit();
        Row.Get(1);
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The target renamed after its Insert.
    [Test]
    procedure InsRename_Calc()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Rename(8);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write, then another variable changes the row.
    [Test]
    procedure GetEmpty_StreamWrite_OtherModifiesField()
    var
        Row: Record "NCB Row";
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        W(Row, 'hello');
        ChangeInfo();
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A source field with Compressed = false.
    [Test]
    procedure GetEmpty_UncompressedSource()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
        OutS: OutStream;
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        Tmp.Key1 := 2;
        Tmp.Plain.CreateOutStream(OutS);
        OutS.WriteText('hello');
        Tmp.Insert();
        Row.Content := Tmp.Plain;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A source field of a table extension.
    [Test]
    procedure GetEmpty_ExtensionSource()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
        OutS: OutStream;
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        Tmp.Key1 := 2;
        Tmp.Added.CreateOutStream(OutS);
        OutS.WriteText('hello');
        Tmp.Insert();
        Row.Content := Tmp.Added;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The same through a Variant.
    [Test]
    procedure GetEmpty_ExtensionSource_Variant()
    var
        Row: Record "NCB Row";
        Tmp: Record "NCB Row" temporary;
        V: Variant;
        OutS: OutStream;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Tmp.Key1 := 2;
        Tmp.Added.CreateOutStream(OutS);
        OutS.WriteText('hello');
        Tmp.Insert();
        V := Tmp.Added;
        Row.Content := V;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // In the OnValidate trigger of the record.
    [Test]
    procedure OnValidate_Calc()
    var
        Row: Record "NCB Row";
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        Row.Validate(Info, 'go');
        Expect(Row, 'hello');
    end;

    // In the OnModify trigger of the record.
    [Test]
    procedure OnModify_Calc()
    var
        Row: Record "NCB Row";
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        Row.Info := 'go';
        Row.Modify(true);
        Expect(Row, 'hello');
    end;

    // In the OnDelete trigger of the record.
    [Test]
    procedure OnDelete_Calc()
    var
        Row: Record "NCB Row";
    begin
        Reset();
        Store(1, '');
        Row.Get(1);
        Row.Info := 'go';
        Row.Delete(true);
        Expect(Row, 'hello');
    end;

    // The Rec of a page, a new row.
    [Test]
    procedure PageNewRow_Calc()
    var
        Row: Record "NCB Row";
        Card: TestPage "NCB Card";
    begin
        Reset();
        Card.OpenNew();
        Card.Key1.SetValue(1);
        Card.Info.SetValue('page');
        Card.Close();
        Row.Get(1);
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Ins_Calc_CommitBetween()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Commit();
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Temp_TempRow()
    var
        Row: Record "NCB Row" temporary;
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Temp_TempWritten()
    var
        Row: Record "NCB Row" temporary;
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Tmp.Key1 := 2;
        W(Tmp, 'hello');
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // In OnValidate after a failed Codeunit.Run of the record.
    [Test]
    procedure Temp_OnValidate_FailedRun_Calc()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        Row.Validate(Info, 'run');
        Expect(Row, '');
    end;

    // Another variable of the same temporary table empties the Blob of the row.
    [Test]
    procedure Temp_OtherClears()
    var
        Row: Record "NCB Row" temporary;
        Tmp: Record "NCB Row" temporary;
        Shared: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Shared.Copy(Row, true);
        Shared.Get(1);
        Clear(Shared.Content);
        Shared.Modify();
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Another variable of the same temporary table saves the row.
    [Test]
    procedure Temp_OtherSaves()
    var
        Row: Record "NCB Row" temporary;
        Tmp: Record "NCB Row" temporary;
        Shared: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Shared.Copy(Row, true);
        Shared.Get(1);
        Shared.Info := 'x';
        Shared.Modify();
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Temp_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    [Test]
    procedure Temp_Written()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Src.Key1 := 2;
        W(Src, 'hello');
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The temporary row holds content: unchanged.
    [Test]
    procedure TempOld_Calc_ReadsRow()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        W(Row, 'old');
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'old');
    end;

    // Another temporary row with an empty Blob.
    [Test]
    procedure Temp_KeyChanged()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 9;
        Row.Insert();
        Clear(Row);
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Key1 := 9;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // The temporary row read by Get.
    [Test]
    procedure TempGet_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Get(1);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Loaded by CalcFields before.
    [Test]
    procedure TempCalcFields_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.CalcFields(Content);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A temporary record that holds no row.
    [Test]
    procedure TempNotInserted_TempRow()
    var
        Row: Record "NCB Row" temporary;
        Tmp: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        PrepTemp(Tmp);
        Row.Content := Tmp.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A failed Codeunit.Run of the record before the assignment.
    [Test]
    procedure Temp_FailedRun_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        if not Codeunit.Run(Codeunit::"NCB Fails", Row) then;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // The failed Codeunit.Run after the assignment.
    [Test]
    procedure Temp_Calc_FailedRunBetween()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Commit();
        if not Codeunit.Run(Codeunit::"NCB Fails", Row) then;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write after a failed Codeunit.Run of the record.
    [Test]
    procedure Temp_FailedRun_Write()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        if not Codeunit.Run(Codeunit::"NCB Fails", Row) then;
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A stream write before it.
    [Test]
    procedure Temp_Write_FailedRunBetween()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        W(Row, 'hello');
        if not Codeunit.Run(Codeunit::"NCB Fails", Row) then;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // In OnValidate.
    [Test]
    procedure Temp_OnValidate_Calc()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Validate(Info, 'go');
        Expect(Row, 'hello');
    end;

    // A Validate of another field before.
    [Test]
    procedure Temp_ValidateInfo_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Validate(Info, 'i');
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A Validate of another field between.
    [Test]
    procedure Temp_Calc_ValidateInfoBetween()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Validate(Info, 'i');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // In OnModify.
    [Test]
    procedure Temp_OnModify_Calc()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Info := 'go';
        Row.Modify(true);
        Expect(Row, 'hello');
    end;

    // In OnDelete.
    [Test]
    procedure Temp_OnDelete_Calc()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Info := 'go';
        Row.Delete(true);
        Expect(Row, 'hello');
    end;

    // A second Insert that fails, before.
    [Test]
    procedure Temp_FailedInsert_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        if Row.Insert() then;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A second Insert that fails, between.
    [Test]
    procedure Temp_Calc_FailedInsertBetween()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        if Row.Insert() then;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A Get that fails, before.
    [Test]
    procedure Temp_FailedGet_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        if Row.Get(5) then;
        Row.Key1 := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The target renamed after its Insert.
    [Test]
    procedure Temp_Rename_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Rename(8);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Modify between saves the value.
    [Test]
    procedure Temp_Calc_ModifyBetween()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Modify();
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A second assignment after a Modify.
    [Test]
    procedure Temp_Calc_Modify_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Modify();
        Clear(Src);
        Src.Key1 := 4;
        W(Src, 'four');
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Reset before.
    [Test]
    procedure Temp_Reset_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Reset();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Clear of the empty Blob before.
    [Test]
    procedure Temp_Clear_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Clear(Row.Content);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // CalcFields of another Blob before.
    [Test]
    procedure Temp_CalcFieldsOther_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        Other: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.CalcFields(Other);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write before the assignment.
    [Test]
    procedure Temp_WriteBefore_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        W(Row, 'dirty');
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Deleted and inserted again.
    [Test]
    procedure Temp_DeletedAndInserted_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Delete();
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The row replaced by the record itself.
    [Test]
    procedure Temp_Calc_DeleteAllInsertBetween()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.DeleteAll();
        Row.Insert();
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // The record used for a second row.
    [Test]
    procedure Temp_TwoRows_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 2;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Row.Key1 := 1;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // The record used for a second row, the second row read.
    [Test]
    procedure Temp_TwoRows_Second_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 2;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The record used for a second row, the first row read at once.
    [Test]
    procedure Temp_TwoRows_First_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 2;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Key1 := 1;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Assigned under a key without a row, then the key of the row.
    [Test]
    procedure Temp_OneRow_OtherKey_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 2;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Key1 := 1;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // An assignment after a stream write and a Modify.
    [Test]
    procedure Temp_Write_Modify_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        W(Row, 'hello');
        Row.Modify();
        Src.Key1 := 4;
        W(Src, 'four');
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A Modify before the assignment.
    [Test]
    procedure Temp_Modify_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Modify();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A Modify before a stream write.
    [Test]
    procedure Temp_Modify_Write()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Modify();
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write after an assignment and a Modify.
    [Test]
    procedure Temp_Calc_Modify_Write()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Modify();
        W(Row, 'four');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write after a second Insert that fails.
    [Test]
    procedure Temp_FailedInsert_Write()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        if Row.Insert() then;
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Two assignments.
    [Test]
    procedure Temp_SecondAssign_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Clear(Src);
        Src.Key1 := 4;
        W(Src, 'four');
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'four');
    end;

    // A failed Codeunit.Run, then a second row.
    [Test]
    procedure Temp_FailedRun_InsertOther_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        if not Codeunit.Run(Codeunit::"NCB Fails", Row) then;
        Row.Key1 := 2;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A Modify that finds no row, before.
    [Test]
    procedure Temp_FailedModify_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 5;
        if Row.Modify() then;
        Row.Key1 := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A Delete that finds no row, before.
    [Test]
    procedure Temp_FailedDelete_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 5;
        if Row.Delete() then;
        Row.Key1 := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A successful Codeunit.Run of the record, before.
    [Test]
    procedure Temp_SuccessfulRun_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        if Codeunit.Run(Codeunit::"NCB Works", Row) then;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A Codeunit.Run that fails under asserterror, before.
    [Test]
    procedure Temp_AssertErrorRun_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        asserterror Codeunit.Run(Codeunit::"NCB Fails", Row);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A second Insert that fails under asserterror, before.
    [Test]
    procedure Temp_AssertErrorInsert_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        asserterror Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Another key and back, before.
    [Test]
    procedure Temp_KeyChanged_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 5;
        Row.Key1 := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Another key and back, before a stream write.
    [Test]
    procedure Temp_KeyChanged_Write()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 5;
        Row.Key1 := 1;
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // The same key assigned, before.
    [Test]
    procedure Temp_KeySame_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The same key validated, before.
    [Test]
    procedure Temp_KeyValidated_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Validate(Key1, 1);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another key validated and back, before.
    [Test]
    procedure Temp_KeyValidatedChanged_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Validate(Key1, 5);
        Row.Validate(Key1, 1);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Another key and back, between.
    [Test]
    procedure Temp_Calc_KeyChangedBetween()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Key1 := 5;
        Row.Key1 := 1;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another key and back between two assignments.
    [Test]
    procedure Temp_Calc_KeyChanged_Assign_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Key1 := 5;
        Row.Key1 := 1;
        Clear(Src);
        Src.Key1 := 4;
        W(Src, 'four');
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another key and back through a FieldRef, before.
    [Test]
    procedure Temp_KeyChangedByRef_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(1);
        FR.Value := 5;
        RR.SetTable(Row);
        Row.Key1 := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Another key and back in a procedure with a var parameter, before.
    [Test]
    procedure Temp_KeyChangedByVar_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        SetKey(Row.Key1, 5);
        SetKey(Row.Key1, 1);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Another key by += and back, before.
    [Test]
    procedure Temp_KeyIncremented_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 += 1;
        Row.Key1 -= 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Another field changed, before.
    [Test]
    procedure Temp_InfoChanged_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Info := 'x';
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another key and back, deleted and inserted again.
    [Test]
    procedure Temp_KeyChanged_Insert_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 5;
        Row.Key1 := 1;
        Row.Delete();
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another key and back, then Modify.
    [Test]
    procedure Temp_KeyChanged_Modify_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 5;
        Row.Key1 := 1;
        Row.Modify();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A failed Codeunit.Run, then Modify.
    [Test]
    procedure Temp_FailedRun_Modify_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        if not Codeunit.Run(Codeunit::"NCB Fails", Row) then;
        Row.Modify();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A failed Insert, then Modify.
    [Test]
    procedure Temp_FailedInsert_Modify_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        if Row.Insert() then;
        Row.Modify();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // The record assigned to another one and back, before.
    [Test]
    procedure Temp_ValueCopyBack_Calc()
    var
        Row: Record "NCB Row" temporary;
        Tmp: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Tmp := Row;
        Row := Tmp;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A failed Codeunit.Run, assigned, Modify, assigned.
    [Test]
    procedure Temp_FailedRun_Assign_Modify_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Commit();
        if not Codeunit.Run(Codeunit::"NCB Fails", Row) then;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Modify();
        Clear(Src);
        Src.Key1 := 4;
        W(Src, 'four');
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // RecordRef.GetTable and SetTable, before.
    [Test]
    procedure Temp_RefRoundTrip_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        RR: RecordRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        RR.GetTable(Row);
        RR.SetTable(Row);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // RecordRef.GetTable and SetTable, before a stream write.
    [Test]
    procedure Temp_RefRoundTrip_Write()
    var
        Row: Record "NCB Row" temporary;
        RR: RecordRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        RR.GetTable(Row);
        RR.SetTable(Row);
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // RecordRef.GetTable, before.
    [Test]
    procedure Temp_GetTable_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        RR: RecordRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        RR.GetTable(Row);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another key and back by a FieldRef, without SetTable, before.
    [Test]
    procedure Temp_KeyByFieldRef_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(1);
        FR.Value := 5;
        FR.Value := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another key by Evaluate and back, before.
    [Test]
    procedure Temp_KeyEvaluated_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Evaluate(Row.Key1, '5');
        Evaluate(Row.Key1, '1');
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Init, before.
    [Test]
    procedure Temp_Init_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Init();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Init, before a stream write.
    [Test]
    procedure Temp_InitWrite_Calc()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Init();
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A Rename to a taken key that fails under asserterror, before.
    [Test]
    procedure Temp_AssertErrorRename_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 2;
        Row.Insert();
        Commit();
        asserterror Row.Rename(1);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // Another key and back, then a failed Insert, then Delete and Insert.
    [Test]
    procedure Temp_KeyChanged_FailedInsertOther_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        if Row.Insert() then;
        Row.Delete();
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The key of another variable of the table changed, before.
    [Test]
    procedure Temp_KeyDifferentVariable_Calc()
    var
        Row: Record "NCB Row" temporary;
        Shared: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Shared.Copy(Row, true);
        Shared.Key1 := 5;
        Shared.Key1 := 1;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Another variable of the table assigned and read.
    [Test]
    procedure Temp_SharedCopy_Assign_Calc()
    var
        Row: Record "NCB Row" temporary;
        Shared: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Shared.Copy(Row, true);
        PrepStored(Src);
        Shared.Content := Src.Content;
        Shared.CalcFields(Content);
        Row := Shared;
        Expect(Row, '');
    end;

    // Another key by SetPosition and back, before.
    [Test]
    procedure Temp_SetPosition_Calc()
    var
        Row: Record "NCB Row" temporary;
        Shared: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        T: Text;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Shared.Key1 := 5;
        T := Row.GetPosition(false);
        Row.SetPosition(Shared.GetPosition(false));
        Row.SetPosition(T);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A second Insert whose OnInsert fails under asserterror, before.
    [Test]
    procedure Temp_OnInsertError_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Info := 'err';
        Commit();
        asserterror Row.Insert(true);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A Modify whose OnModify fails under asserterror, before.
    [Test]
    procedure Temp_OnModifyError_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Info := 'err';
        Commit();
        asserterror Row.Modify(true);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // Inserted through a RecordRef of the record, before.
    [Test]
    procedure Temp_InsertedByRef_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        RR: RecordRef;
    begin
        Reset();
        Row.Key1 := 1;
        RR.GetTable(Row);
        RR.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // A Modify of another value, before.
    [Test]
    procedure Temp_ModifiedInfo_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Info := 'x';
        Row.Modify();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // An empty Blob assigned, Modify, then assigned.
    [Test]
    procedure Temp_AssignedEmpty_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Clear(Src);
        Row.Content := Src.Content;
        Row.Modify();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // TransferFields after an assignment.
    [Test]
    procedure Temp_Transfer_AfterAssign_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        Other: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Clear(Other);
        Other := Src;
        Clear(Other.Content);
        W(Other, 'other');
        Row.TransferFields(Other);
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    // RecordRef.GetTable and SetTable, between.
    [Test]
    procedure Temp_RefRoundTripBetween_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        RR: RecordRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        RR.GetTable(Row);
        RR.SetTable(Row);
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write after an assignment and a failed Codeunit.Run.
    [Test]
    procedure Temp_FailedRunBetween_Write()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Commit();
        if not Codeunit.Run(Codeunit::"NCB Fails", Row) then;
        W(Row, 'four');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write after an assignment and another key and back.
    [Test]
    procedure Temp_KeyBetween_Write()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.Key1 := 5;
        Row.Key1 := 1;
        W(Row, 'four');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The record set into a stored record by RecordRef.GetTable and SetTable, before.
    [Test]
    procedure Temp_SetTableIntoStored_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        Other: Record "NCB Row";
        RR: RecordRef;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        RR.GetTable(Row);
        RR.SetTable(Other);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The record assigned to a stored record, before.
    [Test]
    procedure Temp_AssignedIntoStored_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        Other: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Other := Row;
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // The record copied into a stored record, before.
    [Test]
    procedure Temp_CopiedIntoStored_Calc()
    var
        Row: Record "NCB Row" temporary;
        Src: Record "NCB Row";
        Other: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Other.Copy(Row);
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write into the temporary row: unchanged.
    [Test]
    procedure Temp_StreamWrite()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write after a second row, the second row read.
    [Test]
    procedure Temp_TwoRows_Second_Write()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 2;
        Row.Insert();
        W(Row, 'hello');
        Row.CalcFields(Content);
        Expect(Row, 'hello');
    end;

    // A stream write after a second row, the first row read.
    [Test]
    procedure Temp_TwoRows_First_Write()
    var
        Row: Record "NCB Row" temporary;
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        Row.Key1 := 2;
        Row.Insert();
        W(Row, 'hello');
        Row.Key1 := 1;
        Row.CalcFields(Content);
        Expect(Row, '');
    end;

    local procedure Reset()
    var
        Row: Record "NCB Row";
    begin
        Row.DeleteAll();
    end;

    local procedure SetKey(var KeyField: Integer; Value: Integer)
    begin
        KeyField := Value;
    end;

    local procedure W(var Row: Record "NCB Row"; T: Text)
    var
        OutS: OutStream;
    begin
        Row.Content.CreateOutStream(OutS);
        OutS.WriteText(T);
    end;

    local procedure Read(var Row: Record "NCB Row") T: Text
    var
        InS: InStream;
    begin
        if not Row.Content.HasValue() then
            exit('');
        Row.Content.CreateInStream(InS);
        InS.ReadText(T);
    end;

    local procedure Expect(var Row: Record "NCB Row"; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Read(Row);
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Report(var Row: Record "NCB Row")
    begin
        Error('value <%1>', Read(Row));
    end;

    local procedure Store(NewKey: Integer; T: Text)
    var
        Row: Record "NCB Row";
    begin
        Row.Key1 := NewKey;
        if T <> '' then
            W(Row, T);
        Row.Insert();
    end;

    // A temporary record with 'hello', inserted.
    local procedure PrepTemp(var Tmp: Record "NCB Row" temporary)
    begin
        Tmp.Key1 := 2;
        W(Tmp, 'hello');
        Tmp.Insert();
    end;

    // A stored row with 'hello', read with Get and CalcFields.
    local procedure PrepStored(var Src: Record "NCB Row")
    begin
        Store(2, 'hello');
        Src.Get(2);
        Src.CalcFields(Content);
    end;

    // Another variable writes the Blob of row 1.
    local procedure Change(T: Text)
    var
        Row: Record "NCB Row";
    begin
        Row.Get(1);
        Clear(Row.Content);
        if T <> '' then
            W(Row, T);
        Row.Modify();
    end;

    // Another variable writes another field of row 1.
    local procedure ChangeInfo()
    var
        Row: Record "NCB Row";
    begin
        Row.Get(1);
        Row.Info := 'other';
        Row.Modify();
    end;

    local procedure CalcByVar(var Row: Record "NCB Row")
    begin
        Row.CalcFields(Content);
    end;

    [TryFunction]
    local procedure TryCalc(var Row: Record "NCB Row")
    begin
        Row.CalcFields(Content);
    end;
}
