codeunit 50101 "ONR Served"
{
    Subtype = Test;

    [Test]
    procedure Served_LPContent()
    var
        P: TestPage "ONR H1";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 1 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_LPFactBox()
    var
        P: TestPage "ONR H2";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_LPFactBoxRO()
    var
        P: TestPage "ONR H3";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_LPFactBoxTrace()
    var
        P: TestPage "ONR H4";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_ListFactBoxRO()
    var
        P: TestPage "ONR H5";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_TriggerSubset_HostOpenPageOnly()
    var
        P: TestPage "ONR H6";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_Visible_OfThePart()
    var
        P: TestPage "ONR H7";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if not P.Lines.Visible() then Error('hidden');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_CloseOnly_Content()
    var
        P: TestPage "ONR H8";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_HostAction_NotInvoked()
    var
        P: TestPage "ONR H9";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_HostValidateField_NotTyped()
    var
        P: TestPage "ONR H10";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_HostVariableField()
    var
        P: TestPage "ONR H11";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_HostSystemPartBeside()
    var
        P: TestPage "ONR H12";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_PartControlCaption()
    var
        P: TestPage "ONR H13";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Served_LinkFieldInPartKey()
    var
        P: TestPage "ONR H14";
        H: Record "ONR Host";
        L: Record "ONR Line Keyed";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        if P.Lines.CodeCtl.Value() <> 'B1' then Error('row %1', P.Lines.CodeCtl.Value());
        if P.NoCtl.Value() <> '' then Error('key');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;
}
codeunit 50100 "ONR Unchanged"
{
    Subtype = Test;

    [Test]
    procedure Unchanged_Worksheet_FactBox_Close()
    var
        P: TestPage "ONR U Worksheet";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Unchanged_Worksheet_FactBox_PartRead()
    var
        P: TestPage "ONR U Worksheet";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Unchanged_Worksheet_FactBox_HostSetValue()
    var
        P: TestPage "ONR U Worksheet";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.NameCtl.SetValue('x');
        P.Close();
    end;

    [Test]
    procedure Unchanged_Card_FactBox_Close()
    var
        P: TestPage "ONR U Card";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Unchanged_Card_FactBox_PartRead()
    var
        P: TestPage "ONR U Card";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Unchanged_Card_FactBox_HostSetValue()
    var
        P: TestPage "ONR U Card";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.NameCtl.SetValue('x');
        P.Close();
    end;

    [Test]
    procedure Unchanged_Document_FactBox_Close()
    var
        P: TestPage "ONR U Document";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Unchanged_Document_FactBox_PartRead()
    var
        P: TestPage "ONR U Document";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Unchanged_Document_FactBox_HostSetValue()
    var
        P: TestPage "ONR U Document";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.NameCtl.SetValue('x');
        P.Close();
    end;
}
codeunit 50298 "ONR Calls"
{
    Subtype = Test;

    [Test]
    procedure Call_PageFirst()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.First();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PageLast()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Last();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PageNext()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Next();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PageNew()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.New();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PageGoToKey()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.GoToKey('A');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PageCaption()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if P.Caption() = '' then;
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PageEditable()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if P.Editable() then;
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PageFilter()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Filter.SetFilter("No.", 'A');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PageValidationErrorCount()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if P.ValidationErrorCount() = 0 then;
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_HostSetValue()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.NameCtl.SetValue('x');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_HostAssertEquals()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.NameCtl.AssertEquals('');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_HostVisible()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if P.NameCtl.Visible() then;
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_HostEditable()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if P.NameCtl.Editable() then;
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_HostActivate()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.NameCtl.Activate();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_OkInvoke()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.OK().Invoke();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_ActionInvoke()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Act.Invoke();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_ActionEnabled()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if P.Act.Enabled() then;
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PartNext()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if P.Lines.Next() then;
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PartLast()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.Last();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PartNew()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.New();
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PartFilter()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.Filter.SetFilter("Code", 'B1');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PartFieldVisible()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        if P.Lines.CodeCtl.Visible() then;
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PartFieldSetValue()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.CodeCtl.SetValue('Z');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;

    [Test]
    procedure Call_PartFieldAssertEquals()
    var
        P: TestPage "ONR Calls";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.CodeCtl.AssertEquals('B1');
        P.Close();
        if H.Count() <> 0 then
            Error('hosts %1', H.Count());
    end;
}
codeunit 50297 "ONR Gate"
{
    Subtype = Test;

    [Test]
    procedure Gate_ListFactBoxEditable()
    var
        P: TestPage "ONR R1";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_ListContent()
    var
        P: TestPage "ONR R2";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_ContentReadOnly()
    var
        P: TestPage "ONR R3";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_PartEditableFalseAlone()
    var
        P: TestPage "ONR R4";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_KeyTwoFields()
    var
        P: TestPage "ONR R5";
        H: Record "ONR Host Two";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_KeyInteger()
    var
        P: TestPage "ONR R6";
        H: Record "ONR Host Int";
        L: Record "ONR Line Int";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := 0;
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_KeyText()
    var
        P: TestPage "ONR R7";
        H: Record "ONR Host Text";
        L: Record "ONR Line Text";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_KeyNotBlankAtOpen()
    var
        P: TestPage "ONR R8";
        H: Record "ONR Host Init";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := 'X';
        L.Insert();
        P.OpenNew();
        if P.Lines.First() then Error('rows for key %1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure Gate_OnNewRecordSetsKey()
    var
        P: TestPage "ONR R30";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_OnInsertSetsKey()
    var
        P: TestPage "ONR R9";
        H: Record "ONR Host Numbered";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_OnInsertFails()
    var
        P: TestPage "ONR R10";
        H: Record "ONR Host Fails";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_HostOnInsertRecord()
    var
        P: TestPage "ONR R11";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_ContentHostTrigger()
    var
        P: TestPage "ONR R12";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_ListHostTrigger()
    var
        P: TestPage "ONR R13";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_EditableFactBoxHostTrigger()
    var
        P: TestPage "ONR R14";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_HostSourceTableView()
    var
        P: TestPage "ONR R15";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_PartSourceTableView()
    var
        P: TestPage "ONR R16";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_HostEditableFalse()
    var
        P: TestPage "ONR R17";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_PartControlVisible()
    var
        P: TestPage "ONR R18";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_PartControlEditable()
    var
        P: TestPage "ONR R19";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_PartGroupVisible()
    var
        P: TestPage "ONR R20";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_SubPageView()
    var
        P: TestPage "ONR R21";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_Provider()
    var
        P: TestPage "ONR R22";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_TwoParts()
    var
        P: TestPage "ONR R23";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_CardPart()
    var
        P: TestPage "ONR R24";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_TemporaryPart()
    var
        P: TestPage "ONR R25";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_TemporaryHost()
    var
        P: TestPage "ONR R26";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_PageExtension()
    var
        P: TestPage "ONR R27";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_EventSubscriber()
    var
        P: TestPage "ONR R28";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;

    [Test]
    procedure Gate_PartInsidePartPage()
    var
        P: TestPage "ONR R29";
        H: Record "ONR Host";
        L: Record "ONR Line";
    begin
        H.DeleteAll();
        L.DeleteAll();
        L.Init();
        L.Code := 'B1';
        L."Host No." := '';
        L.Insert();
        P.OpenNew();
        P.Lines.First();
        P.Close();
    end;
}
