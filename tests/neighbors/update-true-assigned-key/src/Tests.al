codeunit 78702 "UTK Lib"
{
    procedure Setup(Op: Integer)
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

    procedure Rows(): Text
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

    procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got %1, wanted %2', Actual, Wanted);
    end;

    procedure ListGo(Op: Integer)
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
}

// The shapes the rule serves.
codeunit 78700 "UTK Served Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "UTK Lib";

    [Test]
    procedure KeyOfAnotherRow()
    begin
        Lib.ListGo(1);
    end;

    [Test]
    procedure KeyOfAnotherRowCommitted()
    var
        TP: TestPage "UTK List";
    begin
        Lib.Setup(1);
        Commit();
        TP.OpenEdit();
        TP.Go.Invoke();
        Lib.Expect(Lib.Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure KeyOfNoRow()
    begin
        Lib.ListGo(2);
    end;

    [Test]
    procedure EmptyKey()
    begin
        Lib.ListGo(3);
    end;

    [Test]
    procedure NavigatePageKeyOfAnotherRow()
    var
        TP: TestPage "UTK Navigate";
    begin
        Lib.Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Lib.Expect(Lib.Rows(), '1/N1,2/N2,3/N3,');
    end;
}

// The shapes that keep main's answer.
codeunit 78701 "UTK Kept Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "UTK Lib";

    [Test]
    procedure KeyAndName()
    begin
        Lib.ListGo(4);
    end;

    [Test]
    procedure NameOnly()
    begin
        Lib.ListGo(5);
    end;

    [Test]
    procedure RenameByCode()
    begin
        Lib.ListGo(6);
    end;

    [Test]
    procedure ModifyByCodeThenKey()
    begin
        Lib.ListGo(7);
    end;

    [Test]
    procedure ShownRowModifiedByOtherVarThenKey()
    begin
        Lib.ListGo(8);
    end;

    [Test]
    procedure SaveRecordInsteadOfUpdate()
    begin
        Lib.ListGo(9);
    end;

    [Test]
    procedure RecGetOfAnotherRow()
    begin
        Lib.ListGo(10);
    end;

    [Test]
    procedure CardKeyOfAnotherRow()
    var
        TP: TestPage "UTK Card";
    begin
        Lib.Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Lib.Expect(Lib.Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure PartKeyOfAnotherRow()
    var
        TP: TestPage "UTK Host";
    begin
        Lib.Setup(0);
        TP.OpenView();
        TP.Lines.Go.Invoke();
        Lib.Expect(Lib.Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure TableWithOnModify()
    var
        TP: TestPage "UTK Trigger List";
        Row: Record "UTK Trigger Row";
    begin
        Lib.Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Row.Get(3);
        Lib.Expect(Row.Name, 'N3');
    end;

    [Test]
    procedure TableWithSubscriber()
    var
        TP: TestPage "UTK Sub List";
        Row: Record "UTK Sub Row";
    begin
        Lib.Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Row.Get(3);
        Lib.Expect(Row.Name, 'N3');
    end;

    [Test]
    procedure TableWithExtension()
    var
        TP: TestPage "UTK Ext Table List";
        Row: Record "UTK Ext Row";
    begin
        Lib.Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Row.Get(3);
        Lib.Expect(Row.Name, 'N3');
    end;

    [Test]
    procedure PageWithOnModifyRecord()
    var
        TP: TestPage "UTK OnModify List";
    begin
        Lib.Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        Lib.Expect(Lib.Rows(), '1/N1,2/N2,3/N3,');
    end;

    [Test]
    procedure TemporarySource()
    var
        TP: TestPage "UTK Temp List";
    begin
        Lib.Setup(0);
        TP.OpenView();
        TP.Go.Invoke();
        TP.Next();
        Lib.Expect(TP.Id.Value() + '/' + TP.Name.Value(), '2/N2');
    end;
}
