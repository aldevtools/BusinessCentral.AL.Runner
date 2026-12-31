// Review round 2: the shapes of cells V, T, L, G, O, K and of the taken-back filter (issue 12500).
codeunit 79864 "NB G1 Review Two Tests"
{
    Subtype = Test;

    [Test]
    procedure Truncate_IntegerSet()
    var
        H: Record "NB G1 Types";
        B: Record "NB G1 Types";
    begin
        Fill();
        H.FilterGroup(1);
        H.SetRange(Kind, 1);
        H.FilterGroup(0);
        B.Truncate();
        TakeBack();
        Check(Format(B.Count()), '2');
    end;

    [Test]
    procedure Read_TextSet()
    var
        H: Record "NB G1 Types";
        B: Record "NB G1 Types";
    begin
        Fill();
        H.FilterGroup(1);
        H.SetRange(Name, 'a');
        H.FilterGroup(0);
        Check(Format(B.Count()), '2');
        TakeBack();
    end;

    [Test]
    procedure Read_DateTimeSet_MinAndKeyedGet()
    var
        H: Record "NB G1 Types";
        B: Record "NB G1 Types";
    begin
        Fill();
        H.FilterGroup(1);
        H.SetRange(Stamp, CreateDateTime(20260101D, 120000T));
        H.FilterGroup(0);
        Check(Format(B.Count()) + Format(B.Get(4)), '2Yes');
        TakeBack();
    end;

    [Test]
    procedure Temporary_LoadFieldsOutside()
    var
        H: Record "NB G1 Types";
        T: Record "NB G1 Types" temporary;
    begin
        Fill();
        T.Id := 2;
        T.Insert();
        H.FilterGroup(1);
        H.SetRange(Kind, 1);
        H.FilterGroup(0);
        T.Get(2);
        Check(Format(T.LoadFields(Name)), 'Yes');
        TakeBack();
    end;

    [Test]
    procedure Range_DeleteAll_DatabaseTrigger()
    var
        H: Record "NB G1 Triggered";
        B: Record "NB G1 Triggered";
        I: Integer;
    begin
        for I := 1 to 4 do begin
            B.Id := I;
            B.Insert();
        end;
        H.FilterGroup(1);
        H.SetRange(Id, 2, 3);
        H.FilterGroup(0);
        B.DeleteAll();
        H.FilterGroup(1);
        H.SetRange(Id);
        H.FilterGroup(0);
        Check(Format(B.Count()), '2');
    end;

    [Test]
    procedure View_OtherSetRange_TakenBack()
    var
        A: Record "NB G1 View Back";
        B: Record "NB G1 View Back";
        T: Record "NB G1 View Back";
        I: Integer;
    begin
        for I := 1 to 4 do begin
            A.Id := I;
            A.Tag := I mod 2;
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetView('where(Id=filter(2..4))');
        A.FilterGroup(0);
        B.FilterGroup(1);
        B.SetRange(Tag, 1);
        B.SetRange(Tag);
        B.FilterGroup(0);
        Check(Format(T.Count()), '3');
    end;

    local procedure Fill()
    var
        R: Record "NB G1 Types";
        I: Integer;
    begin
        TakeBack();
        R.DeleteAll();
        for I := 1 to 4 do begin
            R.Id := I;
            R.Kind := I mod 2;
            if I < 3 then begin
                R.Name := 'a';
                R.Stamp := CreateDateTime(20260101D, 120000T);
            end else begin
                R.Name := 'b';
                R.Stamp := CreateDateTime(20260102D, 120000T);
            end;
            R.Insert();
        end;
    end;

    local procedure TakeBack()
    var
        R: Record "NB G1 Types";
    begin
        R.FilterGroup(1);
        R.SetRange(Kind);
        R.SetRange(Name);
        R.SetRange(Stamp);
        R.FilterGroup(0);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected %1, got %2.', Expected, Actual);
    end;
}

table 79863 "NB G1 Types"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Integer) { }
        field(3; Name; Text[10]) { }
        field(4; Stamp; DateTime) { }
    }
    keys { key(PK; Id) { } }
}

table 79865 "NB G1 Triggered"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

table 79866 "NB G1 View Back"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}
