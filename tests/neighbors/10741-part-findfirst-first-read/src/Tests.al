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

    local procedure WindowFromDay30() Result: Text
    var
        Day: Integer;
    begin
        Result := 'R30;';
        for Day := 31 to 49 do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'R30;';
        for Day := 29 downto 10 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
    end;

    [Test]
    procedure Cell_CardOpenView_FindFirst()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        if Log <> '30|O28;U(G);F(=>)=Y:30;' + WindowFromDay30() + 'R30;F(=>)=Y:30;' + WindowFromDay30() then
            Error('open %1', Log);
        Host.Close();
        Log := Walker.Take();
        if Log <> 'R30;' then
            Error('close %1', Log);
    end;

    [Test]
    procedure Cell_ListPlusOpenEdit_FindFirst()
    var
        Host: TestPage "NB PF First ListPlus";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        if Log <> '30|O28;U(G);F(=>)=Y:30;' + WindowFromDay30() + 'R30;F(=>)=Y:30;' + WindowFromDay30() then
            Error('open %1', Log);
        Host.Close();
        Log := Walker.Take();
        if Log <> 'R30;' then
            Error('close %1', Log);
    end;

    [Test]
    procedure Cell_CardOpenView_GetDay29()
    var
        Host: TestPage "NB PF Get Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        if Log <> '30|O29;U(G);F(=>)=Y:30;' + WindowFromDay30() + 'R30;F(=>)=Y:30;' + WindowFromDay30() then
            Error('open %1', Log);
        Host.Close();
        Log := Walker.Take();
        if Log <> 'R30;' then
            Error('close %1', Log);
    end;

    [Test]
    procedure Route_CardOpenEdit_FindFirst()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Route_ListPlusOpenView_FindFirst()
    var
        Host: TestPage "NB PF First ListPlus";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Route_CardOpenEdit_GetDay29()
    var
        Host: TestPage "NB PF Get Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Route_ListPlusOpenEdit_GetDay29()
    var
        Host: TestPage "NB PF Get ListPlus";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Rows_Two_ListPlusOpenEdit_FindFirst()
    var
        Host: TestPage "NB PF First ListPlus";
        Log: Text;
    begin
        Initialize(2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Body_FindLast()
    var
        Host: TestPage "NB PF Last Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Body_GetDay28()
    var
        Host: TestPage "NB PF Get28 Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Extended_Part()
    var
        Host: TestPage "NB PF Ext Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Host_AsksTwice()
    var
        Host: TestPage "NB PF Ask Twice Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Host_NoAsk()
    var
        Host: TestPage "NB PF No Ask Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_PartNext()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Lines.Next();
        Log += '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_PartPrevious()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Lines.Previous();
        Log += '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_PartLast()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Lines.Last();
        Log += '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_PartFirst()
    var
        Host: TestPage "NB PF Get Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Lines.First();
        Log += '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_PartGoToKey()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Lines.GoToKey(Walker.DayOf(31));
        Log += '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_HostNext()
    var
        Host: TestPage "NB PF First ListPlus";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Next();
        Log += '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_HostLast()
    var
        Host: TestPage "NB PF First ListPlus";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Last();
        Log += '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_HostOk()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.OK().Invoke();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure After_PartNextThenHostClose_Control()
    var
        Host: TestPage "NB PF First Card";
    begin
        Initialize(1);
        Host.OpenView();
        Host.Lines.Next();
        if Host.Lines."Day No.".Value() <> '31' then
            Error('part on %1', Host.Lines."Day No.".Value());
        Host.Close();
    end;
}
