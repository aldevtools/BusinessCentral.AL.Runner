codeunit 78861 "NFL Refused Opens"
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
    local procedure TryOpen1(var P: TestPage "NFL Document Split")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep2(var P: TestPage "NFL Document Split")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep3(var P: TestPage "NFL Document Split")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen4(var P: TestPage "NFL Card Neither")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep5(var P: TestPage "NFL Card Neither")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep6(var P: TestPage "NFL Card Neither")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen7(var P: TestPage "NFL ListPlus Split")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep8(var P: TestPage "NFL ListPlus Split")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep9(var P: TestPage "NFL ListPlus Split")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen10(var P: TestPage "NFL ListPlus Delayed")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep11(var P: TestPage "NFL ListPlus Delayed")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep12(var P: TestPage "NFL ListPlus Delayed")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen13(var P: TestPage "NFL ListPlus Neither")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep14(var P: TestPage "NFL ListPlus Neither")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep15(var P: TestPage "NFL ListPlus Neither")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen16(var P: TestPage "NFL Worksheet Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep17(var P: TestPage "NFL Worksheet Both")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep18(var P: TestPage "NFL Worksheet Both")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen19(var P: TestPage "NFL Card No Propagation")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep20(var P: TestPage "NFL Card No Propagation")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep21(var P: TestPage "NFL Card No Propagation")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen22(var P: TestPage "NFL Card Part Visible")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep23(var P: TestPage "NFL Card Part Visible")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep24(var P: TestPage "NFL Card Part Visible")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen25(var P: TestPage "NFL Card Part View")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep26(var P: TestPage "NFL Card Part View")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep27(var P: TestPage "NFL Card Part View")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen28(var P: TestPage "NFL Card Two Links")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep29(var P: TestPage "NFL Card Two Links")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep30(var P: TestPage "NFL Card Two Links")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen31(var P: TestPage "NFL Card Provider Part")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep32(var P: TestPage "NFL Card Provider Part")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep33(var P: TestPage "NFL Card Provider Part")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen34(var P: TestPage "NFL Card Two Parts")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep35(var P: TestPage "NFL Card Two Parts")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep36(var P: TestPage "NFL Card Two Parts")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen37(var P: TestPage "NFL Card With Code")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep38(var P: TestPage "NFL Card With Code")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep39(var P: TestPage "NFL Card With Code")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen40(var P: TestPage "NFL Card With View")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep41(var P: TestPage "NFL Card With View")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep42(var P: TestPage "NFL Card With View")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen43(var P: TestPage "NFL Card Part Field Locked")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep44(var P: TestPage "NFL Card Part Field Locked")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep45(var P: TestPage "NFL Card Part Field Locked")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen46(var P: TestPage "NFL Card Part xRec")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep47(var P: TestPage "NFL Card Part xRec")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep48(var P: TestPage "NFL Card Part xRec")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen49(var P: TestPage "NFL Card Part Below")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep50(var P: TestPage "NFL Card Part Below")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep51(var P: TestPage "NFL Card Part Below")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen52(var P: TestPage "NFL Card Part Code")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep53(var P: TestPage "NFL Card Part Code")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep54(var P: TestPage "NFL Card Part Code")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen55(var P: TestPage "NFL Card Part Open")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep56(var P: TestPage "NFL Card Part Open")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep57(var P: TestPage "NFL Card Part Open")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen58(var P: TestPage "NFL Card Part Silent")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep59(var P: TestPage "NFL Card Part Silent")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep60(var P: TestPage "NFL Card Part Silent")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen61(var P: TestPage "NFL Card Part Extended")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep62(var P: TestPage "NFL Card Part Extended")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep63(var P: TestPage "NFL Card Part Extended")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen64(var P: TestPage "NFL Card Part Raises")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep65(var P: TestPage "NFL Card Part Raises")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep66(var P: TestPage "NFL Card Part Raises")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen67(var P: TestPage "NFL Card Part Writes")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep68(var P: TestPage "NFL Card Part Writes")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep69(var P: TestPage "NFL Card Part Writes")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen70(var P: TestPage "NFL Card Part Related")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep71(var P: TestPage "NFL Card Part Related")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep72(var P: TestPage "NFL Card Part Related")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen73(var P: TestPage "NFL Card Part Heard")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep74(var P: TestPage "NFL Card Part Heard")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep75(var P: TestPage "NFL Card Part Heard")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen76(var P: TestPage "NFL Card Part XRec Field")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep77(var P: TestPage "NFL Card Part XRec Field")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep78(var P: TestPage "NFL Card Part XRec Field")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen79(var P: TestPage "NFL Card Part Temporary")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep80(var P: TestPage "NFL Card Part Temporary")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep81(var P: TestPage "NFL Card Part Temporary")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen82(var P: TestPage "NFL Card Number")
    begin
        P.OpenEdit();
        P.GoToKey(7);
    end;

    [TryFunction]
    local procedure TryStep83(var P: TestPage "NFL Card Number")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep84(var P: TestPage "NFL Card Number")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen85(var P: TestPage "NFL Card Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep86(var P: TestPage "NFL Card Both")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep87(var P: TestPage "NFL Card Both")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen88(var P: TestPage "NFL Card Both")
    begin
        P.OpenNew();
    end;

    [TryFunction]
    local procedure TryOpen89(var P: TestPage "NFL Card Both")
    begin
        P.OpenEdit();
        P.GoToKey('');
    end;

    [TryFunction]
    local procedure TryOpen90(var P: TestPage "NFL Card Both")
    begin
        OpenCard(P);
    end;

    [Test]
    procedure DocumentSplit()
    var
        P: TestPage "NFL Document Split";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep2(P)), 'No');
        Assert(Format(TryStep3(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardNeither()
    var
        P: TestPage "NFL Card Neither";
    begin
        Seed('error');
        Assert(Format(TryOpen4(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep5(P)), 'No');
        Assert(Format(TryStep6(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure ListPlusSplit()
    var
        P: TestPage "NFL ListPlus Split";
    begin
        Seed('error');
        Assert(Format(TryOpen7(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep8(P)), 'No');
        Assert(Format(TryStep9(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure ListPlusDelayed()
    var
        P: TestPage "NFL ListPlus Delayed";
    begin
        Seed('error');
        Assert(Format(TryOpen10(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep11(P)), 'No');
        Assert(Format(TryStep12(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure ListPlusNeither()
    var
        P: TestPage "NFL ListPlus Neither";
    begin
        Seed('error');
        Assert(Format(TryOpen13(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep14(P)), 'No');
        Assert(Format(TryStep15(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure WorksheetBoth()
    var
        P: TestPage "NFL Worksheet Both";
    begin
        Seed('error');
        Assert(Format(TryOpen16(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep17(P)), 'No');
        Assert(Format(TryStep18(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardNoPropagation()
    var
        P: TestPage "NFL Card No Propagation";
    begin
        Seed('error');
        Assert(Format(TryOpen19(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep20(P)), 'No');
        Assert(Format(TryStep21(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartVisible()
    var
        P: TestPage "NFL Card Part Visible";
    begin
        Seed('error');
        Assert(Format(TryOpen22(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep23(P)), 'No');
        Assert(Format(TryStep24(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartView()
    var
        P: TestPage "NFL Card Part View";
    begin
        Seed('error');
        Assert(Format(TryOpen25(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep26(P)), 'No');
        Assert(Format(TryStep27(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardTwoLinks()
    var
        P: TestPage "NFL Card Two Links";
    begin
        Seed('error');
        Assert(Format(TryOpen28(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep29(P)), 'No');
        Assert(Format(TryStep30(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardProviderPart()
    var
        P: TestPage "NFL Card Provider Part";
    begin
        Seed('error');
        Assert(Format(TryOpen31(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep32(P)), 'No');
        Assert(Format(TryStep33(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardTwoParts()
    var
        P: TestPage "NFL Card Two Parts";
    begin
        Seed('error');
        Assert(Format(TryOpen34(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep35(P)), 'No');
        Assert(Format(TryStep36(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardWithCode()
    var
        P: TestPage "NFL Card With Code";
    begin
        Seed('error');
        Assert(Format(TryOpen37(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep38(P)), 'No');
        Assert(Format(TryStep39(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardWithView()
    var
        P: TestPage "NFL Card With View";
    begin
        Seed('error');
        Assert(Format(TryOpen40(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep41(P)), 'No');
        Assert(Format(TryStep42(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartFieldLocked()
    var
        P: TestPage "NFL Card Part Field Locked";
    begin
        Seed('error');
        Assert(Format(TryOpen43(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep44(P)), 'No');
        Assert(Format(TryStep45(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartxRec()
    var
        P: TestPage "NFL Card Part xRec";
    begin
        Seed('error');
        Assert(Format(TryOpen46(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep47(P)), 'No');
        Assert(Format(TryStep48(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartBelow()
    var
        P: TestPage "NFL Card Part Below";
    begin
        Seed('error');
        Assert(Format(TryOpen49(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep50(P)), 'No');
        Assert(Format(TryStep51(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartCode()
    var
        P: TestPage "NFL Card Part Code";
    begin
        Seed('error');
        Assert(Format(TryOpen52(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep53(P)), 'No');
        Assert(Format(TryStep54(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartOpen()
    var
        P: TestPage "NFL Card Part Open";
    begin
        Seed('error');
        Assert(Format(TryOpen55(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep56(P)), 'No');
        Assert(Format(TryStep57(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartSilent()
    var
        P: TestPage "NFL Card Part Silent";
    begin
        Seed('error');
        Assert(Format(TryOpen58(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep59(P)), 'No');
        Assert(Format(TryStep60(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartExtended()
    var
        P: TestPage "NFL Card Part Extended";
    begin
        Seed('error');
        Assert(Format(TryOpen61(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep62(P)), 'No');
        Assert(Format(TryStep63(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartRaises()
    var
        P: TestPage "NFL Card Part Raises";
    begin
        Seed('error');
        Assert(Format(TryOpen64(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep65(P)), 'No');
        Assert(Format(TryStep66(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartWrites()
    var
        P: TestPage "NFL Card Part Writes";
    begin
        Seed('error');
        Assert(Format(TryOpen67(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep68(P)), 'No');
        Assert(Format(TryStep69(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartRelated()
    var
        P: TestPage "NFL Card Part Related";
    begin
        Seed('error');
        Assert(Format(TryOpen70(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep71(P)), 'No');
        Assert(Format(TryStep72(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartHeard()
    var
        P: TestPage "NFL Card Part Heard";
    begin
        Seed('error');
        Assert(Format(TryOpen73(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep74(P)), 'No');
        Assert(Format(TryStep75(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartXRecField()
    var
        P: TestPage "NFL Card Part XRec Field";
    begin
        Seed('error');
        Assert(Format(TryOpen76(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep77(P)), 'No');
        Assert(Format(TryStep78(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardPartTemporary()
    var
        P: TestPage "NFL Card Part Temporary";
    begin
        Seed('error');
        Assert(Format(TryOpen79(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep80(P)), 'No');
        Assert(Format(TryStep81(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardNumber()
    var
        P: TestPage "NFL Card Number";
    begin
        Seed('error');
        Assert(Format(TryOpen82(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep83(P)), 'No');
        Assert(Format(TryStep84(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure ErrorOfTestField()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('testfield');
        Assert(Format(TryOpen85(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure ErrorOfCalledCodeunit()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('nested');
        Assert(Format(TryOpen85(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure ErrorAfterWrite()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('write');
        Assert(Format(TryOpen85(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure ErrorAfterCommit()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('commit');
        Assert(Format(TryOpen85(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure TwoHostRows()
    var
        P: TestPage "NFL Card Both";
        Other: Record "NFL Head";
    begin
        Seed('error');
        Other."Code" := 'H2';
        Other.Insert();
        Assert(Format(TryOpen85(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure OpenWithoutTryFunction()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure TryResultNotUsed()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        TryOpen85(P);
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure OpenInAssertError()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        asserterror begin P.OpenEdit(); Error('end'); end;
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure OpenNew()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen88(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure BlankKey()
    var
        P: TestPage "NFL Card Both";
        Blank: Record "NFL Head";
    begin
        Seed('error');
        Blank.DeleteAll();
        Blank."Code" := '';
        Blank.Insert();
        Assert(Format(TryOpen89(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure PageRunWithHandler()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Page.Run(Page::"NFL Card Both");
        Assert(Log.Take(), 'V(H1) NEW AGCR');
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NFL Card Both")
    begin
        P.Close();
    end;

    [Test]
    procedure OpenInHelperOfTryFunction()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen90(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    local procedure OpenCard(var P: TestPage "NFL Card Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [Test]
    procedure PageRunTrapped()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        P.Trap();
        Page.Run(Page::"NFL Card Both");
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep86(P)), 'No');
        Assert(Format(TryStep87(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;
}
