// The methods that a RecordRef or FieldRef reaches without the Record method: links, Blobs, sums, GetBySystemId. The corpus file
// CrmRecordLinks.al measures the plain shapes; these cross them with a filter, a second record, an error and a temporary record.
codeunit 50930 "NCO Ref Method Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "NCO Lib";
        Url: Label 'https://example.com', Locked = true;

    [Test] procedure Blob_Record()
    var
        Row: Record "NCO Row";
    begin
        SeedPicture();
        Row.FindFirst();
        Row.CalcFields(Picture);
        Lib.Same(Format(Row.Picture.Length()), '4');
    end;

    [Test] procedure Blob_FieldRef()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        SeedPicture();
        Ref.Open(Database::"NCO Row");
        Ref.FindFirst();
        Ref.Field(6).CalcField();
        Ref.SetTable(Row);
        Lib.Same(Format(Row.Picture.Length()), '4');
    end;

    [Test] procedure Blob_Auto_Loop()
    var
        Row: Record "NCO Row";
        Got: Text;
    begin
        SeedPicture();
        Row.SetAutoCalcFields(Picture, Entries);
        Row.FindSet();
        repeat
            Got += Format(Row.Picture.Length()) + Format(Row.Entries) + ' ';
        until Row.Next() = 0;
        Lib.Same(Got, '42 01 00 ');
    end;

    [Test] procedure CalcSums_Filtered()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.SetFilter(Amount, '>10');
        Row.CalcSums(Amount);
        Lib.Same(Format(Row.Amount), '50');
    end;

    [Test] procedure CalcSum_FieldRef_View()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.SetView('where(Name=filter(t*))');
        Ref.Field(3).CalcSum();
        Lib.Same(Format(Ref.Field(3).Value()), '30');
    end;

    // Only the rows without an id of their own are counted.
    [Test] procedure CalcSum_FieldRef_Bound_NullId()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
        Empty: Guid;
    begin
        Lib.Seed();
        Row.FindFirst();
        Ref.GetTable(Row);
        Ref.Field(Ref.SystemIdNo()).SetRange(Empty);
        Ref.Field(3).CalcSum();
        Lib.Same(Format(Ref.Field(3).Value()), '60');
    end;

    [Test] procedure GetBySystemId_Record_Null()
    var
        Row: Record "NCO Row";
        Empty: Guid;
    begin
        Lib.Seed();
        Lib.Same(Format(Row.GetBySystemId(Empty)) + Row.Name, 'Yesone');
    end;

    [Test] procedure GetBySystemId_Record_Kept()
    var
        Row: Record "NCO Row";
        Other: Record "NCO Row";
    begin
        InsertKept(Row);
        Lib.Same(Format(Other.GetBySystemId(Lib.IdOf(9))), 'Yes');
    end;

    [Test] procedure GetBySystemId_Opened_AfterError()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        InsertKept(Row);
        Commit();
        Ref.Open(Database::"NCO Row");
        asserterror Error('x');
        Lib.Same(Format(Ref.GetBySystemId(Lib.IdOf(9))), 'Yes');
    end;

    // The rows were not committed before the error.
    [Test] procedure GetBySystemId_Bound_AfterRollback()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
        Empty: Guid;
    begin
        Lib.Seed();
        Row.FindLast();
        Ref.GetTable(Row);
        asserterror Error('x');
        Lib.Same(Format(Ref.GetBySystemId(Empty)) + Format(Ref.Field(2).Value()), 'Yesone');
    end;

    // The second row has the null id of the first; the test reads no id.
    [Test] procedure Insert_KeptEmpty_Twice_Unread()
    var
        Row: Record "NCO Row";
    begin
        Lib.Connect('A');
        Row.K := Lib.IdOf(5);
        Row.Insert(false, true);
        Row.K := Lib.IdOf(6);
        Row.Insert(false, true);
        Lib.Same(Format(Row.Count()), '2');
    end;

    [Test] procedure Links_Record()
    var
        Row: Record "NCO Row";
        Other: Record "NCO Row";
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.AddLink(Url);
        Other.FindLast();
        Lib.Same(Format(Row.HasLinks()) + Format(Other.HasLinks()), 'YesNo');
        Row.DeleteLinks();
        Lib.Same(Format(Row.HasLinks()), 'No');
    end;

    [Test] procedure Links_DeleteLink_Stays()
    var
        Row: Record "NCO Row";
        Id: Integer;
    begin
        Lib.Seed();
        Row.FindFirst();
        Id := Row.AddLink(Url);
        Row.DeleteLink(Id);
        Lib.Same(Format(Row.HasLinks()), 'Yes');
    end;

    [Test] procedure Links_Opened()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.FindFirst();
        Ref.AddLink(Url);
        Row.FindFirst();
        Lib.Same(Format(Row.HasLinks()) + Format(Ref.HasLinks()), 'YesYes');
    end;

    [Test] procedure Links_Bound()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Row.FindFirst();
        Ref.GetTable(Row);
        Ref.AddLink(Url);
        Ref.DeleteLinks();
        Lib.Same(Format(Row.HasLinks()), 'No');
    end;

    [Test] procedure Links_Copy_FromPlain()
    var
        Plain: Record "NCO Plain";
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        AddPlain(Plain);
        Plain.AddLink(Url);
        Row.FindFirst();
        Row.CopyLinks(Plain);
        Lib.Same(Format(Row.HasLinks()), 'Yes');
    end;

    [Test] procedure Links_Copy_ToPlain()
    var
        Plain: Record "NCO Plain";
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        AddPlain(Plain);
        Row.FindFirst();
        Row.AddLink(Url);
        Plain.CopyLinks(Row);
        Lib.Same(Format(Plain.HasLinks()), 'Yes');
    end;

    local procedure AddPlain(var Plain: Record "NCO Plain")
    begin
        Plain.DeleteAll();
        Plain.K := 1;
        Plain.Insert();
        Plain.DeleteLinks();
    end;

    local procedure InsertKept(var Row: Record "NCO Row")
    begin
        Lib.Connect('A');
        Row.K := Lib.IdOf(1);
        Row.SystemId := Lib.IdOf(9);
        Row.Insert(false, true);
    end;

    local procedure SeedPicture()
    var
        Row: Record "NCO Row";
        Stream: OutStream;
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.Picture.CreateOutStream(Stream);
        Stream.WriteText('abcd');
        Row.Modify();
    end;
}
