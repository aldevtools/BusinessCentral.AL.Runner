codeunit 50301 "LT R1 Tests"
{
    Subtype = Test;

    local procedure Init()
    var
        R: Record "LT R1 Row";
        C: Record "LT R1 Count";
        Line: Record "LT R1 Line";
        Log: Codeunit "LT R1 Log";
    begin
        GlobalLanguage(1033);
        R.DeleteAll();
        R."No." := 'A';
        R.Insert();
        C.DeleteAll();
        C."No." := 'A';
        C.Insert();
        Line.DeleteAll();
        Line."No." := 'A';
        Line.Insert();
        Log.Clear();
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [Test]
    procedure CardOpen_Count_HiddenControl()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1033);
        C.OpenView(); Got := Log.Get(); C.Close();
        Check(Got, 'A;A;A;A;A;A;A;A;A;');
    end;

    [Test]
    procedure MlEmptyExpr_FieldCaption_1033()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1033);
        Got := R.FieldCaption(MlEmpty);
        Check(Got, 'MlEmpty ml');
    end;

    [Test]
    procedure OwnCaption_OverEmptyClass_1031()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1031);
        P.OpenView(); Got := P.OverEmpty.Caption(); P.Close();
        Check(Got, 'Control own [DE]');
    end;

    [Test]
    procedure ControlCaptionML_OverLiteralClass_1031()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1031);
        P.OpenView(); Got := P.MlOverLit.Caption(); P.Close();
        Check(Got, 'lit three');
    end;

    [Test]
    procedure ExprControl_LanguageChangedAfterOpen()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1033);
        P.OpenView(); GlobalLanguage(1031); Got := P.Expr.Caption(); P.Close();
        Check(Got, 'answer expr 1033');
    end;

    [Test]
    procedure SetValueError_BeforeCaptionRead_1031()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1031);
        E.OpenNew(); E."No.".SetValue('A'); asserterror E.Lit3.SetValue(1); Got := 'error';
        Check(Got, 'error');
    end;

    [Test]
    procedure TestFieldBlank_ExprClass_1033()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1033);
        asserterror R.TestField(Expr); Got := GetLastErrorText();
        Check(Got, 'answer expr 1033 must have a value in LT R1 Row: No.=. It cannot be zero or empty.');
    end;

    [Test]
    procedure FieldCaption_EmptyAnswer_1033()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1033);
        Got := R.FieldCaption(NoAnswer);
        Check(Got, 'NoAnswer cap');
    end;

    [Test]
    procedure FieldCaption_AThenBThenA()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1033);
        Got := Aba.FieldCaption(Aba); GlobalLanguage(1031); Got += '|' + Aba.FieldCaption(Aba); GlobalLanguage(1033); Got += '|' + Aba.FieldCaption(Aba) + '|' + Log.Get();
        Check(Got, 'answer aba 1033|answer aba 1031|answer aba 1033|aba@1033;aba@1031;');
    end;

    [Test]
    procedure FieldCaption_MlFr_1036()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1036);
        Got := R.FieldCaption(MlFr);
        Check(Got, 'MlFr fra');
    end;

    [Test]
    procedure FieldCaption_ForeignModifyPlain_1031()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1031);
        Got := B.FieldCaption(OneMod);
        Check(Got, 'OneMod modcap [DE]');
    end;

    [Test]
    procedure FieldCaption_Text3_1031()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1031);
        Got := R.FieldCaption(Lit3);
        Check(Got, 'lit three');
    end;

    [Test]
    procedure ImplicitCaption_2055()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(2055);
        Got := R.FieldCaption(NoCap);
        Check(Got, 'NoCap [DE]');
    end;

    [Test]
    procedure ListOpen_Translates_1031()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1031);
        L.OpenView(); Got := Log.Get(); Got += L.Lst.Caption(); L.Close();
        Check(Got, 'list@1031;answer list 1031');
    end;

    [Test]
    procedure ListOpen_Count()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1033);
        CL.OpenView(); Got := Log.Get(); CL.Close();
        Check(Got, 'A;A;A;A;A;A;A;A;A;');
    end;

    [Test]
    procedure CardWithPart_Order()
    var
        R: Record "LT R1 Row";
        Aba: Record "LT R1 Aba";
        B: Record "LT R1 Base Row";
        Log: Codeunit "LT R1 Log";
        P: TestPage "LT R1 Card";
        E: TestPage "LT R1 Edit Card";
        L: TestPage "LT R1 Sub List";
        C: TestPage "LT R1 Count Card";
        CL: TestPage "LT R1 Count List";
        PC: TestPage "LT R1 Part Card";
        Got: Text;
    begin
        Init();
        GlobalLanguage(1033);
        PC.OpenView(); Got := Log.Get(); PC.Close();
        Check(Got, 'A;A;A;A;A;A;A;A;P;P;P;P;P;P;P;P;');
    end;
}
