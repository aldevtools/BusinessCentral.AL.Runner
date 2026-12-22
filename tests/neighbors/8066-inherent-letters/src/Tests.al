codeunit 78930 "NL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InsertI_Pinned()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op0();
        Error(Steps.Done());
    end;

    local procedure Op0()
    var
        W: Codeunit "NL Writer";
    begin
        W.InsertI();
        Error('NL ok');
    end;

    [Test]
    procedure InsertI_ChainOtherCodeunit()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op1();
        Error(Steps.Done());
    end;

    local procedure Op1()
    var
        E: Codeunit "NL Entry";
    begin
        E.InsertViaPlain();
        Error('NL ok');
    end;

    [Test]
    procedure InsertI_SetGrantsRead()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL R');
        asserterror Op2();
        Error(Steps.Done());
    end;

    local procedure Op2()
    var
        W: Codeunit "NL Writer";
    begin
        W.InsertI();
        Error('NL ok');
    end;

    [Test]
    procedure InsertI_SetGivesIndirect()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL Ind I');
        asserterror Op3();
        Error(Steps.Done());
    end;

    local procedure Op3()
    var
        W: Codeunit "NL Writer";
    begin
        W.InsertI();
        Error('NL ok');
    end;

    [Test]
    procedure InsertI_NoProperty()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op4();
        Error(Steps.Done());
    end;

    local procedure Op4()
    var
        N: Codeunit "NL Writer None";
    begin
        N.InsertI();
        Error('NL ok');
    end;

    [Test]
    procedure InsertI_PageWriter()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op5();
        Error(Steps.Done());
    end;

    local procedure Op5()
    var
        P: TestPage "NL Page";
    begin
        P.OpenView();
        Error('NL ok');
    end;

    [Test]
    procedure InsertI_TableTrigger()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op6();
        Error(Steps.Done());
    end;

    local procedure Op6()
    var
        W: Codeunit "NL Writer";
    begin
        W.InsertTrigger();
        Error('NL ok');
    end;

    [Test]
    procedure Insert_MaskRimd()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op7();
        Error(Steps.Done());
    end;

    local procedure Op7()
    var
        W: Codeunit "NL Writer";
    begin
        W.InsertRimd();
        Error('NL ok');
    end;

    [Test]
    procedure Insert_MaskMixedCase()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op8();
        Error(Steps.Done());
    end;

    local procedure Op8()
    var
        W: Codeunit "NL Writer";
    begin
        W.InsertRi();
        Error('NL ok');
    end;

    [Test]
    procedure Modify_GetUnderR()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL R');
        asserterror Op9();
        Error(Steps.Done());
    end;

    local procedure Op9()
    var
        W: Codeunit "NL Writer";
    begin
        W.ModifyGet();
        Error('NL ok');
    end;

    [Test]
    procedure Modify_GetUnderNone()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op10();
        Error(Steps.Done());
    end;

    local procedure Op10()
    var
        W: Codeunit "NL Writer";
    begin
        W.ModifyGet();
        Error('NL ok');
    end;

    [Test]
    procedure Modify_FindEqualUnderNone()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op11();
        Error(Steps.Done());
    end;

    local procedure Op11()
    var
        W: Codeunit "NL Writer";
    begin
        W.ModifyFindEq();
        Error('NL ok');
    end;

    [Test]
    procedure Modify_NoRead()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op14();
        Error(Steps.Done());
    end;

    local procedure Op14()
    var
        W: Codeunit "NL Writer";
    begin
        W.ModifyBlind();
        Error('NL ok');
    end;

    [Test]
    procedure Modify_NoReadNoProperty()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op15();
        Error(Steps.Done());
    end;

    local procedure Op15()
    var
        N: Codeunit "NL Writer None";
    begin
        N.ModifyNoRead();
        Error('NL ok');
    end;

    [Test]
    procedure Modify_PropertyWithoutLetter()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL R');
        asserterror Op16();
        Error(Steps.Done());
    end;

    local procedure Op16()
    var
        RI: Codeunit "NL Writer RI";
    begin
        RI.ModifyGet();
        Error('NL ok');
    end;

    [Test]
    procedure Delete_GetUnderR()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL R');
        asserterror Op17();
        Error(Steps.Done());
    end;

    local procedure Op17()
    var
        W: Codeunit "NL Writer";
    begin
        W.DeleteGet();
        Error('NL ok');
    end;

    [Test]
    procedure Read_NoLetter()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op18();
        Error(Steps.Done());
    end;

    local procedure Op18()
    var
        W: Codeunit "NL Writer";
    begin
        W.ReadPlain();
        Error('NL ok');
    end;

    [Test]
    procedure Read_UpperLetterOfModify()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op19();
        Error(Steps.Done());
    end;

    local procedure Op19()
    var
        W: Codeunit "NL Writer";
    begin
        W.ReadUpperM();
        Error('NL ok');
    end;

    [Test]
    procedure TableProperty_M_ReadUnderNone()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op20();
        Error(Steps.Done());
    end;

    local procedure Op20()
    var
        W: Codeunit "NL Writer";
    begin
        W.PropMModify();
        Error('NL ok');
    end;

    [Test]
    procedure TableProperty_I_AttributeM_Insert()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op21();
        Error(Steps.Done());
    end;

    local procedure Op21()
    var
        W: Codeunit "NL Writer";
    begin
        W.PropIInsert();
        Error('NL ok');
    end;

    [Test]
    procedure Execute_LowerX()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op22();
        Error(Steps.Done());
    end;

    local procedure Op22()
    var
        C: Codeunit "NL Caller";
    begin
        C.Call();
        Error('NL ok');
    end;

    [Test]
    procedure Modify_FindDashUnderNone()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op12();
        Error(Steps.Done());
    end;

    local procedure Op12()
    var
        W: Codeunit "NL Writer";
    begin
        W.ModifyFindDash();
        Error('NL ok');
    end;

    // A refused test leaves the lowered permissions set, and the test runner's trigger of the next test meets it: this
    // test takes that hit, so the second refused shape is reached.
    [Test]
    procedure AfterRefusal_Spacer()
    begin
    end;

    [Test]
    procedure Modify_FindSetUnderNone()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op13();
        Error(Steps.Done());
    end;

    local procedure Op13()
    var
        W: Codeunit "NL Writer";
    begin
        W.ModifyFindSet();
        Error('NL ok');
    end;

    [Test]
    procedure AfterRefusal_Last()
    begin
    end;
}
