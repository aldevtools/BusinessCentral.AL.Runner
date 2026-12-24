// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-provider-property
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); self-contained tables, log, part pages, host pages and page extensions 65465..65490
// A Provider part that shows no row, and the first part call on a new host, per area of the parts.
// BC versions: 27, 28, 29
codeunit 65491 "OBJ PLP Provider Tests"
{
    Subtype = Test;

    [Test]
    procedure Provider_Empty_Base_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (FactBox parts, OpenEdit then GoToKey).
    var
        P: TestPage "OBJ PLP Host Base";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_Base_OpenEdit_Zero', S);
        Observer.Expect('A_Base_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_Edit_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (an editable Provider, OpenEdit then GoToKey).
    var
        P: TestPage "OBJ PLP Host Edit";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_Edit_OpenEdit_Zero', S);
        Observer.Expect('A_Edit_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_Comp_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (a two-field SubPageLink, OpenEdit then GoToKey).
    var
        P: TestPage "OBJ PLP Host Comp";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_Comp_OpenEdit_Zero', S);
        Observer.Expect('A_Comp_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_Const_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (a SubPageLink with a const term, OpenEdit then GoToKey).
    var
        P: TestPage "OBJ PLP Host Const";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_Const_OpenEdit_Zero', S);
        Observer.Expect('A_Const_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_Filt_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (a SubPageLink with a filter term, OpenEdit then GoToKey).
    var
        P: TestPage "OBJ PLP Host Filt";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_Filt_OpenEdit_Zero', S);
        Observer.Expect('A_Filt_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_Code_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (a link on a Code field, OpenEdit then GoToKey).
    var
        P: TestPage "OBJ PLP Host Code";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_Code_OpenEdit_Zero', S);
        Observer.Expect('A_Code_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_DetRW_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (an editable linked part, OpenEdit then GoToKey).
    var
        P: TestPage "OBJ PLP Host DetRW";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_DetRW_OpenEdit_Zero', S);
        Observer.Expect('A_DetRW_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_Base_OpenView_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (FactBox parts, OpenView then GoToKey).
    var
        P: TestPage "OBJ PLP Host Base";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenView(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_Base_OpenView_Zero', S);
        Observer.Expect('A_Base_OpenView_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_ContentBase_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (both parts in the Content area).
    var
        P: TestPage "OBJ PLP Host ContentBase";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_ContentBase_OpenEdit_Zero', S);
        Observer.Expect('A_ContentBase_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ContentBase_DetailRead_InsertsByArea()
    // CLAIM: reading a field of the linked part after OpenNew, both parts in the Content area: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host ContentBase";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Detail.Info.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ContentBase_Detail_Read_NoBlank', S);
        Observer.Expect('B_ContentBase_Detail_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ContentBase_LinesRead_InsertsByArea()
    // CLAIM: reading a field of the Provider part after OpenNew, both parts in the Content area: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host ContentBase";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ContentBase_Lines_Read_NoBlank', S);
        Observer.Expect('B_ContentBase_Lines_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_ExtContent_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (the linked part added to Content by a page extension).
    var
        P: TestPage "OBJ PLP Host ExtContent";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_ExtContent_OpenEdit_Zero', S);
        Observer.Expect('A_ExtContent_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ExtContent_DetailRead_InsertsByArea()
    // CLAIM: reading a field of the linked part after OpenNew, the linked part added to Content by a page extension: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host ExtContent";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Detail.Info.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ExtContent_Detail_Read_NoBlank', S);
        Observer.Expect('B_ExtContent_Detail_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ExtContent_LinesRead_InsertsByArea()
    // CLAIM: reading a field of the Provider part after OpenNew, the linked part added to Content by a page extension: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host ExtContent";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ExtContent_Lines_Read_NoBlank', S);
        Observer.Expect('B_ExtContent_Lines_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_BothExt_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (both parts added to Content by a page extension).
    var
        P: TestPage "OBJ PLP Host BothExt";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_BothExt_OpenEdit_Zero', S);
        Observer.Expect('A_BothExt_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_BothExt_DetailRead_InsertsByArea()
    // CLAIM: reading a field of the linked part after OpenNew, both parts added to Content by a page extension: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host BothExt";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Detail.Info.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_BothExt_Detail_Read_NoBlank', S);
        Observer.Expect('B_BothExt_Detail_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_BothExt_LinesRead_InsertsByArea()
    // CLAIM: reading a field of the Provider part after OpenNew, both parts added to Content by a page extension: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host BothExt";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_BothExt_Lines_Read_NoBlank', S);
        Observer.Expect('B_BothExt_Lines_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_Mixed_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (a FactBox Provider and a linked part added to Content).
    var
        P: TestPage "OBJ PLP Host Mixed";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_Mixed_OpenEdit_Zero', S);
        Observer.Expect('A_Mixed_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_Mixed_DetailRead_InsertsByArea()
    // CLAIM: reading a field of the linked part after OpenNew, a FactBox Provider and a linked part added to Content: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host Mixed";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Detail.Info.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_Mixed_Detail_Read_NoBlank', S);
        Observer.Expect('B_Mixed_Detail_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_Mixed_LinesRead_InsertsByArea()
    // CLAIM: reading a field of the Provider part after OpenNew, a FactBox Provider and a linked part added to Content: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host Mixed";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_Mixed_Lines_Read_NoBlank', S);
        Observer.Expect('B_Mixed_Lines_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call= blank=No key= typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_ExtFB_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (a linked part added to FactBoxes by a page extension).
    var
        P: TestPage "OBJ PLP Host ExtFB";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_ExtFB_OpenEdit_Zero', S);
        Observer.Expect('A_ExtFB_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ExtFB_DetailRead_InsertsByArea()
    // CLAIM: reading a field of the linked part after OpenNew, a linked part added to FactBoxes by a page extension: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host ExtFB";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Detail.Info.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ExtFB_Detail_Read_NoBlank', S);
        Observer.Expect('B_ExtFB_Detail_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call= blank=No key= typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ExtFB_LinesRead_InsertsByArea()
    // CLAIM: reading a field of the Provider part after OpenNew, a linked part added to FactBoxes by a page extension: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host ExtFB";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ExtFB_Lines_Read_NoBlank', S);
        Observer.Expect('B_ExtFB_Lines_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call= blank=No key= typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_BothExtFB_OpenEdit_ShowsNoRow()
    // CLAIM: a part linked through an empty Provider shows no row, also while a stored row holds the blank link value (both parts added to FactBoxes by a page extension).
    var
        P: TestPage "OBJ PLP Host BothExtFB";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        F: Boolean;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2');
        S := 'move=' + Lg.Dump(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' read=' + Lg.Dump();
        F := P.Detail.First(); S += ' first=' + Format(F) + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H1'); S += ' back=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        P.GoToKey('H2'); S += ' again=' + P.Detail.Info.Value() + ' log=' + Lg.Dump();
        Observer.Observe('A_BothExtFB_OpenEdit_Zero', S);
        Observer.Expect('A_BothExtFB_OpenEdit_Zero', 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  line= det= ref= read= first=No det= log= back=ten log=host-row(H1) | lr(10) | dr(ten;10;) |  again= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) | ');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_BothExtFB_DetailRead_InsertsByArea()
    // CLAIM: reading a field of the linked part after OpenNew, both parts added to FactBoxes by a page extension: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host BothExtFB";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Detail.Info.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_BothExtFB_Detail_Read_NoBlank', S);
        Observer.Expect('B_BothExtFB_Detail_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call= blank=No key= typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_BothExtFB_LinesRead_InsertsByArea()
    // CLAIM: reading a field of the Provider part after OpenNew, both parts added to FactBoxes by a page extension: whether the host is inserted by this call, and the triggers that run.
    var
        P: TestPage "OBJ PLP Host BothExtFB";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_BothExtFB_Lines_Read_NoBlank', S);
        Observer.Expect('B_BothExtFB_Lines_Read_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v= call= blank=No key= typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ContentBase_DetailFirst_InsertsByArea()
    // CLAIM: First on a linked part in the Content area after OpenNew: whether the host is inserted by this call.
    var
        P: TestPage "OBJ PLP Host ContentBase";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + Format(P.Detail.First()); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ContentBase_Detail_First_NoBlank', S);
        Observer.Expect('B_ContentBase_Detail_First_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v=No call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ContentBase_DetailVisible_InsertsByArea()
    // CLAIM: Visible on a linked part in the Content area after OpenNew: whether the host is inserted by this call.
    var
        P: TestPage "OBJ PLP Host ContentBase";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + Format(P.Detail.Visible()); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ContentBase_Detail_Visible_NoBlank', S);
        Observer.Expect('B_ContentBase_Detail_Visible_NoBlank', 'open=host-row() | lnew(0) | lr(0) | dnew(0;;A;) | dr(;0;) |  v=Yes call=h-insrec() | t-ins() | lnew(0) | lr(0) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ContentBase_DetailRead_StoredBlankLine()
    // CLAIM: reading a linked part in the Content area after OpenNew while a Provider line with a blank host key is stored.
    var
        P: TestPage "OBJ PLP Host ContentBase";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, true); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Detail.Info.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ContentBase_Detail_Read_BlankLine', S);
        Observer.Expect('B_ContentBase_Detail_Read_BlankLine', 'open=host-row() | lr(5) | dnew(0;;A;) | dr(;0;) |  v= call=h-insrec() | t-ins() | lr(5) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_ContentBase_LinesRead_StoredBlankLine()
    // CLAIM: reading the Provider part in the Content area after OpenNew while a line with a blank host key is stored.
    var
        P: TestPage "OBJ PLP Host ContentBase";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, true); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ContentBase_Lines_Read_BlankLine', S);
        Observer.Expect('B_ContentBase_Lines_Read_BlankLine', 'open=host-row() | lr(5) | dnew(0;;A;) | dr(;0;) |  v=5 call=h-insrec() | t-ins() | lr(5) |  blank=Yes key= typed= stored=No closed= stored=No blank=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_NewHost_BothExtFB_DetailRead_StoredBlankLine()
    // CLAIM: reading a linked FactBox part added by a page extension after OpenNew while a line with a blank host key is stored.
    var
        P: TestPage "OBJ PLP Host BothExtFB";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, true); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Detail.Info.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get('')) + ' key=' + P."No.".Value();
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_BothExtFB_Detail_Read_BlankLine', S);
        Observer.Expect('B_BothExtFB_Detail_Read_BlankLine', 'open=host-row() | lr(5) | dnew(0;;A;) | dr(;0;) |  v= call= blank=No key= typed=lr(5) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure SinglePart_NewCard_FactBoxRead_InsertsNoHost()
    // CLAIM: reading a single FactBox part with no Provider after OpenNew on a Card inserts no host; the host is inserted when the page closes after the key is typed.
    var
        P: TestPage "OBJ PLP Host OneCard";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get(''));
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_OneCard_Read', S);
        Observer.Expect('B_OneCard_Read', 'open=host-row() | lnew(0) | lr(0) |  v= call= blank=No typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure SinglePart_NewCard_FactBoxFirst_InsertsNoHost()
    // CLAIM: First on a single FactBox part after OpenNew on a Card returns false and inserts no host.
    var
        P: TestPage "OBJ PLP Host OneCard";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + Format(P.Lines.First()); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get(''));
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_OneCard_First', S);
        Observer.Expect('B_OneCard_First', 'open=host-row() | lnew(0) | lr(0) |  v=No call= blank=No typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure SinglePart_NewDocument_FactBoxRead_InsertsNoHost()
    // CLAIM: reading a single FactBox part after OpenNew on a Document inserts no host.
    var
        P: TestPage "OBJ PLP Host OneDoc";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get(''));
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_OneDoc_Read', S);
        Observer.Expect('B_OneDoc_Read', 'open=host-row() | lnew(0) | lr(0) |  v= call= blank=No typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure SinglePart_NewCard_ExtensionFactBoxRead_InsertsNoHost()
    // CLAIM: reading a single FactBox part added by a page extension after OpenNew inserts no host.
    var
        P: TestPage "OBJ PLP Host ExtOne";
        H: Record "OBJ PLP Head";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenNew(); S := 'open=' + Lg.Dump() + ' ';
        S += 'v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get(''));
        P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
        P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
        Observer.Observe('B_ExtOne_Read', S);
        Observer.Expect('B_ExtOne_Read', 'open=host-row() | lnew(0) | lr(0) |  v= call= blank=No typed=lnew(0) | lr(0) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_FactBoxChain_SetValue_Errors()
    // CLAIM: SetValue without New on a linked FactBox part whose Provider is empty raises the missing row error.
    var
        P: TestPage "OBJ PLP Host FBRW";
        Lg: Codeunit "OBJ PLP Log";
        Assert: Codeunit Assert;
    begin
        Seed(true, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
        asserterror P.Detail.Info.SetValue('typed');
        Assert.ExpectedError('The row does not exist on the TestPage.');
    end;

    [Test]
    procedure Provider_Empty_FactBoxChain_NewSetValue_StoresNothing()
    // CLAIM: New then SetValue on a linked FactBox part whose Provider is empty stores no row.
    var
        P: TestPage "OBJ PLP Host FBRW";
        D: Record "OBJ PLP Detail";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
        P.Detail.New(); P.Detail.Info.SetValue('typed'); S += 'set=' + Lg.Dump() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value();
        P.Close(); D.SetRange(Info, 'typed'); S += ' closed=' + Lg.Dump() + ' n=' + Format(D.Count()); if D.FindFirst() then S += ' stored=' + Format(D."Entry No.") + ',' + Format(D."Line Ref") + ',' + D."Code Ref";
        Observer.Observe('W_FBRW_NewSet', S);
        Observer.Expect('W_FBRW_NewSet', 'set=dnew(0;;A;) | dr(;0;) |  det=typed ref=0 closed= n=0');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_ContentChain_SetValue_StoresBlankLink()
    // CLAIM: SetValue on a linked Content part whose Provider is empty stores a row with the blank link value.
    var
        P: TestPage "OBJ PLP Host ContentRW";
        D: Record "OBJ PLP Detail";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
        P.Detail.Info.SetValue('typed'); S += 'set=' + Lg.Dump() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value();
        P.Close(); D.SetRange(Info, 'typed'); S += ' closed=' + Lg.Dump() + ' n=' + Format(D.Count()); if D.FindFirst() then S += ' stored=' + Format(D."Entry No.") + ',' + Format(D."Line Ref") + ',' + D."Code Ref";
        Observer.Observe('W_ContentRW_Set', S);
        Observer.Expect('W_ContentRW_Set', 'set= det=typed ref=0 closed= n=1 stored=0,0,');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_Empty_ContentChain_NewSetValue_StoresBlankLink()
    // CLAIM: New then SetValue on a linked Content part whose Provider is empty stores a row with the blank link value.
    var
        P: TestPage "OBJ PLP Host ContentRW";
        D: Record "OBJ PLP Detail";
        Lg: Codeunit "OBJ PLP Log";
        S: Text;
        Observer: Codeunit "Probe Observer";
    begin
        Seed(true, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
        P.Detail.New(); P.Detail.Info.SetValue('typed'); S += 'set=' + Lg.Dump() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value();
        P.Close(); D.SetRange(Info, 'typed'); S += ' closed=' + Lg.Dump() + ' n=' + Format(D.Count()); if D.FindFirst() then S += ' stored=' + Format(D."Entry No.") + ',' + Format(D."Line Ref") + ',' + D."Code Ref";
        Observer.Observe('W_ContentRW_NewSet', S);
        Observer.Expect('W_ContentRW_NewSet', 'set=dnew(0;;A;) | dr(;0;) |  det=typed ref=0 closed= n=1 stored=0,0,');
        Observer.Verify();
    end;

     local procedure Seed(Zero: Boolean; BlankLine: Boolean)
     var H: Record "OBJ PLP Head"; L: Record "OBJ PLP Line"; D: Record "OBJ PLP Detail"; Lg: Codeunit "OBJ PLP Log";
     begin
      H.DeleteAll(); L.DeleteAll(); D.DeleteAll();
      H."No." := 'H1'; H.Insert(); H."No." := 'H2'; H.Insert();
      L."Doc No." := 'H1'; L."Line No." := 10; L."Line Code" := 'C10'; L.Insert();
      if BlankLine then begin L."Doc No." := ''; L."Line No." := 5; L."Line Code" := 'C5'; L.Insert(); end;
      D."Entry No." := 1; D."Line Ref" := 10; D."Code Ref" := 'C10'; D.Info := 'ten'; D.Insert();
      if Zero then begin D."Entry No." := 2; D."Line Ref" := 0; D."Code Ref" := ''; D.Info := 'zero'; D.Insert(); end;
      Lg.Reset();
     end;
}
