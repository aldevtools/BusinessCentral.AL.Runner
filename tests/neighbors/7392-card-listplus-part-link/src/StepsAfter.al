codeunit 78862 "NFL Steps After"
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
    local procedure TryStep1(var P: TestPage "NFL Card Both")
    begin
        P.Next();
    end;

    [TryFunction]
    local procedure TryOpen2(var P: TestPage "NFL Card Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep3(var P: TestPage "NFL Card Both")
    begin
        P.Previous();
    end;

    [TryFunction]
    local procedure TryStep4(var P: TestPage "NFL Card Both")
    begin
        P.First();
    end;

    [TryFunction]
    local procedure TryStep5(var P: TestPage "NFL Card Both")
    begin
        P.Last();
    end;

    [TryFunction]
    local procedure TryStep6(var P: TestPage "NFL Card Both")
    begin
        P.New();
    end;

    [TryFunction]
    local procedure TryStep7(var P: TestPage "NFL Card Both")
    begin
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep8(var P: TestPage "NFL Card Both")
    begin
        if P.Lines.Last() then;
    end;

    [TryFunction]
    local procedure TryStep9(var P: TestPage "NFL Card Both")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryStep10(var P: TestPage "NFL Card Both")
    begin
        P.Lines.Descr.SetValue('1234567890123456789012345678901');
    end;

    [TryFunction]
    local procedure TryStep11(var P: TestPage "NFL Card Both")
    begin
        P.Lines.Descr.SetValue('');
    end;

    [TryFunction]
    local procedure TryStep12(var P: TestPage "NFL Card Both")
    begin
        P.Lines."Line No.".SetValue(5);
    end;

    [TryFunction]
    local procedure TryStep13(var P: TestPage "NFL Card Both")
    begin
        P.Lines."Line No.".SetValue('abc');
    end;

    [TryFunction]
    local procedure TryStep14(var P: TestPage "NFL Card Both")
    begin
        P.GoToKey('H9');
    end;

    [TryFunction]
    local procedure TryStep15(var P: TestPage "NFL Card Both")
    begin
        if P."Key".Value() = '' then;
    end;

    [TryFunction]
    local procedure TryStep16(var P: TestPage "NFL Card Both")
    begin
        P.Note.SetValue('n');
    end;

    [TryFunction]
    local procedure TryStep17(var P: TestPage "NFL Card Both")
    begin
        P."Key".SetValue('H3');
    end;

    [TryFunction]
    local procedure TryStep18(var P: TestPage "NFL Card Both")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TryStep19(var P: TestPage "NFL Card Both")
    begin
        if P.Caption() = '' then;
    end;

    [TryFunction]
    local procedure TryStep20(var P: TestPage "NFL Card Both")
    begin
        if P.Editable() then;
    end;

    [TryFunction]
    local procedure TryStep21(var P: TestPage "NFL Card Both")
    begin
        P.Filter.SetFilter("Code", 'H1');
    end;

    [TryFunction]
    local procedure TryStep22(var P: TestPage "NFL Card Both")
    begin
        if P.Lines.First() then;
    end;

    [TryFunction]
    local procedure TryStep23(var P: TestPage "NFL Card Both")
    begin
        if P.Lines.Next() then;
    end;

    [TryFunction]
    local procedure TryStep24(var P: TestPage "NFL Card Both")
    begin
        P.Lines.New();
    end;

    [TryFunction]
    local procedure TryStep25(var P: TestPage "NFL Card Both")
    begin
        if P.Lines.Descr.Value() = '' then;
    end;

    [TryFunction]
    local procedure TryStep26(var P: TestPage "NFL Card Both")
    begin
        P.Lines.Descr.SetValue('x');
    end;

    [Test]
    procedure Card_HostNextOnOneRow()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep1(P) then;
    end;

    [Test]
    procedure Card_HostPrevious()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep3(P) then;
    end;

    [Test]
    procedure Card_HostFirst()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep4(P) then;
    end;

    [Test]
    procedure Card_HostLast()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep5(P) then;
    end;

    [Test]
    procedure Card_HostNew()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep6(P) then;
    end;

    [Test]
    procedure Card_HostGoToKeyAfterInsert()
    var
        P: TestPage "NFL Card Both";
        Line: Record "NFL Line";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        if TryStep7(P) then;
    end;

    [Test]
    procedure Card_PartLastTwice()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep8(P) then;
        if TryStep8(P) then;
    end;

    [Test]
    procedure Card_PartLastAfterWrite()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep9(P) then;
        if TryStep8(P) then;
    end;

    [Test]
    procedure Card_PartWriteTooLong()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep10(P) then;
    end;

    [Test]
    procedure Card_PartWriteEmptyText()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep11(P) then;
    end;

    [Test]
    procedure Card_PartWriteKeyField()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep12(P) then;
    end;

    [Test]
    procedure Card_PartWriteKeyFieldText()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep13(P) then;
    end;

    [Test]
    procedure Card_HostGoToMissingRow()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep14(P) then;
    end;

    [Test]
    procedure Card_HostGoToRecord()
    var
        P: TestPage "NFL Card Both";
        Other: Record "NFL Head";
    begin
        Seed('error');
        Other.FindFirst();
        Assert(Format(TryOpen2(P)), 'Yes');
        P.GoToRecord(Other);
    end;

    [Test]
    procedure Card_HostFieldRead()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep15(P) then;
    end;

    [Test]
    procedure Card_HostFieldWrite()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep16(P) then;
    end;

    [Test]
    procedure Card_HostKeyWrite()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep17(P) then;
    end;

    [Test]
    procedure Card_HostOK()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep18(P) then;
    end;

    [Test]
    procedure Card_HostCaption()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep19(P) then;
    end;

    [Test]
    procedure Card_HostEditable()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep20(P) then;
    end;

    [Test]
    procedure Card_HostFilter()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep21(P) then;
    end;

    [Test]
    procedure Card_PartFirst()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep22(P) then;
    end;

    [Test]
    procedure Card_PartNext()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep23(P) then;
    end;

    [Test]
    procedure Card_PartNew()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep24(P) then;
    end;

    [Test]
    procedure Card_PartFieldRead()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if TryStep25(P) then;
    end;

    [Test]
    procedure Card_PartLastAfterInsert()
    var
        P: TestPage "NFL Card Both";
        Line: Record "NFL Line";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        if TryStep8(P) then;
    end;

    [Test]
    procedure Card_PartWriteAfterInsert()
    var
        P: TestPage "NFL Card Both";
        Line: Record "NFL Line";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        if TryStep26(P) then;
    end;

    [Test]
    procedure Card_LastErrorText()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        if GetLastErrorText() = '' then;
    end;
}
