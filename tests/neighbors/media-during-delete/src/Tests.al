// Each test ends with Error so that the table shows what main and head each saw.
codeunit 97105 "NB MDD Tests"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB MDD Seen";

    local procedure Stream(var InS: InStream; var Temp: Record "NB MDD Blob" temporary; Value: Text)
    var
        OutS: OutStream;
    begin
        Temp.Data.CreateOutStream(OutS);
        OutS.WriteText(Value);
        Temp.Data.CreateInStream(InS);
    end;

    local procedure Watched(var Row: Record "NB MDD Watched"; Rows: Integer)
    var
        Temp: Record "NB MDD Blob";
        InS: InStream;
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Rows do begin
            Row.Init();
            Row."No." := I;
            Stream(InS, Temp, 'w' + Format(I));
            Row.Content.ImportStream(InS, 'a.txt');
            Temp.Data.CreateInStream(InS);
            Row.Pics.ImportStream(InS, 'p');
            Row.Insert();
        end;
        Row.Get(1);
        Seen.Reset();
    end;

    local procedure Plain(var Row: Record "NB MDD Plain"; Rows: Integer)
    var
        Temp: Record "NB MDD Blob";
        InS: InStream;
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Rows do begin
            Row.Init();
            Row."No." := I;
            Stream(InS, Temp, 'p' + Format(I));
            Row.Content.ImportStream(InS, 'a.txt');
            Temp.Data.CreateInStream(InS);
            Row.Pics.ImportStream(InS, 'p');
            Row.Insert();
        end;
        Row.Get(1);
    end;

    local procedure Done(Value: Text)
    begin
        Error('%1', Value);
    end;

    [Test]
    procedure DeleteWithEvent()
    var
        Row: Record "NB MDD Watched";
    begin
        Watched(Row, 1);
        Row.Delete(true);
        Done(Seen.Get() + Format(Row.Content.HasValue()));
    end;

    [Test]
    procedure DeletePlainMedia()
    var
        Row: Record "NB MDD Plain";
    begin
        Plain(Row, 1);
        Row.Delete(true);
        Done(Format(Row.Content.HasValue()));
    end;

    [Test]
    procedure DeletePlainSetCount()
    var
        Row: Record "NB MDD Plain";
    begin
        Plain(Row, 1);
        Row.Delete(true);
        Done(Format(Row.Pics.Count()));
    end;

    [Test]
    procedure DeletePlainSetCountSecondVariable()
    var
        Row: Record "NB MDD Plain";
        Other: Record "NB MDD Plain";
    begin
        Plain(Row, 1);
        Other.Get(1);
        Row.Delete();
        Done(Format(Other.Pics.Count()));
    end;

    [Test]
    procedure DeletePlainSetCountAfterRollback()
    var
        Row: Record "NB MDD Plain";
    begin
        Plain(Row, 1);
        Commit();
        Row.Delete();
        asserterror Error('back');
        Row.Get(1);
        Done(Format(Row.Pics.Count()));
    end;

    [Test]
    procedure DeletePlainInsertAgainSetCount()
    var
        Row: Record "NB MDD Plain";
    begin
        Plain(Row, 1);
        Row.Delete();
        Row.Insert();
        Done(Format(Row.Pics.Count()));
    end;

    [Test]
    procedure DeleteAllWithEvent()
    var
        Row: Record "NB MDD Watched";
    begin
        Watched(Row, 2);
        Row.DeleteAll(true);
        Done(Seen.Get());
    end;

    [Test]
    procedure DeleteAllPlain()
    var
        Row: Record "NB MDD Plain";
    begin
        Plain(Row, 2);
        Row.DeleteAll(true);
        Done(Format(Row.Content.HasValue()) + Format(Row.Pics.Count()));
    end;

    [Test]
    procedure DeleteAllOtherFieldFilterWithEvent()
    var
        Row: Record "NB MDD Watched";
        Blank: Guid;
    begin
        Watched(Row, 2);
        Row.Reset();
        Row.SetFilter(Content, '<>%1', Blank);
        Row.DeleteAll(true);
        Done(Seen.Get());
    end;

    [Test]
    procedure RecordRefDeleteAllWithEvent()
    var
        Row: Record "NB MDD Watched";
        Ref: RecordRef;
    begin
        Watched(Row, 2);
        Ref.Open(Database::"NB MDD Watched");
        Ref.DeleteAll(true);
        Done(Seen.Get());
    end;

    [Test]
    procedure RecordRefDeleteWithEvent()
    var
        Row: Record "NB MDD Watched";
        Ref: RecordRef;
    begin
        Watched(Row, 1);
        Ref.GetTable(Row);
        Ref.Delete();
        Done(Seen.Get());
    end;

    [Test]
    procedure TemporaryDeleteWithEvent()
    var
        Real: Record "NB MDD Watched";
        Row: Record "NB MDD Watched" temporary;
    begin
        Watched(Real, 1);
        Row := Real;
        Row.Insert();
        Row.Delete();
        Done(Seen.Get() + Format(Real.Content.HasValue()) + Format(Row.Pics.Count()));
    end;

    [Test]
    procedure ModifyReplacesWithEvent()
    var
        Row: Record "NB MDD Watched";
        Temp: Record "NB MDD Blob";
        InS: InStream;
    begin
        Watched(Row, 1);
        Stream(InS, Temp, 'other');
        Row.Content.ImportStream(InS, 'b.txt');
        Seen.Reset();
        Row.Modify();
        Done(Seen.Get());
    end;

    [Test]
    procedure ModifyReplacesPlain()
    var
        Row: Record "NB MDD Plain";
        Old: Record "NB MDD Plain";
        Temp: Record "NB MDD Blob";
        InS: InStream;
    begin
        Plain(Row, 1);
        Old.Get(1);
        Stream(InS, Temp, 'other');
        Row.Content.ImportStream(InS, 'b.txt');
        Row.Modify(true);
        Done(Format(Old.Content.HasValue()) + Format(Row.Content.HasValue()));
    end;

    [Test]
    procedure TwoMediaFieldsDeleteAllWithEvent()
    var
        Row: Record "NB MDD Two Media";
        Temp: Record "NB MDD Blob";
        InS: InStream;
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 2 do begin
            Row.Init();
            Row."No." := I;
            Stream(InS, Temp, 'a' + Format(I));
            Row.Content.ImportStream(InS, 'a.txt');
            Stream(InS, Temp, 'b' + Format(I));
            Row.Other.ImportStream(InS, 'b.txt');
            Row.Insert();
        end;
        Seen.Reset();
        Row.DeleteAll(true);
        Done(Seen.Get());
    end;

    [Test]
    procedure TwoMediaFieldsDeleteWithEvent()
    var
        Row: Record "NB MDD Two Media";
        Temp: Record "NB MDD Blob";
        InS: InStream;
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Stream(InS, Temp, 'a');
        Row.Content.ImportStream(InS, 'a.txt');
        Stream(InS, Temp, 'b');
        Row.Other.ImportStream(InS, 'b.txt');
        Row.Insert();
        Seen.Reset();
        Row.Delete();
        Done(Seen.Get());
    end;

    local procedure Silent(var Row: Record "NB MDD Silent"; CountMedia: Boolean)
    var
        Temp: Record "NB MDD Blob";
        InS: InStream;
        Quiet: Codeunit "NB MDD Quiet";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Stream(InS, Temp, 'silent');
        Row.Content.ImportStream(InS, 'a.txt');
        Row.Insert();
        Row.Get(1);
        Quiet.Reset(CountMedia);
    end;

    // No media is read while it is held back: these pass without a flag, as on main.
    [Test]
    procedure DeleteWithSilentSubscriber()
    var
        Row: Record "NB MDD Silent";
        Quiet: Codeunit "NB MDD Quiet";
    begin
        Silent(Row, false);
        Row.Delete(true);
        if (Quiet.Get() <> 1) or Row.Content.HasValue() then
            Error('%1 %2', Quiet.Get(), Row.Content.HasValue());
    end;

    [Test]
    procedure DeleteAllWithSilentSubscriber()
    var
        Row: Record "NB MDD Silent";
        Quiet: Codeunit "NB MDD Quiet";
    begin
        Silent(Row, false);
        Row.DeleteAll(true);
        if (Quiet.Get() <> 1) or Row.Content.HasValue() then
            Error('%1 %2', Quiet.Get(), Row.Content.HasValue());
    end;

    [Test]
    procedure DeleteWithSubscriberCountingTenantMedia()
    var
        Row: Record "NB MDD Silent";
        Quiet: Codeunit "NB MDD Quiet";
    begin
        Silent(Row, true);
        Row.Delete(true);
        Done(Format(Quiet.Get()));
    end;

    local procedure TwoSets(var Row: Record "NB MDD Two Sets"; Rows: Integer)
    var
        Temp: Record "NB MDD Blob";
        InS: InStream;
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Rows do begin
            Row.Init();
            Row."No." := I;
            Stream(InS, Temp, 'x' + Format(I));
            Row.Pics.ImportStream(InS, 'p');
            Stream(InS, Temp, 'y' + Format(I));
            Row.More.ImportStream(InS, 'm');
            Row.Insert();
        end;
        Row.Get(1);
        Seen.Reset();
    end;

    // No cell: Delete(false) of a row with two MediaSet fields.
    [Test]
    procedure DeleteNoTriggerTwoSets()
    var
        Row: Record "NB MDD Two Sets";
    begin
        TwoSets(Row, 1);
        Row.Delete(false);
        Done(Seen.Get() + Format(Row.Pics.Count()) + Format(Row.More.Count()));
    end;

    [Test]
    procedure DeleteAllNoTriggerTwoSets()
    var
        Row: Record "NB MDD Two Sets";
        Kept: Record "NB MDD Two Sets";
    begin
        TwoSets(Row, 2);
        Kept.Get(1);
        Row.DeleteAll(false);
        Done(Seen.Get() + Format(Kept.Pics.Count()) + Format(Kept.More.Count()));
    end;

    [Test]
    procedure DeleteAllNoTriggerTwoMedia()
    var
        Row: Record "NB MDD Two Media";
        Temp: Record "NB MDD Blob";
        InS: InStream;
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 2 do begin
            Row.Init();
            Row."No." := I;
            Stream(InS, Temp, 'c' + Format(I));
            Row.Content.ImportStream(InS, 'a.txt');
            Stream(InS, Temp, 'd' + Format(I));
            Row.Other.ImportStream(InS, 'b.txt');
            Row.Insert();
        end;
        Seen.Reset();
        Row.DeleteAll(false);
        Done(Seen.Get());
    end;

    [Test]
    procedure DeleteAllNoTriggerSetOnly()
    var
        Row: Record "NB MDD Set Only";
        Kept: Record "NB MDD Set Only";
        Temp: Record "NB MDD Blob";
        InS: InStream;
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 2 do begin
            Row.Init();
            Row."No." := I;
            Stream(InS, Temp, 'o' + Format(I));
            Row.Pics.ImportStream(InS, 'p');
            Row.Insert();
        end;
        Kept.Get(1);
        Seen.Reset();
        Row.DeleteAll(false);
        Done(Seen.Get() + Format(Kept.Pics.Count()));
    end;

    // A clear that no row holds leaves at the Modify statement, without an assumption id (FO_ClearedField).
    [Test]
    procedure ModifyClearsPlain()
    var
        Row: Record "NB MDD Silent";
        Old: Record "NB MDD Silent";
        Temp: Record "NB MDD Blob";
        InS: InStream;
    begin
        Row."No." := 77;
        Stream(InS, Temp, 'c');
        Row.Content.ImportStream(InS, 'a.txt');
        Row.Insert();
        Old.Get(77);
        Clear(Row.Content);
        Row.Modify();
        Done(Format(Old.Content.HasValue()));
    end;

    [Test]
    procedure RecordRefModifyClears()
    var
        Row: Record "NB MDD Plain";
        Old: Record "NB MDD Plain";
        Ref: RecordRef;
    begin
        Plain(Row, 1);
        Old.Get(1);
        Clear(Row.Content);
        Ref.GetTable(Row);
        Ref.Modify();
        Done(Format(Old.Content.HasValue()));
    end;

    [Test]
    procedure PageSaveClears()
    var
        Row: Record "NB MDD Plain";
        Old: Record "NB MDD Plain";
        Card: TestPage "NB MDD Card";
    begin
        Plain(Row, 1);
        Old.Get(1);
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.Note.SetValue('x');
        Card.Close();
        Done(Format(Old.Content.HasValue()));
    end;

    // A Get of one Tenant Media row rests on the release rule only when that media does: the DeleteAll leaves the
    // second row's picture, and the Get asks for the third, which is untouched.
    [Test]
    procedure GetOfAnotherMediaAfterDeleteAll()
    var
        Row: Record "NB MDD Plain";
        Temp: Record "NB MDD Blob";
        TenantMedia: Record "Tenant Media";
        InS: InStream;
        Other: Guid;
    begin
        Plain(Row, 2);
        Row.DeleteAll();
        Row."No." := 3;
        Stream(InS, Temp, 'other');
        Row.Content.ImportStream(InS, 'a.txt');
        Row.Insert();
        Other := Row.Content.MediaId();
        Done(Format(TenantMedia.Get(Other)));
    end;

    // One set of two pictures, stored by ImportStream through a record of this company.
    local procedure Pictures(var Row: Record "NB MDD Set Only")
    var
        Temp: Record "NB MDD Blob";
        InS: InStream;
        Company: Record Company;
        I: Integer;
    begin
        // the neighbor run starts with one company
        Company.Name := 'NB Other Co';
        if Company.Insert() then;
        Row.DeleteAll();
        Row."No." := 1;
        for I := 1 to 2 do begin
            Stream(InS, Temp, 's' + Format(I));
            Row.Pics.ImportStream(InS, 's');
        end;
        Row.Insert();
    end;

    local procedure Elsewhere(var Other: Record "NB MDD Set Only"; var Row: Record "NB MDD Set Only")
    begin
        Other.ChangeCompany('NB Other Co');
        Other.DeleteAll();
        Other."No." := 1;
        Other.Pics := Row.Pics;
        Other.Insert();
    end;

    [Test]
    procedure CompanyCountOtherRecord()
    var
        Row: Record "NB MDD Set Only";
        Other: Record "NB MDD Set Only";
    begin
        Pictures(Row);
        Elsewhere(Other, Row);
        Done(Format(Other.Pics.Count()) + ' own ' + Format(Row.Pics.Count()));
    end;

    [Test]
    procedure CompanyCountAfterChangeBack()
    var
        Row: Record "NB MDD Set Only";
    begin
        Pictures(Row);
        Row.ChangeCompany('NB Other Co');
        Row.ChangeCompany();
        Done(Format(Row.Pics.Count()));
    end;

    [Test]
    procedure CompanyCountTemporaryRecord()
    var
        Row: Record "NB MDD Set Only";
        Temp: Record "NB MDD Set Only" temporary;
    begin
        Pictures(Row);
        Temp.ChangeCompany('NB Other Co');
        Temp.Pics := Row.Pics;
        Done(Format(Temp.Pics.Count()));
    end;

    [Test]
    procedure CompanyItemThroughOtherRecord()
    var
        Row: Record "NB MDD Set Only";
        Other: Record "NB MDD Set Only";
    begin
        Pictures(Row);
        Elsewhere(Other, Row);
        Done(Format(Other.Pics.Item(1) = Row.Pics.Item(1)));
    end;

    [Test]
    procedure CompanyTwoImports()
    var
        Row: Record "NB MDD Set Only";
        Other: Record "NB MDD Set Only";
        Temp: Record "NB MDD Blob";
        InS: InStream;
    begin
        Pictures(Row);
        Elsewhere(Other, Row);
        Stream(InS, Temp, 'there');
        Other.Pics.ImportStream(InS, 's');
        Done(Format(Other.Pics.Count()) + ' own ' + Format(Row.Pics.Count()));
    end;

    [Test]
    procedure CompanyInsertThroughOtherRecord()
    var
        Row: Record "NB MDD Set Only";
        Other: Record "NB MDD Set Only";
    begin
        Pictures(Row);
        Other.ChangeCompany('NB Other Co');
        Other.DeleteAll();
        Other."No." := 1;
        Other.Insert();
        Other.Pics.Insert(Row.Pics.Item(1));
        Done(Format(Other.Pics.Count()) + ' own ' + Format(Row.Pics.Count()));
    end;

    // A MediaSet.ImportFile through a record of the other company: the set has no known company any more.
    [Test]
    procedure CompanyImportStreamThenImportFile()
    var
        Row: Record "NB MDD Set Only";
        Other: Record "NB MDD Set Only";
        Temp: Record "NB MDD Blob";
        InS: InStream;
        Path: Text;
    begin
        Pictures(Row);
        // a set of one picture: an ImportFile into a set of two is refused
        Row.DeleteAll();
        Clear(Row.Pics);
        Stream(InS, Temp, 'one');
        Row.Pics.ImportStream(InS, 's');
        Row.Insert();
        Elsewhere(Other, Row);
        Path := TemporaryPath() + 'nbmdd.PNG';
        WritePng(Path);
        Other.Pics.ImportFile(Path, 's');
        Done(Format(Other.Pics.Count()) + ' own ' + Format(Row.Pics.Count()));
    end;

    /// Writes a PNG of one pixel: ImportFile takes only a file that holds a picture.
    local procedure WritePng(Path: Text)
    var
        OutF: File;
        OutS: OutStream;
        Hex: Text;
        Digits: Text;
        Part: Byte;
        I: Integer;
    begin
        Digits := '0123456789ABCDEF';
        Hex := '89504E470D0A1A0A0000000D49484452000000010000000108060000001F15C4890000000D4944415478DA' +
            '636460F85F0F0002870180EB47BA920000000049454E44AE426082';
        OutF.Create(Path);
        OutF.CreateOutStream(OutS);
        for I := 1 to StrLen(Hex) div 2 do begin
            Part := (StrPos(Digits, CopyStr(Hex, 2 * I - 1, 1)) - 1) * 16 + StrPos(Digits, CopyStr(Hex, 2 * I, 1)) - 1;
            OutS.Write(Part);
        end;
        OutF.Close();
    end;

    local procedure NestedClear(ByRecordRef: Boolean)
    var
        Row: Record "NB MDD Nested";
        Second: Record "NB MDD Nested";
        Temp: Record "NB MDD Blob";
        Nested: Codeunit "NB MDD Nested Clear";
        InS: InStream;
    begin
        Nested.Reset(ByRecordRef);
        Row."No." := 1;
        Stream(InS, Temp, 'n');
        Row.Content.ImportStream(InS, 'a.txt');
        Row.Insert();
        Second."No." := 2;
        Second.Content := Row.Content;
        Second.Insert();
        Row.Delete(true);
        Done(Format(Row.Content.HasValue()));
    end;

    // Another row held the Media at the delete, and no row holds it after the event: the read carries the id.
    [Test]
    procedure DeleteWithNestedClearOfTheOtherHolder()
    begin
        NestedClear(false);
    end;

    [Test]
    procedure DeleteWithNestedRecordRefClearOfTheOtherHolder()
    begin
        NestedClear(true);
    end;

    // Main's answer: a row of another table holds the cleared Media.
    [Test]
    procedure ModifyClearsMediaHeldByAnotherTable()
    var
        Row: Record "NB MDD Plain";
        Holder: Record "NB MDD Silent";
    begin
        Plain(Row, 1);
        Holder."No." := 1;
        Holder.Content := Row.Content;
        Holder.Insert();
        Clear(Row.Content);
        Row.Modify();
        Done(Format(Holder.Content.HasValue()));
    end;

    // Main's answer: another field of the row holds the cleared Media.
    [Test]
    procedure ModifyClearsMediaHeldByAnotherField()
    var
        Row: Record "NB MDD Two Media";
        Temp: Record "NB MDD Blob";
        InS: InStream;
    begin
        Row."No." := 1;
        Stream(InS, Temp, 'f');
        Row.Content.ImportStream(InS, 'a.txt');
        Row.Other := Row.Content;
        Row.Insert();
        Clear(Row.Content);
        Row.Modify();
        Done(Format(Row.Other.HasValue()));
    end;

    // Main's answer: a row of another table holds the cleared MediaSet.
    [Test]
    procedure ModifyClearsSetHeldByAnotherTable()
    var
        Row: Record "NB MDD Plain";
        Holder: Record "NB MDD Set Only";
    begin
        Plain(Row, 1);
        Holder.DeleteAll();
        Holder."No." := 1;
        Holder.Pics := Row.Pics;
        Holder.Insert();
        Clear(Row.Pics);
        Row.Modify();
        Done(Format(Holder.Pics.Count()));
    end;

    // Main's answer: a replaced MediaSet keeps its items.
    [Test]
    procedure ModifyReplacesSet()
    var
        Row: Record "NB MDD Plain";
        Old: Record "NB MDD Plain";
    begin
        Plain(Row, 2);
        Old.Get(2);
        Row.Get(1);
        Old.Pics := Row.Pics;
        Row.Get(2);
        Row.Pics := Old.Pics;
        Old.Get(2);
        Row.Modify();
        Done(Format(Old.Pics.Count()));
    end;

    // Main's answer: the record called ChangeCompany.
    [Test]
    procedure ChangeCompanyDeleteWithEvent()
    var
        Row: Record "NB MDD Watched";
    begin
        Watched(Row, 1);
        Row.ChangeCompany(CompanyName());
        Row.Get(1);
        Row.Delete(true);
        Done(Seen.Get() + Format(Row.Content.HasValue()));
    end;

    // Main's answer: a ModifyAll that replaces the Media of a row.
    [Test]
    procedure ModifyAllReplacesWithEvent()
    var
        Row: Record "NB MDD Watched";
        Old: Record "NB MDD Watched";
        Donor: Record "NB MDD Plain";
    begin
        Plain(Donor, 1);
        Watched(Row, 1);
        Old.Get(1);
        Row.ModifyAll(Content, Donor.Content, true);
        Done(Seen.Get() + Format(Old.Content.HasValue()));
    end;

    // Main's answer: a ModifyAll that clears the Media of a row.
    [Test]
    procedure ModifyAllClearsPlain()
    var
        Row: Record "NB MDD Plain";
        Old: Record "NB MDD Plain";
        Blank: Record "NB MDD Plain";
    begin
        Plain(Row, 1);
        Old.Get(1);
        Row.ModifyAll(Content, Blank.Content);
        Done(Format(Old.Content.HasValue()));
    end;

    // Main's answer: the OnDelete trigger clears a holder in another table, and no row holds the Media at the delete.
    [Test]
    procedure DeleteWhoseTriggerClearsAHolderInAnotherTable()
    var
        Row: Record "NB MDD Trigger";
        Holder: Record "NB MDD Plain";
    begin
        Plain(Holder, 1);
        Row."No." := 1;
        Row.Content := Holder.Content;
        Row.Insert();
        Seen.Reset();
        Row.Delete(true);
        Done(Seen.Get() + Format(Row.Content.HasValue()));
    end;

    // Main's answer: a row of a platform table.
    [Test]
    procedure PlatformRowDeleteWithEvent()
    var
        Row: Record "Tenant Report Layout";
        Temp: Record "NB MDD Blob";
        InS: InStream;
    begin
        Row."Report ID" := Report::"NB MDD Report";
        Row.Name := 'NB';
        Row."Layout Format" := Row."Layout Format"::Custom;
        Stream(InS, Temp, 'l');
        Row.Layout.ImportStream(InS, 'a.txt');
        Row.Insert();
        Seen.Reset();
        Row.Delete(true);
        Done(Seen.Get() + Format(Row.Layout.HasValue()));
    end;

    // Last: it was refused on an earlier head, and a refusal marks every test after it.
    [Test]
    procedure SharedSetDeleteWithEvent()
    var
        Row: Record "NB MDD Watched";
        Second: Record "NB MDD Watched";
    begin
        Watched(Row, 2);
        Second.Get(2);
        Second.Pics := Row.Pics;
        Second.Modify();
        Row.Delete(true);
        Done(Seen.Get());
    end;
}

// One test in a codeunit of its own, since a refusal marks every test after it.
codeunit 97116 "NB MDD Refused Tests"
{
    Subtype = Test;

    // Main refuses the Delete. The head refuses the RecordRef clear of the last holder, which it does not serve.
    [Test]
    procedure SharedSetDeleteWithNestedRecordRefClear()
    var
        Row: Record "NB MDD Nested Set";
        Second: Record "NB MDD Nested Set";
        Temp: Record "NB MDD Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        Temp.Data.CreateOutStream(OutS);
        OutS.WriteText('s');
        Temp.Data.CreateInStream(InS);
        Row."No." := 1;
        Row.Pics.ImportStream(InS, 'p');
        Row.Insert();
        Second."No." := 2;
        Second.Pics := Row.Pics;
        Second.Insert();
        Row.Delete(true);
        Error('%1', Row.Pics.Count());
    end;
}
