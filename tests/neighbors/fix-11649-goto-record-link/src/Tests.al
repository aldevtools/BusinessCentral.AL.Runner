codeunit 79890 "NGL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Served_GoToRecord_SameCode()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_SameInt()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Int";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_SameText()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Text";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_SameOption()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Option";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_OtherCode()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('B');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure View_GoToRecord_SameCode()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenView();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure LineModified_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Line.Get(1);
        Line.Name := 'new';
        Line.Modify();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure BlankCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Row.ModifyAll("Code", '');
        Line.ModifyAll("Code", '');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure EditableSubform_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Editable";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure HostUpdatesPartAGR_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Upd AGR";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure HostUpdatesPartAGCR_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Upd AGCR";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure HostUpdatesItselfAGR_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Own Upd AGR";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure HostUpdatesItselfAGCR_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Own Upd AGCR";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure HostSavesPart_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Save AGR";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure FilterSetByHost_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Filter";
        Runs: Text;
    begin
        Seed('A');
        Line."No." := 2;
        Line."Code" := 'A';
        Line.Insert();
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure FlowField_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        FlowLine: Record "NGL Flow Line";
        Host: TestPage "NGL Doc Flow";
        Runs: Text;
    begin
        Seed('A');
        FlowLine."No." := 1;
        FlowLine."Code" := 'A';
        FlowLine.Insert();
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure TemporaryPart_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Temp Part";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure UpdatePropagationPart_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Propagation";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure RefreshOnActivateHost_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Refreshing";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure VisiblePart_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Visible";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GroupedPart_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Group";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure CalculatedHostField_SameCode()
    var
        Row: Record "NGL Calc Host";
        Line: Record "NGL Line";
        CalcRow: Record "NGL Calc Host";
        Host: TestPage "NGL Doc Calc";
        Runs: Text;
    begin
        Seed('A');
        CalcRow."No." := 1;
        CalcRow.Insert();
        CalcRow."No." := 2;
        CalcRow.Insert();
        Line."No." := 2;
        Line."Code" := 'A';
        Line.Insert();
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xxx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_ThreeRowsWalk_SameCode()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Row."No." := 3;
        Row."Code" := 'A';
        Row.Insert();
        Host.OpenEdit();
        Log.Take();
        Row.Get(3);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_CodePartTextHost()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code Name";
        Runs: Text;
    begin
        Seed('A');
        Row.Get(1);
        Row.Name := 'A';
        Row.Modify();
        Row.Get(2);
        Row.Name := 'A';
        Row.Modify();
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_TextPartCodeHost()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Name Code";
        Runs: Text;
    begin
        Seed('A');
        NameLines('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_Back()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Row.Get(1);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_SameRow()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(1);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_AfterHostWrite()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Writes";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.HostName.SetValue('new');
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_HostSavedEarlier()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Saved";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.HostName.SetValue('new');
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_AfterLinkWrite()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Writes";
        Runs: Text;
    begin
        Seed('A');
        Row.Get(2);
        Row."Code" := 'B';
        Row.Modify();
        AddLine(2, 'B');
        Host.OpenEdit();
        Host.HostCode.SetValue('B');
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_SameDecimal()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Dec";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_SameBigInteger()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Big";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_SameGuid()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Guid";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_SameEnum()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Enum";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_ZeroInt()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Int";
        Runs: Text;
    begin
        Seed('A');
        Row.ModifyAll(Num, 0);
        Line.ModifyAll(Num, 0);
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_ZeroOption()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Option";
        Runs: Text;
    begin
        Seed('A');
        Row.ModifyAll(Kind, 0);
        Line.ModifyAll(Kind, 0);
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_Caption()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Capt";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_TwoPartRows()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        AddLine(2, 'A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_PartOffFirstRow()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 30 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Host.Lines.Next();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        if Host.Lines."No.".AsInteger() <> 2 then
            Error('part stands on %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_PartAfterLast()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 30 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Host.Lines.Last();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        if Host.Lines."No.".AsInteger() <> 30 then
            Error('part stands on %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_PartAfterGoToKey()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 50 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Host.Lines.GoToKey(45);
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        if Host.Lines."No.".AsInteger() <> 45 then
            Error('part stands on %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure Served_Next_SameCode()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Host.Next();
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_Next_ManyRows()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 30 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Log.Take();
        Host.Next();
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToKey_SameCode()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Host.GoToKey(2);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_Filter_SameCode()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Host.Filter.SetFilter("No.", '2');
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_Next_SameInt()
    var
        Host: TestPage "NGL Doc Int";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Host.Next();
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToKey_PassedRows()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        AddHost(3);
        Host.OpenEdit();
        Log.Take();
        Host.GoToKey(3);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToKey_ManyPassedRows()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        AddHost(3);
        AddHost(4);
        AddHost(5);
        Host.OpenEdit();
        Log.Take();
        Host.GoToKey(5);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToKey_PassedRowOtherLink()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('B');
        AddHost(3);
        Host.OpenEdit();
        Log.Take();
        Host.GoToKey(3);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure GoToKey_Backward()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.Next();
        Log.Take();
        Host.GoToKey(1);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure Filter_Backward()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.Next();
        Log.Take();
        Host.Filter.SetFilter("No.", '1');
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure Next_Descending()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.Filter.Ascending(false);
        Host.First();
        Log.Take();
        Host.Next();
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure Filter_NonKeyField()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Row.Get(2);
        Row.Name := 'M';
        Row.Modify();
        Host.OpenEdit();
        Log.Take();
        Host.Filter.SetFilter(Name, 'M');
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure Next_NonKeyFilter()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.Filter.SetFilter(Name, 'N');
        Log.Take();
        Host.Next();
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure Next_AfterWrite()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.Name.SetValue('Z');
        Log.Take();
        Host.Next();
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure GoToKey_AfterWrite()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.Name.SetValue('Z');
        Log.Take();
        Host.GoToKey(2);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure GoToKey_Miss()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        AddHost(3);
        Host.OpenEdit();
        Log.Take();
        if Host.GoToKey(99) then
            Error('found');
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure GoToKey_FromSecondRow()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        AddHost(3);
        AddHost(4);
        Host.OpenEdit();
        Host.Next();
        Log.Take();
        Host.GoToKey(4);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure Previous_SameCode()
    var
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Host.Next();
        Log.Take();
        Host.Previous();
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure Served_Next_CaptionedPart()
    var
        Host: TestPage "NGL Doc Capt";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Host.Next();
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_ZeroDecimal()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Dec";
        Runs: Text;
    begin
        Seed('A');
        Row.ModifyAll(Ratio, 0);
        Line.ModifyAll(Ratio, 0);
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_ZeroEnum()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Enum";
        Runs: Text;
    begin
        Seed('A');
        Row.ModifyAll(Shape, "NGL Shape"::" ");
        Line.ModifyAll(Shape, "NGL Shape"::" ");
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_EmptyGuid()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Guid";
        Runs: Text;
        EmptyId: Guid;
    begin
        Seed('A');
        Row.ModifyAll(Id, EmptyId);
        Line.ModifyAll(Id, EmptyId);
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_SameDate()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Date";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs = '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_FactBoxCaption()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Box Capt";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_FactBoxGroup()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Box Group";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_PartMadeEditable()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Made Editable";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_HostMadeReadOnly()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Host ReadOnly";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_HostSetsPartEditable()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Sets Part";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> 'x' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_TwentyOnePartRows()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 21 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_FiftyPartRows()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 50 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_ManyRowsOneWritten()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 30 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Line.Get(1);
        Line.Name := 'new';
        Line.Modify();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_ManyRowsOneInsertedAmongShown()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 3 to 30 do
            AddLine(No, 'A');
        Host.OpenEdit();
        AddLine(2, 'A');
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_ManyRowsUnloadedOneDeleted()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 30 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Line.Get(25);
        Line.Delete();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_HostSetEditableInInit()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Host Init Editable";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_TwentyRowsHostWrite()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Writes";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 20 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Host.HostName.SetValue('new');
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_TwentyOneRowsHostWrite()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Writes";
        Runs: Text;
        No: Integer;
    begin
        Seed('A');
        for No := 2 to 21 do
            AddLine(No, 'A');
        Host.OpenEdit();
        Host.HostName.SetValue('new');
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs <> '' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Served_GoToRecord_PartSortedDescending()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        AddLine(2, 'A');
        Host.OpenEdit();
        Host.Lines.Filter.Ascending(false);
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        // The sorted subform reads again; the factbox is left alone.
        if Runs = '' then
            Error('the sorted part was left alone');
        Host.Close();
    end;

    [Test]
    procedure GoToRecord_PartRowsRolledBack()
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        AddLine(2, 'A');
        Commit();
        Host.OpenEdit();
        Line.Get(2);
        Line.Delete();
        Host.Lines.Filter.Ascending(false);
        Host.Lines.Filter.Ascending(true);
        asserterror Error('roll back');
        Log.Take();
        Row.Get(2);
        Host.GoToRecord(Row);
        Runs := Log.Take();
        if Runs = '' then
            Error('the parts were left alone');
        Host.Close();
    end;

    local procedure NameLines(Value: Text)
    var
        Line: Record "NGL Line";
    begin
        Line.ModifyAll(Name, Value);
    end;

    local procedure AddHost(No: Integer)
    var
        Row: Record "NGL Host";
    begin
        Row.Get(1);
        Row."No." := No;
        Row.Insert();
    end;

    local procedure AddLine(No: Integer; Value: Code[20])
    var
        Line: Record "NGL Line";
    begin
        Line.Init();
        Line."No." := No;
        Line."Code" := Value;
        Line.Insert();
    end;

    local procedure Seed(SecondCode: Code[20])
    var
        Row: Record "NGL Host";
        Line: Record "NGL Line";
        FlowLine: Record "NGL Flow Line";
        CalcRow: Record "NGL Calc Host";
    begin
        Row.DeleteAll();
        CalcRow.DeleteAll();
        Line.DeleteAll();
        FlowLine.DeleteAll();
        Row."No." := 1;
        Row.Name := 'N';
        Row.Num := 7;
        Row.Kind := Row.Kind::Draft;
        Row."Code" := 'A';
        Row.Ratio := 1.5;
        Row.Big := 7;
        Row.Id := '{11111111-1111-1111-1111-111111111111}';
        Row.Shape := Row.Shape::Round;
        Row.Day := 20260101D;
        Row.Insert();
        Row."No." := 2;
        Row."Code" := SecondCode;
        Row.Insert();
        Line."No." := 1;
        Line.Name := 'N';
        Line.Num := 7;
        Line.Kind := Line.Kind::Draft;
        Line."Code" := 'A';
        Line.Ratio := Row.Ratio;
        Line.Big := Row.Big;
        Line.Id := Row.Id;
        Line.Shape := Row.Shape;
        Line.Day := Row.Day;
        Line.Insert();
        if SecondCode <> 'A' then begin
            Line."No." := 2;
            Line."Code" := SecondCode;
            Line.Insert();
        end;
    end;

    var
        Log: Codeunit "NGL Log";
}
