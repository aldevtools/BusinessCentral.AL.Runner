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

    // Last: the refusal would mark every test after it.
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
