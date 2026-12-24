table 50103 "TFK Host"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

codeunit 50104 "TFK Link Tests"
{
    Subtype = Test;

    local procedure Link(RecId: RecordId; Tag: Text; CompanyValue: Text[30])
    var
        L: Record "Record Link";
    begin
        L.Init();
        L."Record ID" := RecId;
        L.URL1 := 'tfk:' + Tag;
        L.Company := CompanyValue;
        L.Insert(true);
    end;

    local procedure Clear()
    var
        L: Record "Record Link";
        H: Record "TFK Host";
    begin
        L.SetFilter(URL1, 'tfk:*');
        L.DeleteAll();
        H.DeleteAll();
    end;

    local procedure Links() T: Text
    var
        L: Record "Record Link";
    begin
        L.SetFilter(URL1, 'tfk:*');
        if L.FindSet() then
            repeat
                T += L.URL1 + '@' + Format(L."Record ID") + ' ';
            until L.Next() = 0;
    end;

    local procedure OtherCompany(): Text[30]
    var
        Company: Record Company;
    begin
        if not Company.Get('TFK OTHER') then begin
            Company.Name := 'TFK OTHER';
            Company.Insert();
        end;
        exit('TFK OTHER');
    end;

    [Test]
    procedure Temp_Rename_WithLink()
    var
        T: Record "TFK Host" temporary;
    begin
        Clear();
        T."No." := 1;
        T.Insert();
        Link(T.RecordId(), 'a', CompanyName());
        T.Rename(2);
        Error(Links());
    end;

    [Test]
    procedure Temp_Rename_WithoutLink()
    var
        T: Record "TFK Host" temporary;
    begin
        Clear();
        T."No." := 1;
        T.Insert();
        T.Rename(2);
        Error('%1|%2', T."No.", Links());
    end;

    [Test]
    procedure Temp_Rename_RecordRef()
    var
        T: Record "TFK Host" temporary;
        Ref: RecordRef;
        F: FieldRef;
    begin
        Clear();
        T."No." := 1;
        T.Insert();
        Link(T.RecordId(), 'r', CompanyName());
        Ref.GetTable(T);
        Ref.Rename(2);
        Error(Links());
    end;

    [Test]
    procedure Stored_Rename_WithLink()
    var
        H: Record "TFK Host";
    begin
        Clear();
        H."No." := 1;
        H.Insert();
        Link(H.RecordId(), 's', CompanyName());
        H.Rename(2);
        Error(Links());
    end;

    [Test]
    procedure Temp_Rename_BesideStoredRow()
    var
        H: Record "TFK Host";
        T: Record "TFK Host" temporary;
    begin
        Clear();
        H."No." := 1;
        H.Insert();
        Link(H.RecordId(), 's', CompanyName());
        T := H;
        T.Insert();
        T.Rename(2);
        Error(Links());
    end;
}

codeunit 50120 "TFK Link Own 1"
{
    Subtype = Test;

    local procedure Link(RecId: RecordId; Tag: Text; CompanyValue: Text[30])
    var
        L: Record "Record Link";
    begin
        L.Init();
        L."Record ID" := RecId;
        L.URL1 := 'tfk:' + Tag;
        L.Company := CompanyValue;
        L.Insert(true);
    end;

    local procedure Clear()
    var
        L: Record "Record Link";
        H: Record "TFK Host";
    begin
        L.SetFilter(URL1, 'tfk:*');
        L.DeleteAll();
        H.DeleteAll();
    end;

    local procedure Links() T: Text
    var
        L: Record "Record Link";
    begin
        L.SetFilter(URL1, 'tfk:*');
        if L.FindSet() then
            repeat
                T += L.URL1 + '@' + Format(L."Record ID") + ' ';
            until L.Next() = 0;
    end;

    local procedure OtherCompany(): Text[30]
    var
        Company: Record Company;
    begin
        if not Company.Get('TFK OTHER') then begin
            Company.Name := 'TFK OTHER';
            Company.Insert();
        end;
        exit('TFK OTHER');
    end;

    [Test]
    procedure Temp_Rename_OtherCompany()
    var
        T: Record "TFK Host" temporary;
    begin
        Clear();
        T.ChangeCompany(OtherCompany());
        T."No." := 1;
        T.Insert();
        Link(T.RecordId(), 'o', OtherCompany());
        Link(T.RecordId(), 'h', CompanyName());
        T.Rename(2);
        Error(Links());
    end;
}
