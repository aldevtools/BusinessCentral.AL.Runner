codeunit 78863 "NFL Document Steps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NFL Log";
        NoRow: Label 'Last answered No.';

    local procedure Seed(Mode: Text)
    var
        Head: Record "NFL Head";
        Line: Record "NFL Line";
        Note: Record "NFL Note";
        NumberHead: Record "NFL Number Head";
    begin
        Line.DeleteAll();
        Note.DeleteAll();
        NumberHead.DeleteAll();
        NumberHead."No." := 7;
        NumberHead.Insert();
        Head.DeleteAll();
        Head."Code" := 'H1';
        Head.Insert();
        Log.Reset(Mode);
    end;

    local procedure Assert(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>.', Expected, Actual);
    end;

    [TryFunction]
    local procedure TryOpen1(var P: TestPage "NFL Document Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [Test]
    procedure Document_HostNextOnOneRow()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.Next();
    end;

    [Test]
    procedure Document_HostPrevious()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.Previous();
    end;

    [Test]
    procedure Document_HostFirst()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.First();
    end;

    [Test]
    procedure Document_HostLast()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.Last();
    end;

    [Test]
    procedure Document_HostNew()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.New();
    end;

    [Test]
    procedure Document_HostGoToKeyAfterInsert()
    var
        P: TestPage "NFL Document Both";
        Line: Record "NFL Line";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        P.GoToKey('H1');
    end;

    [Test]
    procedure Document_PartLastTwice()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if P.Lines.Last() then;
        if P.Lines.Last() then;
    end;

    [Test]
    procedure Document_HostGoToMissingRow()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        asserterror P.GoToKey('H9');
    end;

    [Test]
    procedure Document_HostGoToRecord()
    var
        P: TestPage "NFL Document Both";
        Other: Record "NFL Head";
    begin
        Seed('error');
        Other.FindFirst();
        Assert(Format(TryOpen1(P)), 'Yes');
        P.GoToRecord(Other);
    end;

    [Test]
    procedure Document_HostFieldRead()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if P."Key".Value() = '' then;
    end;

    [Test]
    procedure Document_HostFieldWrite()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.Note.SetValue('n');
    end;

    [Test]
    procedure Document_HostKeyWrite()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P."Key".SetValue('H3');
    end;

    [Test]
    procedure Document_HostOK()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.OK().Invoke();
    end;

    [Test]
    procedure Document_HostCaption()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if P.Caption() = '' then;
    end;

    [Test]
    procedure Document_HostEditable()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if P.Editable() then;
    end;

    [Test]
    procedure Document_HostFilter()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.Filter.SetFilter("Code", 'H1');
    end;

    [Test]
    procedure Document_PartFirst()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if P.Lines.First() then;
    end;

    [Test]
    procedure Document_PartNext()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if P.Lines.Next() then;
    end;

    [Test]
    procedure Document_PartNew()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.Lines.New();
    end;

    [Test]
    procedure Document_PartFieldRead()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if P.Lines.Descr.Value() = '' then;
    end;

    [Test]
    procedure Document_PartLastAfterInsert()
    var
        P: TestPage "NFL Document Both";
        Line: Record "NFL Line";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        if P.Lines.Last() then;
    end;

    [Test]
    procedure Document_PartWriteAfterInsert()
    var
        P: TestPage "NFL Document Both";
        Line: Record "NFL Line";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        asserterror P.Lines.Descr.SetValue('x');
    end;

    [Test]
    procedure Document_LastErrorText()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if GetLastErrorText() = '' then;
    end;
}
