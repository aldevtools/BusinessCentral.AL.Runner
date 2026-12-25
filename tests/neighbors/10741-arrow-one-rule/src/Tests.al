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

    local procedure WindowFromDay31() Result: Text
    var
        Day: Integer;
    begin
        Result := 'R31;';
        for Day := 32 to 50 do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'R31;';
        for Day := 30 downto 11 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
    end;

    // The log of the call and of the close after it, as BC reads them (probe PR 2747).
    local procedure ExpectLogs(CallLog: Text; Want: Text; CloseLog: Text; CloseWant: Text)
    begin
        if (CallLog <> Want) or (CloseLog <> CloseWant) then
            Error('call %1 close %2', CallLog, CloseLog);
    end;

    local procedure StepUpFromNine() Result: Text
    var
        Day: Integer;
    begin
        for Day := 9 downto 1 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'N(-1)=0:1;';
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
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Host.Lines.Next();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, '', Walker.Take(), 'R31;');
    end;

    [Test]
    procedure After_PartPrevious()
    var
        Host: TestPage "NB PF First Card";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Host.Lines.Previous();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, '', Walker.Take(), 'R29;');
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
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Host.Lines.First();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, 'R30;R10;' + StepUpFromNine(), Walker.Take(), '');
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
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Next();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, '', Walker.Take(), 'R30;');
    end;

    [Test]
    procedure After_HostLast()
    var
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Last();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, 'U(G);R30;F(=>)=Y:30;' + WindowFromDay30(), Walker.Take(), 'R30;');
    end;

    [Test]
    procedure After_HostPreviousNo()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Previous();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, '', Walker.Take(), 'R30;');
    end;

    // Probe PR 2768: the host's landed moves refill the part, its moves that answer No read nothing.
    [Test]
    procedure After_HostFirst()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.First();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, 'U(G);R30;F(=>)=Y:30;' + WindowFromDay30(), Walker.Take(), 'R30;');
    end;

    [Test]
    procedure After_HostGoToRecord()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        HostRow.Code := 'A1';
        Host.GoToRecord(HostRow);
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, 'U(G);R30;F(=>)=Y:30;' + WindowFromDay30(), Walker.Take(), 'R30;');
    end;

    [Test]
    procedure After_HostGoToKey()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.GoToKey('A1');
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, 'U(G);R30;F(=>)=Y:30;' + WindowFromDay30(), Walker.Take(), 'R30;');
    end;

    [Test]
    procedure After_HostNextTwice()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Next();
        Host.Next();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, '', Walker.Take(), 'R30;');
    end;

    [Test]
    procedure After_HostTypeCode()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Code.SetValue('A1');
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, '', Walker.Take(), 'R30;');
    end;

    [Test]
    procedure After_PartNextThenOK()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Lines.Next();
        Walker.Take();
        Host.OK().Invoke();
        CallLog := Walker.Take();
        ExpectLogs(CallLog, 'R31;', '', '');
    end;

    [Test]
    procedure After_PartNextThenHostNext()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Lines.Next();
        Walker.Take();
        Host.Next();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, '', Walker.Take(), 'R31;');
    end;

    [Test]
    procedure After_PartNextThenHostFirst()
    var
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Lines.Next();
        Walker.Take();
        Host.First();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, 'U(G);R31;F(=>)=Y:31;' + WindowFromDay31(), Walker.Take(), 'R31;');
    end;

    [Test]
    procedure After_HostNextThenPartNext()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Next();
        Host.Lines.Next();
        CallLog := Walker.Take();
        Host.Close();
        ExpectLogs(CallLog, '', Walker.Take(), 'R31;');
    end;

    // A host GoToRecord that answers No was not measured on these cells.
    [Test]
    procedure After_HostGoToRecordMissing()
    var
        HostRow: Record "NB PF Host Row";
        Host: TestPage "NB PF First ListPlus";
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenEdit();
        HostRow.Code := 'ZZ';
        Moved := Host.GoToRecord(HostRow);
        Host.Close();
    end;

    // Another value than the field holds was not measured.
    [Test]
    procedure After_HostTypeOtherCode()
    var
        Host: TestPage "NB PF First ListPlus";
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Code.SetValue('B');
        Host.Close();
    end;

    [Test]
    procedure After_HostGoToKeyMissing()
    var
        Host: TestPage "NB PF First ListPlus";
        Moved: Boolean;
    begin
        Initialize(1);
        Host.OpenEdit();
        Moved := Host.GoToKey('ZZ');
        Host.Close();
    end;

    [Test]
    procedure After_HostOk()
    var
        Host: TestPage "NB PF First Card";
        CallLog: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Walker.Take();
        Host.OK().Invoke();
        // OK closes the host: its log is the close's.
        CallLog := Walker.Take();
        ExpectLogs(CallLog, 'R30;', '', '');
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

    [Test]
    procedure Body_Empty_CardOpenView()
    var
        Host: TestPage "NB PF Empty Card";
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
    procedure Body_Empty_CardOpenView_PartNext()
    var
        Host: TestPage "NB PF Empty Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Lines.Next();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Body_ClearedRec_Card()
    var
        Host: TestPage "NB PF Cleared Card";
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
    procedure Rows_Four_CardOpenView_FindFirst()
    var
        Host: TestPage "NB PF First Card";
        Log: Text;
    begin
        Initialize(4);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Route_CardOpenEdit_PartNext()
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
        Host.Lines.Next();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Route_CardOpenEdit_HostOk()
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
        Host.OK().Invoke();
        Host.OpenEdit();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Body_Assigned_Card()
    var
        Host: TestPage "NB PF Assigned Card";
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
    procedure Body_Changed_Card()
    var
        Host: TestPage "NB PF Changed Card";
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
    procedure Body_Marked_Card()
    var
        Host: TestPage "NB PF Marked Card";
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
    procedure Body_Updated_Card()
    var
        Host: TestPage "NB PF Updated Card";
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
    procedure Host_AskSet_CardOpenEdit()
    var
        Host: TestPage "NB PF Kept Card";
        Log: Text;
    begin
        Initialize(1);
        Walker.SetAsk(1, false, false);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Host_AskSet_ListPlusOpenView()
    var
        Host: TestPage "NB PF Kept ListPlus";
        Log: Text;
    begin
        Initialize(1);
        Walker.SetAsk(1, false, false);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Own_Update_CardOpenEdit()
    var
        Host: TestPage "NB PF Updated Card";
        Log: Text;
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Own_Update_CardOpenView_TwoRows()
    var
        Host: TestPage "NB PF Updated Card";
        Log: Text;
    begin
        Initialize(2);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Kept_UpdateTrue_CardOpenEdit()
    var
        Host: TestPage "NB PF Kept Card";
        Log: Text;
    begin
        Initialize(1);
        Walker.SetAsk(1, true, false);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Log := Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;

    [Test]
    procedure Kept_UpdateTrue_ListPlusOpenView()
    var
        Host: TestPage "NB PF Kept ListPlus";
        Log: Text;
    begin
        Initialize(1);
        Walker.SetAsk(1, true, false);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Log := Walker.Take();
        Host.Close();
        Error('%1 || %2', Log, Walker.Take());
    end;
}
