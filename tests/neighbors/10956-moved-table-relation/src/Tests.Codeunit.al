codeunit 50150 "NB Moved Relation Tests"
{
    Subtype = Test;

    [Test]
    procedure TwinOfTheLiveTableFindsTheLiveTable()
    var
        T: Record "NB Twin";
        S: Record "NB Source";
    begin
        T.Code := 'A';
        T.Insert();
        S.Id := 1;
        S.Insert();
        S.CalcFields(TwinCount);
    end;

    [Test]
    procedure MovedFieldNamesAMovedTable()
    var
        S: Record "NB Source";
    begin
        S.Id := 2;
        S.MovedField := 'M';
        S.Insert();
    end;

    [Test]
    procedure QualifiedNameOfAMovedTable()
    var
        Q: Record NbNs."NB Moved Qualified";
    begin
        Q.Code := 'Q';
        Q.Insert();
    end;

    [Test]
    procedure MovedTableWithoutMovedToAndPendingTableKeepMainsResult()
    var
        N: Record "NB No MovedTo";
        P: Record "NB Pending";
    begin
        N.Code := 'N';
        N.Insert();
        P.Code := 'P';
        P.Insert();
    end;

    [Test]
    procedure MovedFieldTriggerNamesAMovedTable()
    var
        S: Record "NB Source";
    begin
        S.Id := 3;
        S.Validate(MovedField, 'V');
        S.Insert();
    end;

    [Test]
    procedure MovedHostNamesAMovedTableInItsProcedure()
    var
        H: Record "NB Moved Host";
        T: Record "NB Moved Target";
    begin
        T.Code := 'H';
        T := H.Roundtrip(T);
    end;

    [Test]
    procedure QualifiedNameOfAMovedTableOverAnUnseenLiveTable()
    var
        F: Record NbFlag."NB Flag Row";
    begin
        F.Code := 'F';
        F.Insert();
    end;
}
