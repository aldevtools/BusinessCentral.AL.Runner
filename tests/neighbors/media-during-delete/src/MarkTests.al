// Main and head give the same value in these tests, so none of them may carry an assumption id, but the last one.
table 97119 "NB MDD Empty Delete"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnDelete()
    begin
    end;
}

codeunit 97120 "NB MDD Mark Tests"
{
    Subtype = Test;

    local procedure Stream(var InS: InStream; var Temp: Record "NB MDD Blob" temporary; Value: Text)
    var
        OutS: OutStream;
    begin
        Temp.Data.CreateOutStream(OutS);
        OutS.WriteText(Value);
        Temp.Data.CreateInStream(InS);
    end;

    local procedure Shared(var Row: Record "NB MDD Empty Delete")
    begin
        Shared(Row, 0);
    end;

    // Rows 1 and 2 after Base hold the same Media, row 3 its own. Each row has a set of one item. A test that commits has a
    // Base of its own, since its rows stay.
    local procedure Shared(var Row: Record "NB MDD Empty Delete"; Base: Integer)
    var
        First: Record "NB MDD Empty Delete";
        Temp: Record "NB MDD Blob";
        InS: InStream;
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Row.Init();
            Row."No." := Base + I;
            Clear(Row.Content);
            Clear(Row.Pics);
            if I = 2 then begin
                First.Get(Base + 1);
                Row.Content := First.Content;
            end else begin
                Stream(InS, Temp, 'k' + Format(I));
                Row.Content.ImportStream(InS, 'a.txt');
            end;
            Stream(InS, Temp, 's' + Format(I));
            Row.Pics.ImportStream(InS, 'p');
            Row.Insert();
        end;
        Row.Get(Base + 1);
    end;

    local procedure Done(Value: Text)
    begin
        Error('%1', Value);
    end;

    // The Delete leaves the shared Media, and the DeleteAll of the two other rows takes it out on main too.
    [Test]
    procedure DeleteAllAfterDeleteOfASharedMedia()
    var
        Row: Record "NB MDD Empty Delete";
        Old: Record "NB MDD Empty Delete";
    begin
        Shared(Row);
        Old.Get(1);
        Row.Delete();
        Row.DeleteAll(true);
        Done(Format(Old.Content.HasValue()));
    end;

    // An AL Delete of the Tenant Media row takes the Media out that the Delete of one of its rows left.
    [Test]
    procedure TenantMediaDeleteAfterDeleteOfASharedMedia()
    var
        Row: Record "NB MDD Empty Delete";
        TenantMedia: Record "Tenant Media";
        Id: Guid;
    begin
        Shared(Row);
        Id := Row.Content.MediaId();
        Row.Delete();
        TenantMedia.Get(Id);
        TenantMedia.Delete();
        Done(Format(TenantMedia.Get(Id)));
    end;

    // The same after a clear through a RecordRef, which the rule does not serve.
    [Test]
    procedure TenantMediaDeleteAfterRecordRefClear()
    var
        Row: Record "NB MDD Empty Delete";
        TenantMedia: Record "Tenant Media";
        Ref: RecordRef;
        Id: Guid;
    begin
        Shared(Row);
        Row.Get(3);
        Id := Row.Content.MediaId();
        Clear(Row.Content);
        Ref.GetTable(Row);
        Ref.Modify();
        TenantMedia.Get(Id);
        TenantMedia.Delete();
        Done(Format(TenantMedia.Get(Id)));
    end;

    local procedure DeleteAndFail(No: Integer)
    var
        Row: Record "NB MDD Empty Delete";
    begin
        Row.Get(No);
        Row.Delete();
        Error('back');
    end;

    // The rollback brings back the row and its Media, also when a Delete before the Commit touched the same Media.
    [Test]
    procedure RollbackOfADeleteAfterACommittedDelete()
    var
        Row: Record "NB MDD Empty Delete";
    begin
        Shared(Row, 10);
        Row.Delete();
        Commit();
        asserterror DeleteAndFail(12);
        Row.Get(12);
        Done(Format(Row.Content.HasValue()));
    end;

    // The rollback brings back the items of the set. Then Remove empties it, which is no release.
    [Test]
    procedure SetEmptiedByRemoveAfterARollback()
    var
        Row: Record "NB MDD Empty Delete";
    begin
        Shared(Row, 20);
        Commit();
        asserterror DeleteAndFail(21);
        Row.Get(21);
        Row.Pics.Remove(Row.Pics.Item(1));
        Done(Format(Row.Pics.Count()));
    end;

    local procedure ClearByRecordRefAndFail()
    var
        Row: Record "NB MDD Watched";
        Ref: RecordRef;
    begin
        Row.Get(2);
        Clear(Row.Content);
        Ref.GetTable(Row);
        Ref.Modify();
        Error('back');
    end;

    // A clear that the rule does not serve was rolled back, so the rule serves the Delete after it: an assumption id.
    [Test]
    procedure DeleteAfterARolledBackRecordRefClear()
    var
        Row: Record "NB MDD Watched";
        First: Record "NB MDD Watched";
        Seen: Codeunit "NB MDD Seen";
        Temp: Record "NB MDD Blob";
        InS: InStream;
    begin
        First."No." := 1;
        Stream(InS, Temp, 'r');
        First.Content.ImportStream(InS, 'a.txt');
        First.Insert();
        Row."No." := 2;
        Row.Content := First.Content;
        Row.Insert();
        First.Delete();
        Commit();
        asserterror ClearByRecordRefAndFail();
        Row.Get(2);
        Seen.Reset();
        Row.Delete(true);
        Done(Seen.Get());
    end;
}
