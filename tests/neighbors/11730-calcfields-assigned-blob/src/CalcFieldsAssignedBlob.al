// CalcFields of a Blob field that holds a value nothing saved (al-runner issue 11730). The tests whose result is pinned by
// corpus:"LT BACF Matrix" or corpus:"LT BACF Neighbors" have a line in differences.tsv. Every other test holds a shape no
// corpus cell measures: it ends in an error with the value, so a change of the value shows, and nothing says it is right.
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

    trigger OnModify()
    begin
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
    end;

    // CalcFields of another Blob between.
    [Test]
    procedure Ins_Calc_OtherCalcFieldsBetween()
    var
        Row: Record "NCB Row";
        Src: Record "NCB Row";
    begin
        Reset();
        Row.Key1 := 1;
        Row.Insert();
        PrepStored(Src);
        Row.Content := Src.Content;
        Row.CalcFields(Other);
        Row.CalcFields(Content);
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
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
        Report(Row);
    end;

    local procedure Reset()
    var
        Row: Record "NCB Row";
    begin
        Row.DeleteAll();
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
