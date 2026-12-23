// Tests of the neighbor app: B>G1 on a list opened with OpenEdit, the plain cell's settle (corpus testpage/RzUpdateFromValidate.al).
codeunit 69499 "N11014R Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N11014R Log Mgt";
        DepLog: Codeunit "N11014D Log Mgt";

    local procedure Check(Expected: Text; ExpectedCurrent: Text; Actual: Text; Current: Text)
    begin
        if Actual <> Expected then
            Error('log differs: %1', Actual);
        if Current <> ExpectedCurrent then
            Error('current row differs: %1', Current);
    end;

    local procedure SeedComposite()
    var
        Line: Record "N11014R Composite";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line."No." := CopyStr('ABCDEF', I, 1);
            Line."Group Code" := 'G' + CopyStr('121212', I, 1);
            Line.Seq := 1;
            Line.Insert();
        end;
        Log.Clear();
    end;

    local procedure SeedNumbered()
    var
        Line: Record "N11014R Numbered";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line."No." := I;
            Line."Group Code" := 'G' + CopyStr('121212', I, 1);
            Line.Insert();
        end;
        Log.Clear();
    end;

    [Test]
    procedure Worksheet_B_G1()
    var
        Lst: TestPage "N11014R Worksheet";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure ListPart_B_G1()
    var
        Lst: TestPage "N11014R ListPart";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure ExtProperty_B_G1()
    var
        Lst: TestPage "N11014R Ext Prop Page";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure ExtAfterValidateEnum_B_G1()
    var
        Lst: TestPage "N11014R Enum Page";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Log.Clear();
        Lst.FilterEnum.SetValue('G2');
        Check('A:start A;A:updated A;A:done A;X:after;C:B', 'B', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure EditableFalseInValidate_B_G9()
    var
        Lst: TestPage "N11014R Editable Validate";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G9');
        Check('A:start B;A:updated B;A:done B;C:;C:', '', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure EditableFalseInGetCurr_B_G9()
    var
        Lst: TestPage "N11014R Editable GetCurr";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G9');
        Check('A:start B;A:updated B;A:done B;C:;C:', '', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure KeyFilterOnOpenPage_B_G1()
    var
        Lst: TestPage "N11014R Key OnOpenPage";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure KeyFilterOnInit_B_G1()
    var
        Lst: TestPage "N11014R Key OnInit";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure KeyFilterOnInitAndOpenPage_B_G1()
    var
        Lst: TestPage "N11014R Key Both";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure KeyFilterCompositeKey_B_G1()
    var
        Lst: TestPage "N11014R Key Composite";
    begin
        SeedComposite();
        Lst.OpenEdit();
        Lst.GoToKey('B', 1);
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure KeyFilterIntegerKey_2_G1()
    var
        Lst: TestPage "N11014R Key Integer";
    begin
        SeedNumbered();
        Lst.OpenEdit();
        Lst.GoToKey(2);
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start 2;A:updated 2;A:done 2;C:3', '3', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure KeyFilterFromGetCurr_B_G1()
    var
        Lst: TestPage "N11014R Key GetCurr";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure KeySubscriberFilter_B_G1()
    var
        Lst: TestPage "N11014R Key Subscriber";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Log.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure CrossApp_X1_B_G1()
    var
        Lst: TestPage "N11014D Base";
    begin
        DepLog.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        DepLog.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', DepLog.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure CrossApp_ExtOpenAndCurr_B_G1()
    var
        Lst: TestPage "N11014D Base X2";
    begin
        DepLog.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        DepLog.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C;X:C', 'C', DepLog.Take(), Lst."No.".Value());
        Lst.Close();
    end;

    [Test]
    procedure CrossApp_SubscriberOfOtherApp_B_G1()
    var
        Lst: TestPage "N11014D Base Sub";
    begin
        DepLog.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        DepLog.Clear();
        Lst.FilterG0Before.SetValue('G1');
        Check('A:start B;A:updated B;A:done B;C:C;S:C', 'C', DepLog.Take(), Lst."No.".Value());
        Lst.Close();
    end;
}
