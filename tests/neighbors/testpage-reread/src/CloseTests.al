// What BC 28.5 showed when a page with a part loses its row: the close event, then a read, an own action and a close.
codeunit 86650 "RP Parts Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        State: Codeunit "RP State";

    local procedure Init(Faults: Text)
    var
        Row: Record "RP Row";
        Line: Record "RP Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Row."No." := 'X';
        Row.Kind := 'A';
        Row.Insert();
        Line."No." := 'X';
        Line."Line No." := 1;
        Line.Insert();
        Row."No." := 'Y';
        Row.Insert();
        Line."No." := 'Y';
        Line.Insert();
        Commit();
        State.Setup(Faults);
    end;

    local procedure Before(Path: Text)
    var
        Row: Record "RP Row";
    begin
        case Path of
            'viewdel':
                begin
                    Row.Get('X');
                    Row.Delete();
                end;
            'viewout':
                begin
                    Row.Get('X');
                    Row.Kind := 'B';
                    Row.Modify();
                end;
        end;
        Commit();
        State.Take();
    end;

    local procedure Res(): Text
    var
        T: Text;
    begin
        T := GetLastErrorText();
        if T <> 'ok' then
            T := T + ' [' + GetLastErrorCode() + ']';
        exit(T + ' {' + State.Take() + '}');
    end;

    local procedure Host(Path: Text; Faults: Text; Want: Text)
    var
        P: TestPage "RP Host";
        W: TestPage "RP Writer";
        T: Text;
        V: Text;
    begin
        Init(Faults);
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Before(Path);
        asserterror begin
            case Path of
                'viewdel', 'viewout':
                    P.View().Invoke();
                'close':
                    P.Close();
                else
                    W.Del.Invoke();
            end;
            Error('ok');
        end;
        T := 'e=' + Res();
        asserterror begin
            V := P."No.".Value();
            Error('ok:%1', V);
        end;
        T += ' r=' + Res();
        asserterror begin
            P.Own.Invoke();
            Error('ok');
        end;
        T += ' a=' + Res();
        State.ClearFaults();
        asserterror begin
            P.Close();
            Error('ok');
        end;
        T += ' c=' + Res();
        if T <> Want then
            Error('got:%1', T);
    end;

    local procedure Gone(): Text
    begin
        exit(' r=The TestPage is not open. [TestPageNotOpened] {} a=The TestPage is not open. [TestPageNotOpened] {} c=The TestPage is not open. [TestPageNotOpened] {}');
    end;

    local procedure StaysOpen(): Text
    begin
        exit(' r=ok: [Dialog] {} a=ok {GX own GY GY CY} c=ok {Qa:None Qas:Y Qh:OK Za Zas Zh Zhs}');
    end;

    [Test]
    procedure Host_Close_Yes()
    begin
        Host('close', '', 'e=ok {Qa:None Qas:X Qh:OK Za Zas Zh Zhs}' + Gone());
    end;

    [Test]
    procedure Host_Del_Yes()
    begin
        Host('del', '', 'e=ok {Qa:None Qas:X Qh:OK Za Zas Zh Zhs}' + Gone());
    end;

    [Test]
    procedure Host_ViewOut_Yes()
    begin
        Host('viewout', '', 'e=Server page is not open. [NSFormNotOpened] {Qa:None Qas:X Qh:OK Za Zas Zh Zhs}' + Gone());
    end;

    [Test]
    procedure Host_Del_PartNo()
    begin
        Host('del', 'Qa=no;', 'e=ok {Qa:None Qas:X}' + StaysOpen());
    end;

    [Test]
    procedure Host_Del_PartQErr()
    begin
        Host('del', 'Qa=err;', 'e=Unhandled UI: Message Qa raised [MissingUIHandler] {Qa:None}' + Gone());
    end;

    [Test]
    procedure Host_ViewDel_PartQErr()
    begin
        Host('viewdel', 'Qa=err;', 'e=ok {Qa:None}' + Gone());
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Host_Del_PartQErr_Msg()
    begin
        Host('del', 'Qa=err;', 'e=ok {Qa:None M(Qa raised)}' + StaysOpen());
    end;

    [Test]
    procedure Host_Del_PartZErr()
    begin
        Host('del', 'Za=err;',
            'e=One or more errors occurred while closing the page.\\Za raised [TestWrapped] {Qa:None Qas:X Qh:OK Za Zh Zhs}' + Gone());
    end;

    [Test]
    procedure Host_ViewOut_PartZErr()
    begin
        Host('viewout', 'Za=err;', 'e=Server page is not open. [NSFormNotOpened] {Qa:None Qas:X Qh:OK Za Zh Zhs}' + Gone());
    end;

    [Test]
    procedure Host_Del_PageQErr()
    begin
        Host('del', 'Qh=err;', 'e=Unhandled UI: Message Qh raised [MissingUIHandler] {Qa:None Qas:X Qh:OK}' + Gone());
    end;

    [MessageHandler]
    procedure Msg(M: Text[1024])
    begin
        State.Add('M(' + M + ')');
    end;
}
