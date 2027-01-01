codeunit 70506 "NB KR Tests"
{
    Subtype = Test;

    var
        Walker: Codeunit "NB KR Walker";

    local procedure Initialize(Rows: Integer; KeepRows: Boolean)
    var
        HostRow: Record "NB KR Host Row";
        i: Integer;
    begin
        HostRow.DeleteAll();
        for i := 1 to Rows do begin
            HostRow.Code := 'A' + Format(i);
            HostRow.Insert();
        end;
        Walker.SetAsk(0, false, KeepRows);
        Walker.Take();
    end;

    [Test]
    procedure Measured_CardOpenView()
    var
        Host: TestPage "NB KR Card";
        Log: Text;
    begin
        Initialize(1, true);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        Walker.Take();
        Host.Close();
        Error('close [%2] open %1', Log, Walker.Take());
    end;

    [Test]
    procedure RowsEmptied()
    var
        Host: TestPage "NB KR Card";
        Log: Text;
    begin
        Initialize(1, false);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        Walker.Take();
        Host.Close();
        Error('close [%2] open %1', Log, Walker.Take());
    end;

    [Test]
    procedure CardOpenEdit()
    var
        Host: TestPage "NB KR Card";
        Log: Text;
    begin
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Walker.Take();
        Walker.Take();
        Host.Close();
        Error('close [%2] open %1', Log, Walker.Take());
    end;

    [Test]
    procedure ListPlusOpenView()
    var
        Host: TestPage "NB KR Plus";
        Log: Text;
    begin
        Initialize(1, true);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        Walker.Take();
        Host.Close();
        Error('close [%2] open %1', Log, Walker.Take());
    end;

    [Test]
    procedure TwoHostRows()
    var
        Host: TestPage "NB KR Card";
        Log: Text;
    begin
        Initialize(2, true);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        Walker.Take();
        Host.Close();
        Error('close [%2] open %1', Log, Walker.Take());
    end;

    [Test]
    procedure PartNextBeforeClose()
    var
        Host: TestPage "NB KR Card";
        Log: Text;
    begin
        Initialize(1, true);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        if Host.Lines.Next() then;
        Walker.Take();
        Host.Close();
        Error('close [%2] open %1', Log, Walker.Take());
    end;

    [Test]
    procedure HostFirstBeforeClose()
    var
        Host: TestPage "NB KR Card";
        Log: Text;
    begin
        Initialize(1, true);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        if Host.First() then;
        Walker.Take();
        Host.Close();
        Error('close [%2] open %1', Log, Walker.Take());
    end;

    [Test]
    procedure OnOpenPageFindLast()
    var
        Host: TestPage "NB KR Last Card";
        Log: Text;
    begin
        Initialize(1, true);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        Walker.Take();
        Host.Close();
        Error('close [%2] open %1', Log, Walker.Take());
    end;
}
