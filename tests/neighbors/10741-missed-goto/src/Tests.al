codeunit 70430 "NB PF Tests"
{
    Subtype = Test;

    var
        Walker: Codeunit "NB PF Walker";

    local procedure Initialize(Rows: Integer)
    var
        HostRow: Record "NB PF Host Row";
        i: Integer;
    begin
        HostRow.DeleteAll();
        for i := 1 to Rows do begin
            HostRow.Code := 'A' + Format(i);
            HostRow.Insert();
        end;
        Walker.Take();
    end;

    [Test]
    procedure Miss_GoToKey_OneRow()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Moved := Host.GoToKey('ZZ');
        Log := Walker.Take();
        Host.Close();
        Error('%1 %2 || %3', Moved, Log, Walker.Take());
    end;

    [Test]
    procedure Miss_GoToRecord_OneRow()
    var
        Host: TestPage "NB PF First Card";
        Missing: Record "NB PF Host Row";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Missing.Code := 'ZZ';
        Moved := Host.GoToRecord(Missing);
        Log := Walker.Take();
        Host.Close();
        Error('%1 %2 || %3', Moved, Log, Walker.Take());
    end;

    [Test]
    procedure Miss_GoToKey_CardOpenEdit()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Moved := Host.GoToKey('ZZ');
        Log := Walker.Take();
        Host.Close();
        Error('%1 %2 || %3', Moved, Log, Walker.Take());
    end;

    [Test]
    procedure Miss_GoToKey_TwoRows()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(2);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Moved := Host.GoToKey('ZZ');
        Log := Walker.Take();
        Host.Close();
        Error('%1 %2 || %3', Moved, Log, Walker.Take());
    end;

    [Test]
    procedure Miss_GoToRecord_TwoRows()
    var
        Host: TestPage "NB PF First Card";
        Missing: Record "NB PF Host Row";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(2);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Missing.Code := 'ZZ';
        Moved := Host.GoToRecord(Missing);
        Log := Walker.Take();
        Host.Close();
        Error('%1 %2 || %3', Moved, Log, Walker.Take());
    end;

    [Test]
    procedure Miss_AfterHostFilter()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Host.Filter.SetFilter(Code, 'A1');
        Walker.Take();
        Moved := Host.GoToKey('ZZ');
        Error('%1 %2', Moved, Walker.Take());
    end;

    [Test]
    procedure Miss_AfterSecondHostRow()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First Card";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        HostRow.Code := 'B1';
        HostRow.Insert();
        Moved := Host.GoToKey('ZZ');
        Log := Walker.Take();
        Host.Close();
        Error('%1 %2 || %3', Moved, Log, Walker.Take());
    end;

    [Test]
    procedure First_AfterHostRowsDeleted()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First Card";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        HostRow.DeleteAll();
        Moved := Host.First();
        Log := Walker.Take();
        Host.Close();
        Error('%1 %2 || %3', Moved, Log, Walker.Take());
    end;

    [Test]
    procedure Miss_LowercaseKeyReadsNothing()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Moved := Host.GoToKey('zz');
        Log := Walker.Take();
        Host.Close();
        Error('%1 %2 || %3', Moved, Log, Walker.Take());
    end;
}
