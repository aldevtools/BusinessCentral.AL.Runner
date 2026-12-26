// A temporary copy of Key rows: the values that rest on the entry keep their mark under every key and by every reader that
// decides on them (a filter, an order, a link), and lose it where AL writes them. KP B: the primary key does not say
// Clustered = true, the second key does.
codeunit 50107 "KP Temporary Copies"
{
    Subtype = Test;

    var
        Assert: Codeunit "KP Assert";

    local procedure CopyRows(var TempKey: Record "Key" temporary; TableNo: Integer)
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, TableNo);
        KeyRow.SetFilter("No.", '..3');
        KeyRow.FindSet();
        repeat
            TempKey := KeyRow;
            TempKey.Insert();
        until KeyRow.Next() = 0;
    end;

    [Test]
    procedure Filter_Clustered()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.SetRange(Clustered, true);
        Assert.AreEqual(1, TempKey.Count(), 'rows');
    end;

    [Test]
    procedure Filter_CopiedFromAnotherRecord()
    var
        KeyRow: Record "Key";
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        KeyRow.SetRange("No.", 1);
        KeyRow.SetRange(Clustered, true);
        TempKey.CopyFilters(KeyRow);
        Assert.AreEqual(true, TempKey.IsEmpty(), 'IsEmpty');
    end;

    [Test]
    procedure Filter_OfASharedTable()
    var
        TempKey: Record "Key" temporary;
        Shared: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        Shared.Copy(TempKey, true);
        Shared.SetRange(Clustered, true);
        Assert.AreEqual(1, Shared.Count(), 'rows');
    end;

    [Test]
    procedure Filter_SumIndexFields()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP Sum");
        TempKey.SetRange(SumIndexFields, 'Amt');
        Assert.AreEqual(1, TempKey.Count(), 'rows');
    end;

    // Another filter leaves every copied row out, so no answer rests on Clustered.
    [Test]
    procedure Filter_OnARealColumnToo()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.SetRange("No.", 7);
        TempKey.SetRange(Clustered, true);
        Assert.AreEqual(true, TempKey.IsEmpty(), 'IsEmpty');
    end;

    [Test]
    procedure RecordRef_FilterOnSqlIndex()
    var
        TempKey: Record "Key" temporary;
        Ref: RecordRef;
    begin
        CopyRows(TempKey, Database::"KP Spell");
        Ref.GetTable(TempKey);
        Ref.Field(6).SetRange('City,Name');
        Assert.AreEqual(1, Ref.Count(), 'rows');
    end;

    [Test]
    procedure RecordRef_FilterOnMaintainSqlIndex()
    var
        TempKey: Record "Key" temporary;
        Ref: RecordRef;
    begin
        CopyRows(TempKey, Database::"KP Spell");
        Ref.GetTable(TempKey);
        Ref.Field(8).SetRange(false);
        Assert.AreEqual(true, Ref.IsEmpty(), 'IsEmpty');
    end;

    [Test]
    procedure RecordRef_FilterOnClustered()
    var
        TempKey: Record "Key" temporary;
        Ref: RecordRef;
    begin
        CopyRows(TempKey, Database::"KP B");
        Ref.GetTable(TempKey);
        Ref.Field(10).SetRange(true);
        Assert.AreEqual(1, Ref.Count(), 'rows');
    end;

    [Test]
    procedure Find_SortedByClustered()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.SetCurrentKey(Clustered);
        TempKey.FindFirst();
        Assert.AreEqual(1, TempKey."No.", 'the first key that is not clustered');
    end;

    [Test]
    procedure DeleteAll_WithAFilterOnClustered()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.SetRange(Clustered, true);
        TempKey.DeleteAll();
        TempKey.Reset();
        Assert.AreEqual(2, TempKey.Count(), 'rows left');
    end;

    [Test]
    procedure ModifyAll_WithAFilterOnClustered()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.SetRange(Clustered, true);
        TempKey.ModifyAll(ObsoleteReason, 'x');
        TempKey.Reset();
        TempKey.SetRange(ObsoleteReason, 'x');
        Assert.AreEqual(1, TempKey.Count(), 'rows changed');
    end;

    // The value is AL's after the ModifyAll: no mark.
    [Test]
    procedure ModifyAll_OfClustered()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.ModifyAll(Clustered, true);
        TempKey.FindFirst();
        Assert.AreEqual(true, TempKey.Clustered, 'Clustered');
    end;

    [Test]
    procedure Insert_UnderAnotherNumber()
    var
        KeyRow: Record "Key";
        TempKey: Record "Key" temporary;
    begin
        KeyRow.Get(Database::"KP B", 1);
        TempKey := KeyRow;
        TempKey."No." := 99;
        TempKey.Insert();
        TempKey.FindFirst();
        Assert.AreEqual(false, TempKey.Clustered, 'Clustered');
    end;

    [Test]
    procedure Rename_ToAnotherNumber()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.Get(Database::"KP B", 1);
        TempKey.Rename(Database::"KP B", 99);
        TempKey.SetRange("No.", 99);
        TempKey.FindFirst();
        Assert.AreEqual(false, TempKey.Clustered, 'Clustered');
    end;

    [Test]
    procedure Modify_OfAnotherColumn()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.Get(Database::"KP B", 1);
        TempKey.Enabled := false;
        TempKey.Modify();
        TempKey.Get(Database::"KP B", 1);
        Assert.AreEqual(false, TempKey.Clustered, 'Clustered');
    end;

    // The row AL inserts under the key of a deleted copy has AL's values: no mark.
    [Test]
    procedure Delete_ThenInsertByAL()
    var
        TempKey: Record "Key" temporary;
    begin
        CopyRows(TempKey, Database::"KP B");
        TempKey.Get(Database::"KP B", 1);
        TempKey.Delete();
        Clear(TempKey);
        TempKey.TableNo := Database::"KP B";
        TempKey."No." := 1;
        TempKey.Insert();
        TempKey.SetRange("No.", 1);
        TempKey.SetRange(Clustered, false);
        TempKey.FindFirst();
        Assert.AreEqual(false, TempKey.Clustered, 'Clustered');
    end;

    [Test]
    procedure Page_OverATemporaryCopy()
    var
        Keys: TestPage "KP Temporary Keys";
    begin
        Keys.OpenView();
        Keys.First();
        Assert.AreEqual(false, Keys.IsClustered.AsBoolean(), 'control over Clustered');
        Keys.Close();
    end;

    // The link takes the Key column out of the row's buffer; no column and no AL code of this report reads it.
    [Test]
    procedure Report_LinkFromAKeyListWithAComma()
    var
        KeyRow: Record "Key";
        Linked: Record "KP Linked";
        Buffer: Record "KP Blob" temporary;
        Ref: RecordRef;
        Out: OutStream;
        InS: InStream;
        All: Text;
    begin
        Linked.Name := '"Amount, LCY"';
        Linked.Insert();
        KeyRow.SetRange(TableNo, Database::"KP Spell");
        KeyRow.SetRange("No.", 3);
        Ref.GetTable(KeyRow);
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"KP Key List Link", '', ReportFormat::Xml, Out, Ref);
        Buffer.Data.CreateInStream(InS);
        InS.Read(All);
        if StrPos(All, 'Amount, LCY') = 0 then
            Error('the value is not in the output');
    end;

    [Test]
    procedure List_SumIndexFieldsInAnotherCase()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP Sum", 2);
        Assert.AreEqual('Amt', KeyRow.SumIndexFields, 'SumIndexFields');
    end;

    [Test]
    procedure List_SumIndexFieldsInTheDeclaredSpelling()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP Sum", 3);
        Assert.AreEqual('Amt,Qty', KeyRow.SumIndexFields, 'SumIndexFields');
    end;

    [Test]
    procedure List_SumIndexFieldsWithAQuote()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP Sum", 4);
        Assert.AreEqual('Say "Hi"', KeyRow.SumIndexFields, 'SumIndexFields');
    end;

    [Test]
    procedure List_KeyWithAQuote()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP Sum", 5);
        Assert.AreEqual('Say "Hi"', KeyRow."Key", 'Key');
    end;
}

table 50138 "KP Sum"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
        field(3; Amt; Decimal) { }
        field(4; Qty; Decimal) { }
        field(5; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; Id) { }
        key(K2; Name) { SumIndexFields = AMT; }
        key(K3; Name, Id) { SumIndexFields = Amt, Qty; }
        key(K4; Id, Name) { SumIndexFields = "Say ""Hi"""; }
        key(K5; "Say ""Hi""") { }
    }
}

page 50101 "KP Temporary Keys"
{
    PageType = List;
    SourceTable = "Key";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(IsClustered; Rec.Clustered) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP B", 1);
        Rec := KeyRow;
        Rec."No." := 99;
        Rec.Insert();
    end;
}

report 50102 "KP Key List Link"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(KeyRow; "Key")
        {
            column(TableNo; TableNo) { }

            dataitem(Linked; "KP Linked")
            {
                DataItemLink = Name = field("Key");

                column(Name; Name) { }
            }
        }
    }
}
