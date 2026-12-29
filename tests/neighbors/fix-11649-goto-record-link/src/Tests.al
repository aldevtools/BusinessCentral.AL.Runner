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
    procedure GoToRecord_SameFlag()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Flag";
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
    procedure GoToRecord_SameTwoEntries()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Two";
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
    procedure GoToKey_SameCode()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.GoToKey(2);
        Runs := Log.Take();
        if Runs <> 'xx' then
            Error('part runs [%1]', Runs);
        Host.Close();
    end;

    [Test]
    procedure Next_SameCode()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code";
        Runs: Text;
    begin
        Seed('A');
        Host.OpenEdit();
        Log.Take();
        Row.Get(2);
        Host.Next();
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
    procedure GroupedPart_SameCode()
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
        if Runs <> 'x' then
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
    procedure ThreeRowsWalk_SameCode()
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
        if Runs <> 'xxxx' then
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
    procedure GoToRecord_HostCaseOnly()
    var
        Row: Record "NGL Host";
        Host: TestPage "NGL Doc Code Name";
        Runs: Text;
    begin
        Seed('A');
        Row.Get(1);
        Row.Name := 'a';
        Row.Modify();
        Row.Get(2);
        Row.Name := 'A';
        Row.Modify();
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

    local procedure NameLines(Value: Text)
    var
        Line: Record "NGL Line";
    begin
        Line.ModifyAll(Name, Value);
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
        Row.Insert();
        Row."No." := 2;
        Row."Code" := SecondCode;
        Row.Insert();
        Line."No." := 1;
        Line.Name := 'N';
        Line.Num := 7;
        Line.Kind := Line.Kind::Draft;
        Line."Code" := 'A';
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
