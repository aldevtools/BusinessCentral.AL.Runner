// Rows 1..6. Kind and the parent's Kind are 1 in the odd rows, so the set leaves rows 1, 3 and 5.
codeunit 79852 "NB G1 Tests"
{
    Subtype = Test;

    // Calls of a variable that does not hold the set.

    [Test]
    procedure Reader_Stored_Validate()
    var
        R: Record "NB G1 Row";
    begin
        StoredSet();
        R.Get(2);
        R.Validate(Amount, 7);
        R.Modify();
        Expect('135');
    end;

    [Test]
    procedure Reader_Lookup_FindSetNext()
    var
        R: Record "NB G1 Row";
    begin
        LookupSet();
        R.FindSet();
        R.Next(2);
        R.TestField(Id, 5);
    end;

    [Test]
    procedure Reader_Exist_Count()
    var
        R: Record "NB G1 Row";
    begin
        ExistSet();
        R.TestField(Id, 0);
        Check(Format(R.Count()), '3');
    end;

    [Test]
    procedure Reader_Lookup_LoadFieldsOutside()
    var
        R: Record "NB G1 Row";
    begin
        LookupSet();
        R.Get(2);
        Check(Format(R.LoadFields(Amount), 0, 9), 'true');
    end;

    [Test]
    procedure Reader_Lookup_DeleteAllTrue()
    var
        R: Record "NB G1 Row";
    begin
        LookupSet();
        R.DeleteAll(true);
        R.FilterGroup(1);
        R.SetRange("Lookup Kind");
        Expect('246');
    end;

    [Test]
    procedure Reader_Temporary_Lookup()
    var
        TempR: Record "NB G1 Row" temporary;
    begin
        LookupSet();
        TempR.Id := 1;
        TempR.Insert();
        TempR.Id := 2;
        TempR.Insert();
        Check(Format(TempR.Count()), '1');
    end;

    // Calls that write the set.

    [Test]
    procedure Write_Holder_SetView()
    var
        R: Record "NB G1 Row";
    begin
        TakeBack();
        R.FilterGroup(1);
        R.SetRange(Kind, 1);
        R.SetView('where(Tag=filter(2..5))');
        R.FilterGroup(0);
        Expect('35');
    end;

    [Test]
    procedure Write_NoSet_SetView()
    var
        R: Record "NB G1 Row";
    begin
        TakeBack();
        R.FilterGroup(1);
        R.SetView('where(Tag=filter(2..5))');
        Expect('2345');
    end;

    [Test]
    procedure Write_NoSet_SetRecFilter()
    var
        R: Record "NB G1 Row";
    begin
        TakeBack();
        R.Get(2);
        R.FilterGroup(1);
        R.SetRecFilter();
        Expect('2');
    end;

    [Test]
    procedure Write_NoSet_RefSetView()
    var
        RR: RecordRef;
    begin
        TakeBack();
        RR.Open(Database::"NB G1 Row");
        RR.FilterGroup(1);
        RR.SetView('where(Tag=filter(2..5))');
        Expect('2345');
    end;

    [Test]
    procedure Write_NoSet_CopyFilter()
    var
        R: Record "NB G1 Row";
        S: Record "NB G1 Row";
    begin
        TakeBack();
        S.SetRange(Id, 2, 5);
        R.FilterGroup(1);
        S.CopyFilter(Id, R.Tag);
        Expect('2345');
    end;

    [Test]
    procedure Write_CopyFilterUnfilteredTakesAway()
    var
        R: Record "NB G1 Row";
        S: Record "NB G1 Row";
    begin
        StoredSet();
        R.FilterGroup(1);
        S.CopyFilter(Tag, R.Kind);
        Expect('123456');
    end;

    [Test]
    procedure Write_Temporary_SetView()
    var
        TempR: Record "NB G1 Row" temporary;
    begin
        TakeBack();
        TempR.FilterGroup(1);
        TempR.SetView('where(Tag=filter(2..5))');
        Expect('2345');
    end;

    [Test]
    procedure Write_SetViewEmpty()
    var
        R: Record "NB G1 Row";
    begin
        StoredSet();
        R.FilterGroup(1);
        R.SetView('');
        Expect('135');
    end;

    // The holder handed by value.

    [Test]
    procedure ByValue_Lookup_Reads()
    var
        H: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange("Lookup Kind", 1);
        H.FilterGroup(0);
        Check(CountOf(H), '3');
    end;

    [Test]
    procedure ByValue_Lookup_TakesBack()
    var
        H: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange("Lookup Kind", 1);
        H.FilterGroup(0);
        TakeBackIn(H);
        Expect('123456');
    end;

    [Test]
    procedure ByValue_Exist_Reads()
    var
        H: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange("Has Parent", true);
        H.FilterGroup(0);
        Check(CountOf(H), '3');
    end;

    [Test]
    procedure ByValue_Count_Reads()
    var
        H: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange("Parent Count", 1);
        H.FilterGroup(0);
        Check(CountOf(H), '3');
    end;

    [Test]
    procedure ByValue_Sum_Reads()
    var
        H: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange("Parent Sum", 1);
        H.FilterGroup(0);
        Check(CountOf(H), '3');
    end;

    // SetFilter with values, the same filter as the set's, by a variable that does not hold the set.
    [Test]
    procedure Write_SameFilterValues_Decimal()
    var
        H: Record "NB G1 Row";
        R: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetFilter(Rate, '%1|%2', 2.5, 3.5);
        H.FilterGroup(0);
        R.FilterGroup(1);
        R.SetFilter(Rate, '%1|%2', 2.5, 3.5);
        Expect('23');
    end;

    // A range with two equal ends on a key field of another type.

    [Test]
    procedure Write_CopyFilter_CodeKey()
    var
        A: Record "NB G1 Code Key";
        B: Record "NB G1 Code Key";
        S: Record "NB G1 Code Key";
    begin
        A.K := 'K1';
        A.Insert();
        A.K := 'K2';
        A.Insert();
        S.SetRange(K, 'K2');
        A.FilterGroup(1);
        S.CopyFilter(K, A.K);
        Check(Format(B.Count()), '1');
    end;

    [Test]
    procedure Write_SetRecFilter_TextKey()
    var
        A: Record "NB G1 Text Key";
        B: Record "NB G1 Text Key";
    begin
        A.K := 'K1';
        A.Insert();
        A.K := 'K2';
        A.Insert();
        A.FilterGroup(1);
        A.SetRecFilter();
        Check(Format(B.Count()), '1');
    end;

    [Test]
    procedure Write_TempSetRecFilter_GuidKey()
    var
        A: Record "NB G1 Guid Key";
        T: Record "NB G1 Guid Key" temporary;
        B: Record "NB G1 Guid Key";
    begin
        A.K := CreateGuid();
        A.Insert();
        T.K := A.K;
        T.Insert();
        A.K := CreateGuid();
        A.Insert();
        T.FilterGroup(1);
        T.SetRecFilter();
        Check(Format(B.Count()), '1');
    end;

    [Test]
    procedure Truncate_LookupSet_Error()
    var
        R: Record "NB G1 Row";
    begin
        LookupSet();
        asserterror R.Truncate();
        Check(GetLastErrorText(), 'Truncate does not support filters on FlowFields.');
        TakeBack();
    end;

    [Test]
    procedure Truncate_CountSet_Error()
    var
        H: Record "NB G1 Row";
        R: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange("Parent Count", 1);
        H.FilterGroup(0);
        asserterror R.Truncate();
        Check(GetLastErrorText(), 'Truncate does not support filters on FlowFields.');
        TakeBack();
    end;

    local procedure CountOf(X: Record "NB G1 Row"): Text
    begin
        exit(Format(X.Count()));
    end;

    local procedure TakeBackIn(X: Record "NB G1 Row")
    begin
        X.FilterGroup(1);
        X.SetRange("Lookup Kind");
        X.FilterGroup(0);
    end;

    local procedure StoredSet()
    var
        H: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange(Kind, 1);
        H.FilterGroup(0);
    end;

    local procedure LookupSet()
    var
        H: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange("Lookup Kind", 1);
        H.FilterGroup(0);
    end;

    local procedure ExistSet()
    var
        H: Record "NB G1 Row";
    begin
        TakeBack();
        H.FilterGroup(1);
        H.SetRange("Has Parent", true);
        H.FilterGroup(0);
    end;

    // No set on the table, and rows 1..6.
    local procedure TakeBack()
    var
        R: Record "NB G1 Row";
        P: Record "NB G1 Parent";
        I: Integer;
    begin
        R.FilterGroup(1);
        R.SetRange(Id);
        R.SetRange(Tag);
        R.SetRange(Kind);
        R.SetRange("Lookup Kind");
        R.SetRange("Has Parent");
        R.SetRange("Parent Count");
        R.SetRange("Parent Sum");
        R.SetRange(Rate);
        R.FilterGroup(0);
        P.DeleteAll();
        R.DeleteAll();
        for I := 1 to 6 do begin
            P.Id := I;
            P.Kind := I mod 2;
            P.Insert();
            R.Id := I;
            R.Tag := I;
            R.Kind := I mod 2;
            R.Rate := I + 0.5;
            R.Insert();
        end;
    end;

    // What a third variable reads.
    local procedure Expect(Rows: Text)
    var
        T: Record "NB G1 Row";
        Found: Text;
    begin
        if T.FindSet() then
            repeat
                Found += Format(T.Id);
            until T.Next() = 0;
        Check(Found, Rows);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected %1, got %2.', Expected, Actual);
    end;
}
