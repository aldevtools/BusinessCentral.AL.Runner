codeunit 62990 "R4 C Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_S_2()
    var
        Row: Record "R4 C Find Row";
        Pg: Page "R4 C Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 C Find", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_Z1_2()
    var
        Row: Record "R4 C Find Row";
        Pg: Page "R4 C Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Find(var P: TestPage "R4 C Find")
    var
        Other: Record "R4 C Find Row";
        B: Boolean;
    begin
        if TryEnabled_Find(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Find(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Find(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Find(var P: TestPage "R4 C Find"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Find(var P: TestPage "R4 C Find"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Find(var P: TestPage "R4 C Find")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Plain(var P: TestPage "R4 C Plain")
    var
        Other: Record "R4 C Plain Row";
        B: Boolean;
    begin
        if TryEnabled_Plain(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Plain(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Plain(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Plain(var P: TestPage "R4 C Plain"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Plain(var P: TestPage "R4 C Plain"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Plain(var P: TestPage "R4 C Plain")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Sup(var P: TestPage "R4 C Sup")
    var
        Other: Record "R4 C Sup Row";
        B: Boolean;
    begin
        if TryEnabled_Sup(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Sup(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Sup(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Sup(var P: TestPage "R4 C Sup"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Sup(var P: TestPage "R4 C Sup"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Sup(var P: TestPage "R4 C Sup")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_GDel(var P: TestPage "R4 C G")
    var
        Other: Record "R4 C G Row";
        B: Boolean;
    begin
        Other.Get('A');
        Other.Delete();
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewFlt(var P: TestPage "R4 C G")
    var
        Other: Record "R4 C G Row";
        B: Boolean;
    begin
        P.New();
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewMove(var P: TestPage "R4 C G")
    var
        Other: Record "R4 C G Row";
        B: Boolean;
    begin
        P.New();
        if P.First() then;
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_G(var P: TestPage "R4 C G"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_G(var P: TestPage "R4 C G"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_G(var P: TestPage "R4 C G")
    begin
        P.OK().Invoke();
    end;
}

codeunit 62991 "R4 D Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_S_2()
    var
        Row: Record "R4 D Find Row";
        Pg: Page "R4 D Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 D Find", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_Z1_2()
    var
        Row: Record "R4 D Find Row";
        Pg: Page "R4 D Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Find(var P: TestPage "R4 D Find")
    var
        Other: Record "R4 D Find Row";
        B: Boolean;
    begin
        if TryEnabled_Find(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Find(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Find(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Find(var P: TestPage "R4 D Find"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Find(var P: TestPage "R4 D Find"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Find(var P: TestPage "R4 D Find")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Plain(var P: TestPage "R4 D Plain")
    var
        Other: Record "R4 D Plain Row";
        B: Boolean;
    begin
        if TryEnabled_Plain(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Plain(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Plain(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Plain(var P: TestPage "R4 D Plain"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Plain(var P: TestPage "R4 D Plain"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Plain(var P: TestPage "R4 D Plain")
    begin
        P.OK().Invoke();
    end;
}

codeunit 62992 "R4 L Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_S_2()
    var
        Row: Record "R4 L Find Row";
        Pg: Page "R4 L Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 L Find", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_Z1_2()
    var
        Row: Record "R4 L Find Row";
        Pg: Page "R4 L Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Find(var P: TestPage "R4 L Find")
    var
        Other: Record "R4 L Find Row";
        B: Boolean;
    begin
        if TryEnabled_Find(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Find(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Find(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Find(var P: TestPage "R4 L Find"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Find(var P: TestPage "R4 L Find"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Find(var P: TestPage "R4 L Find")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Plain(var P: TestPage "R4 L Plain")
    var
        Other: Record "R4 L Plain Row";
        B: Boolean;
    begin
        if TryEnabled_Plain(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Plain(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Plain(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Plain(var P: TestPage "R4 L Plain"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Plain(var P: TestPage "R4 L Plain"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Plain(var P: TestPage "R4 L Plain")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Sup(var P: TestPage "R4 L Sup")
    var
        Other: Record "R4 L Sup Row";
        B: Boolean;
    begin
        if TryEnabled_Sup(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Sup(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Sup(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Sup(var P: TestPage "R4 L Sup"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Sup(var P: TestPage "R4 L Sup"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Sup(var P: TestPage "R4 L Sup")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_GDel(var P: TestPage "R4 L G")
    var
        Other: Record "R4 L G Row";
        B: Boolean;
    begin
        Other.Get('A');
        Other.Delete();
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewFlt(var P: TestPage "R4 L G")
    var
        Other: Record "R4 L G Row";
        B: Boolean;
    begin
        P.New();
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewMove(var P: TestPage "R4 L G")
    var
        Other: Record "R4 L G Row";
        B: Boolean;
    begin
        P.New();
        if P.First() then;
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_G(var P: TestPage "R4 L G"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_G(var P: TestPage "R4 L G"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_G(var P: TestPage "R4 L G")
    begin
        P.OK().Invoke();
    end;
}

codeunit 62993 "R4 N Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_S_2()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 N Find", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_Z1_2()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Find(var P: TestPage "R4 N Find")
    var
        Other: Record "R4 N Find Row";
        B: Boolean;
    begin
        if TryEnabled_Find(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Find(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Find(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Find(var P: TestPage "R4 N Find"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Find(var P: TestPage "R4 N Find"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Find(var P: TestPage "R4 N Find")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Plain(var P: TestPage "R4 N Plain")
    var
        Other: Record "R4 N Plain Row";
        B: Boolean;
    begin
        if TryEnabled_Plain(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Plain(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Plain(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Plain(var P: TestPage "R4 N Plain"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Plain(var P: TestPage "R4 N Plain"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Plain(var P: TestPage "R4 N Plain")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Sup(var P: TestPage "R4 N Sup")
    var
        Other: Record "R4 N Sup Row";
        B: Boolean;
    begin
        if TryEnabled_Sup(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Sup(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Sup(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Sup(var P: TestPage "R4 N Sup"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Sup(var P: TestPage "R4 N Sup"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Sup(var P: TestPage "R4 N Sup")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_GDel(var P: TestPage "R4 N G")
    var
        Other: Record "R4 N G Row";
        B: Boolean;
    begin
        Other.Get('A');
        Other.Delete();
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewFlt(var P: TestPage "R4 N G")
    var
        Other: Record "R4 N G Row";
        B: Boolean;
    begin
        P.New();
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewMove(var P: TestPage "R4 N G")
    var
        Other: Record "R4 N G Row";
        B: Boolean;
    begin
        P.New();
        if P.First() then;
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_G(var P: TestPage "R4 N G"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_G(var P: TestPage "R4 N G"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_G(var P: TestPage "R4 N G")
    begin
        P.OK().Invoke();
    end;
}

codeunit 62994 "R4 P Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_S_2()
    var
        Row: Record "R4 P Find Row";
        Pg: Page "R4 P Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 P Find", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_Z1_2()
    var
        Row: Record "R4 P Find Row";
        Pg: Page "R4 P Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Find(var P: TestPage "R4 P Find")
    var
        Other: Record "R4 P Find Row";
        B: Boolean;
    begin
        if TryEnabled_Find(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Find(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Find(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Find(var P: TestPage "R4 P Find"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Find(var P: TestPage "R4 P Find"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Find(var P: TestPage "R4 P Find")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Plain(var P: TestPage "R4 P Plain")
    var
        Other: Record "R4 P Plain Row";
        B: Boolean;
    begin
        if TryEnabled_Plain(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Plain(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Plain(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Plain(var P: TestPage "R4 P Plain"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Plain(var P: TestPage "R4 P Plain"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Plain(var P: TestPage "R4 P Plain")
    begin
        P.OK().Invoke();
    end;
}

codeunit 62995 "R4 W Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_S_2()
    var
        Row: Record "R4 W Find Row";
        Pg: Page "R4 W Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 W Find", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_Z1_2()
    var
        Row: Record "R4 W Find Row";
        Pg: Page "R4 W Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Find(var P: TestPage "R4 W Find")
    var
        Other: Record "R4 W Find Row";
        B: Boolean;
    begin
        if TryEnabled_Find(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Find(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Find(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Find(var P: TestPage "R4 W Find"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Find(var P: TestPage "R4 W Find"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Find(var P: TestPage "R4 W Find")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Plain(var P: TestPage "R4 W Plain")
    var
        Other: Record "R4 W Plain Row";
        B: Boolean;
    begin
        if TryEnabled_Plain(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Plain(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Plain(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Plain(var P: TestPage "R4 W Plain"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Plain(var P: TestPage "R4 W Plain"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Plain(var P: TestPage "R4 W Plain")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Sup(var P: TestPage "R4 W Sup")
    var
        Other: Record "R4 W Sup Row";
        B: Boolean;
    begin
        if TryEnabled_Sup(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Sup(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Sup(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Sup(var P: TestPage "R4 W Sup"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Sup(var P: TestPage "R4 W Sup"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Sup(var P: TestPage "R4 W Sup")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_GDel(var P: TestPage "R4 W G")
    var
        Other: Record "R4 W G Row";
        B: Boolean;
    begin
        Other.Get('A');
        Other.Delete();
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewFlt(var P: TestPage "R4 W G")
    var
        Other: Record "R4 W G Row";
        B: Boolean;
    begin
        P.New();
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewMove(var P: TestPage "R4 W G")
    var
        Other: Record "R4 W G Row";
        B: Boolean;
    begin
        P.New();
        if P.First() then;
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_G(var P: TestPage "R4 W G"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_G(var P: TestPage "R4 W G"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_G(var P: TestPage "R4 W G")
    begin
        P.OK().Invoke();
    end;
}

codeunit 62996 "R5 N Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_FindNoRep')]
    procedure FindNoRep_S_2()
    var
        Row: Record "R5 N FindNoRep Row";
        Pg: Page "R5 N FindNoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 N FindNoRep", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_FindNoRep')]
    procedure FindNoRep_Z1_2()
    var
        Row: Record "R5 N FindNoRep Row";
        Pg: Page "R5 N FindNoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Rep(var P: TestPage "R5 N Rep")
    var
        Other: Record "R5 N Rep Row";
        B: Boolean;
    begin
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_RepFilt(var P: TestPage "R5 N Rep")
    var
        Other: Record "R5 N Rep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Rep(var P: TestPage "R5 N Rep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Rep(var P: TestPage "R5 N Rep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Rep(var P: TestPage "R5 N Rep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoRep(var P: TestPage "R5 N NoRep")
    var
        Other: Record "R5 N NoRep Row";
        B: Boolean;
    begin
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_NoRepFilt(var P: TestPage "R5 N NoRep")
    var
        Other: Record "R5 N NoRep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoRep(var P: TestPage "R5 N NoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoRep(var P: TestPage "R5 N NoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoRep(var P: TestPage "R5 N NoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Mix(var P: TestPage "R5 N Mix")
    var
        Other: Record "R5 N Mix Row";
        B: Boolean;
    begin
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_MixFilt(var P: TestPage "R5 N Mix")
    var
        Other: Record "R5 N Mix Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Mix(var P: TestPage "R5 N Mix"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Mix(var P: TestPage "R5 N Mix"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Mix(var P: TestPage "R5 N Mix")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Grp(var P: TestPage "R5 N Grp")
    var
        Other: Record "R5 N Grp Row";
        B: Boolean;
    begin
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GrpFilt(var P: TestPage "R5 N Grp")
    var
        Other: Record "R5 N Grp Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Grp(var P: TestPage "R5 N Grp"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Grp(var P: TestPage "R5 N Grp"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Grp(var P: TestPage "R5 N Grp")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_FindNoRep(var P: TestPage "R5 N FindNoRep")
    var
        Other: Record "R5 N FindNoRep Row";
        B: Boolean;
    begin
        if TryEnabled_FindNoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_FindNoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_FindNoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_FindNoRep(var P: TestPage "R5 N FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_FindNoRep(var P: TestPage "R5 N FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_FindNoRep(var P: TestPage "R5 N FindNoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoIns(var P: TestPage "R5 N NoIns")
    var
        Other: Record "R5 N NoIns Row";
        B: Boolean;
    begin
        if TryEnabled_NoIns(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoIns(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoIns(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoIns(var P: TestPage "R5 N NoIns"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoIns(var P: TestPage "R5 N NoIns"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoIns(var P: TestPage "R5 N NoIns")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoEd(var P: TestPage "R5 N NoEd")
    var
        Other: Record "R5 N NoEd Row";
        B: Boolean;
    begin
        if TryEnabled_NoEd(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoEd(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoEd(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoEd(var P: TestPage "R5 N NoEd"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoEd(var P: TestPage "R5 N NoEd"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoEd(var P: TestPage "R5 N NoEd")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoMod(var P: TestPage "R5 N NoMod")
    var
        Other: Record "R5 N NoMod Row";
        B: Boolean;
    begin
        if TryEnabled_NoMod(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoMod(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoMod(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoMod(var P: TestPage "R5 N NoMod"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoMod(var P: TestPage "R5 N NoMod"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoMod(var P: TestPage "R5 N NoMod")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_MdGFil(var P: TestPage "R5 N Md")
    var
        Other: Record "R5 N Md Row";
        B: Boolean;
    begin
        P.Filter.SetFilter(Name, 'z');
        if TryEnabled_Md(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Md(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Md(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_MdGMod(var P: TestPage "R5 N Md")
    var
        Other: Record "R5 N Md Row";
        B: Boolean;
    begin
        Other.Get('A');
        Other.Name := 'z';
        Other.Modify();
        if TryEnabled_Md(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Md(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Md(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Md(var P: TestPage "R5 N Md"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Md(var P: TestPage "R5 N Md"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Md(var P: TestPage "R5 N Md")
    begin
        P.OK().Invoke();
    end;
}

codeunit 62997 "R5 P Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_FindNoRep')]
    procedure FindNoRep_S_2()
    var
        Row: Record "R5 P FindNoRep Row";
        Pg: Page "R5 P FindNoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 P FindNoRep", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_FindNoRep')]
    procedure FindNoRep_Z1_2()
    var
        Row: Record "R5 P FindNoRep Row";
        Pg: Page "R5 P FindNoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Rep(var P: TestPage "R5 P Rep")
    var
        Other: Record "R5 P Rep Row";
        B: Boolean;
    begin
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_RepFilt(var P: TestPage "R5 P Rep")
    var
        Other: Record "R5 P Rep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Rep(var P: TestPage "R5 P Rep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Rep(var P: TestPage "R5 P Rep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Rep(var P: TestPage "R5 P Rep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoRep(var P: TestPage "R5 P NoRep")
    var
        Other: Record "R5 P NoRep Row";
        B: Boolean;
    begin
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_NoRepFilt(var P: TestPage "R5 P NoRep")
    var
        Other: Record "R5 P NoRep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoRep(var P: TestPage "R5 P NoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoRep(var P: TestPage "R5 P NoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoRep(var P: TestPage "R5 P NoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Mix(var P: TestPage "R5 P Mix")
    var
        Other: Record "R5 P Mix Row";
        B: Boolean;
    begin
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_MixFilt(var P: TestPage "R5 P Mix")
    var
        Other: Record "R5 P Mix Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Mix(var P: TestPage "R5 P Mix"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Mix(var P: TestPage "R5 P Mix"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Mix(var P: TestPage "R5 P Mix")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Grp(var P: TestPage "R5 P Grp")
    var
        Other: Record "R5 P Grp Row";
        B: Boolean;
    begin
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GrpFilt(var P: TestPage "R5 P Grp")
    var
        Other: Record "R5 P Grp Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Grp(var P: TestPage "R5 P Grp"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Grp(var P: TestPage "R5 P Grp"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Grp(var P: TestPage "R5 P Grp")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_FindNoRep(var P: TestPage "R5 P FindNoRep")
    var
        Other: Record "R5 P FindNoRep Row";
        B: Boolean;
    begin
        if TryEnabled_FindNoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_FindNoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_FindNoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_FindNoRep(var P: TestPage "R5 P FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_FindNoRep(var P: TestPage "R5 P FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_FindNoRep(var P: TestPage "R5 P FindNoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoIns(var P: TestPage "R5 P NoIns")
    var
        Other: Record "R5 P NoIns Row";
        B: Boolean;
    begin
        if TryEnabled_NoIns(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoIns(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoIns(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoIns(var P: TestPage "R5 P NoIns"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoIns(var P: TestPage "R5 P NoIns"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoIns(var P: TestPage "R5 P NoIns")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoEd(var P: TestPage "R5 P NoEd")
    var
        Other: Record "R5 P NoEd Row";
        B: Boolean;
    begin
        if TryEnabled_NoEd(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoEd(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoEd(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoEd(var P: TestPage "R5 P NoEd"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoEd(var P: TestPage "R5 P NoEd"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoEd(var P: TestPage "R5 P NoEd")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoMod(var P: TestPage "R5 P NoMod")
    var
        Other: Record "R5 P NoMod Row";
        B: Boolean;
    begin
        if TryEnabled_NoMod(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoMod(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoMod(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoMod(var P: TestPage "R5 P NoMod"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoMod(var P: TestPage "R5 P NoMod"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoMod(var P: TestPage "R5 P NoMod")
    begin
        P.OK().Invoke();
    end;
}

codeunit 62998 "R5 W Tests Refused"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_FindNoRep')]
    procedure FindNoRep_S_2()
    var
        Row: Record "R5 W FindNoRep Row";
        Pg: Page "R5 W FindNoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 W FindNoRep", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_FindNoRep')]
    procedure FindNoRep_Z1_2()
    var
        Row: Record "R5 W FindNoRep Row";
        Pg: Page "R5 W FindNoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Rep(var P: TestPage "R5 W Rep")
    var
        Other: Record "R5 W Rep Row";
        B: Boolean;
    begin
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_RepFilt(var P: TestPage "R5 W Rep")
    var
        Other: Record "R5 W Rep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Rep(var P: TestPage "R5 W Rep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Rep(var P: TestPage "R5 W Rep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Rep(var P: TestPage "R5 W Rep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoRep(var P: TestPage "R5 W NoRep")
    var
        Other: Record "R5 W NoRep Row";
        B: Boolean;
    begin
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_NoRepFilt(var P: TestPage "R5 W NoRep")
    var
        Other: Record "R5 W NoRep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoRep(var P: TestPage "R5 W NoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoRep(var P: TestPage "R5 W NoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoRep(var P: TestPage "R5 W NoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Mix(var P: TestPage "R5 W Mix")
    var
        Other: Record "R5 W Mix Row";
        B: Boolean;
    begin
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_MixFilt(var P: TestPage "R5 W Mix")
    var
        Other: Record "R5 W Mix Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Mix(var P: TestPage "R5 W Mix"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Mix(var P: TestPage "R5 W Mix"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Mix(var P: TestPage "R5 W Mix")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Grp(var P: TestPage "R5 W Grp")
    var
        Other: Record "R5 W Grp Row";
        B: Boolean;
    begin
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GrpFilt(var P: TestPage "R5 W Grp")
    var
        Other: Record "R5 W Grp Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Grp(var P: TestPage "R5 W Grp"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Grp(var P: TestPage "R5 W Grp"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Grp(var P: TestPage "R5 W Grp")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_FindNoRep(var P: TestPage "R5 W FindNoRep")
    var
        Other: Record "R5 W FindNoRep Row";
        B: Boolean;
    begin
        if TryEnabled_FindNoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_FindNoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_FindNoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_FindNoRep(var P: TestPage "R5 W FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_FindNoRep(var P: TestPage "R5 W FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_FindNoRep(var P: TestPage "R5 W FindNoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoIns(var P: TestPage "R5 W NoIns")
    var
        Other: Record "R5 W NoIns Row";
        B: Boolean;
    begin
        if TryEnabled_NoIns(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoIns(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoIns(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoIns(var P: TestPage "R5 W NoIns"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoIns(var P: TestPage "R5 W NoIns"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoIns(var P: TestPage "R5 W NoIns")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoEd(var P: TestPage "R5 W NoEd")
    var
        Other: Record "R5 W NoEd Row";
        B: Boolean;
    begin
        if TryEnabled_NoEd(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoEd(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoEd(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoEd(var P: TestPage "R5 W NoEd"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoEd(var P: TestPage "R5 W NoEd"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoEd(var P: TestPage "R5 W NoEd")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoMod(var P: TestPage "R5 W NoMod")
    var
        Other: Record "R5 W NoMod Row";
        B: Boolean;
    begin
        if TryEnabled_NoMod(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoMod(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoMod(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoMod(var P: TestPage "R5 W NoMod"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoMod(var P: TestPage "R5 W NoMod"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoMod(var P: TestPage "R5 W NoMod")
    begin
        P.OK().Invoke();
    end;
}
