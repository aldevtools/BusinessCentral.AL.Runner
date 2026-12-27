codeunit 78700 "UTK Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Setup(Op: Integer)
    var
        Row: Record "UTK Row";
        TriggerRow: Record "UTK Trigger Row";
        SubRow: Record "UTK Sub Row";
        ExtRow: Record "UTK Ext Row";
        Cfg: Record "UTK Cfg";
        I: Integer;
    begin
        Row.DeleteAll();
        TriggerRow.DeleteAll();
        SubRow.DeleteAll();
        ExtRow.DeleteAll();
        Cfg.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Name := 'N' + Format(I);
            Row.Insert();
            TriggerRow.Id := I;
            TriggerRow.Name := 'N' + Format(I);
            TriggerRow.Insert();
            SubRow.Id := I;
            SubRow.Name := 'N' + Format(I);
            SubRow.Insert();
            ExtRow.Id := I;
            ExtRow.Name := 'N' + Format(I);
            ExtRow.Insert();
        end;
        Cfg.Id := 1;
        Cfg.Op := Op;
        Cfg.Insert();
    end;

    local procedure Rows(): Text
    var
        Row: Record "UTK Row";
        Result: Text;
    begin
        if Row.FindSet() then
            repeat
                Result += Format(Row.Id) + '/' + Row.Name + ',';
            until Row.Next() = 0;
        exit(Result);
    end;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got %1, wanted %2', Actual, Wanted);
    end;

    local procedure ListGo(Op: Integer)
    var
        TP: TestPage "UTK List";
        Cfg: Record "UTK Cfg";
        Shown: Text;
    begin
        Setup(Op);
        TP.OpenView();
        TP.Go.Invoke();
        Cfg.Get(1);
        Shown := TP.Id.Value() + '/' + TP.Name.Value() + ' rec=' + Format(Cfg.RecAfter);
        TP.Next();
        Expect(Shown + ' next=' + TP.Id.Value() + '/' + TP.Name.Value() + ' db=' + Rows(),
          '1/N1 rec=1 next=2/N2 db=1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure KeyOfAnotherRow()
    begin
        ListGo(1);
    end;

    [Test]
    procedure KeyOfAnotherRowCommitted()
    var
        TP: TestPage "UTK List";
    begin
        Setup(1);
        Commit();
        TP.OpenEdit();
        TP.Go.Invoke();
        Expect(Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure KeyOfNoRow()
    begin
        ListGo(2);
    end;

    [Test]
    procedure EmptyKey()
    begin
        ListGo(3);
    end;

    [Test]
    procedure KeyAndName()
    begin
        ListGo(4);
    end;

    [Test]
    procedure NameOnly()
    begin
        ListGo(5);
    end;

    [Test]
    procedure RenameByCode()
    begin
        ListGo(6);
    end;

    [Test]
    procedure ModifyByCodeThenKey()
    begin
        ListGo(7);
    end;

    [Test]
    procedure ShownRowModifiedByOtherVarThenKey()
    begin
        ListGo(8);
    end;

    [Test]
    procedure SaveRecordInsteadOfUpdate()
    begin
        ListGo(9);
    end;

    [Test]
    procedure RecGetOfAnotherRow()
    begin
        ListGo(10);
    end;

    [Test]
    procedure NavigatePageKeyOfAnotherRow()
    var
        TP: TestPage "UTK Navigate";
    begin
        Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Expect(Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure CardKeyOfAnotherRow()
    var
        TP: TestPage "UTK Card";
    begin
        Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Expect(Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure PartKeyOfAnotherRow()
    var
        TP: TestPage "UTK Host";
    begin
        Setup(0);
        TP.OpenView();
        TP.Lines.Go.Invoke();
        Expect(Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure TableWithOnModify()
    var
        TP: TestPage "UTK Trigger List";
        Row: Record "UTK Trigger Row";
    begin
        Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Row.Get(3);
        Expect(Row.Name, 'N3');
    end;

    [Test]
    procedure TableWithSubscriber()
    var
        TP: TestPage "UTK Sub List";
        Row: Record "UTK Sub Row";
    begin
        Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Row.Get(3);
        Expect(Row.Name, 'N3');
    end;

    [Test]
    procedure TableWithExtension()
    var
        TP: TestPage "UTK Ext Table List";
        Row: Record "UTK Ext Row";
    begin
        Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Row.Get(3);
        Expect(Row.Name, 'N3');
    end;

    [Test]
    procedure PageWithOnModifyRecord()
    var
        TP: TestPage "UTK OnModify List";
    begin
        Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Expect(Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure TemporarySource()
    var
        TP: TestPage "UTK Temp List";
    begin
        Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        TP.Next();
        Expect(TP.Id.Value() + '/' + TP.Name.Value(), '2/N2');
    end;
}
