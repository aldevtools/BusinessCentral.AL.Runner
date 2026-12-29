codeunit 78442 "CRD Sheet Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "CRD Row";
        Host: Record "CRD Host";
        Observer: Codeunit "Probe Observer"; // global: a `_More` test reads the rest of a cut observation from it
        Log: Codeunit "CRD Log";
        i: Integer;

    [Test]
    procedure Sheet_View_NextPastEnd()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; calls=; at=; close=Q X');
    end;

    [Test]
    procedure Sheet_View_NextPastEnd_First()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; first=Yes; calls=; at=A; close=GA QA XA');
    end;

    [Test]
    procedure SheetNew_View_NextPastEnd()
    var
        P: TestPage "CRD Sheet New";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; calls=W; at=; close=Q X');
    end;

    [Test]
    procedure SheetNew_View_NextPastEnd_First()
    var
        P: TestPage "CRD Sheet New";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; first=Yes; calls=W; at=A; close=GA QA XA');
    end;

    [Test]
    procedure SheetNoIns_View_NextPastEnd()
    var
        P: TestPage "CRD Sheet NoIns";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=No; calls=; at=C; close=GC QC XC');
    end;

    [Test]
    procedure SheetNoIns_View_NextPastEnd_First()
    var
        P: TestPage "CRD Sheet NoIns";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=No; first=Yes; calls=; at=A; close=QA XA');
    end;

    [Test]
    procedure Sheet_View_NextToLast()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; calls=; at=C; close=GC QC XC');
    end;

    [Test]
    procedure Sheet_View_NextPastEnd_Previous()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('previous', Format(P.Previous()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; previous=Yes; calls=; at=C; close=GC QC XC');
    end;

    [Test]
    procedure Sheet_View_NextPrevious()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('previous', Format(P.Previous()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; previous=Yes; calls=; at=A; close=QA XA');
    end;

    [Test]
    procedure Sheet_View_First()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; first=Yes; calls=; at=A; close=QA XA');
    end;

    [Test]
    procedure Sheet_View_Last()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; last=Yes; calls=; at=C; close=GC QC XC');
    end;

    [Test]
    procedure Sheet_View_Last_First()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; last=Yes; first=Yes; calls=; at=A; close=GA QA XA');
    end;

    [Test]
    procedure Sheet_Edit_NextPastEnd()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; calls=; at=; close=Q X');
    end;

    [Test]
    procedure Sheet_Edit_NextPastEnd_First()
    var
        P: TestPage "CRD Sheet G";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; first=Yes; calls=; at=A; close=GA QA XA');
    end;

    [Test]
    procedure List_Edit_NextPastEnd()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; calls=; at=; close=Q X');
    end;

    [Test]
    procedure List_Edit_NextPastEnd_First()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; next=Yes; next=Yes; first=Yes; calls=; at=A; close=GA QA XA');
    end;

    [Test]
    procedure List_Edit_Last_First()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; last=Yes; first=Yes; calls=; at=A; close=GA QA XA');
    end;

    local procedure Seed()
    begin
        Observer.Discard();
        Row.DeleteAll();
        Host.DeleteAll();
        AddRow('A', 'H1');
        AddRow('B', 'H1');
        AddRow('C', 'H1');
        AddHost('H1');
        AddHost('H2');
        Log.Take();
    end;

    local procedure AddRow(No: Code[10]; HostNo: Code[10])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := 'n' + No;
        Row."Host No." := HostNo;
        Row.Insert();
    end;

    local procedure AddHost(No: Code[10])
    begin
        Host.Init();
        Host."No." := No;
        Host.Insert();
    end;
}
