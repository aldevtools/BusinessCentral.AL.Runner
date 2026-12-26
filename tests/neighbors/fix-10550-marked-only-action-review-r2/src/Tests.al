codeunit 50301 "SV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SV Log";
        Seen: Text;

    local procedure Init()
    var
        R: Record "SV Row";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 7 do begin
            R.No := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Finish()
    var
        R: Record "SV Row";
        T: Text;
    begin
        if R.FindSet() then
            repeat
                T += R.Txt + ',';
            until R.Next() = 0;
        Error('%1 db=%2', Log.Get(), T);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "SV List")
    begin
        Seen := P.No.Value() + '.' + P.Txt.Value();
    end;

    local procedure Read(var P: TestPage "SV List"; Tag: Text)
    begin
        if TryRead(P) then
            Log.Add(Tag + '=' + Seen)
        else
            Log.Add(Tag + '!' + GetLastErrorCode() + ':' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryMove(var P: TestPage "SV List"; Op: Text)
    begin
        case Op of
            'first':
                Log.Add('F' + Format(P.First(), 0, 2));
            'next':
                Log.Add('N' + Format(P.Next(), 0, 2));
            'close':
                P.Close();
        end;
    end;

    local procedure Move(var P: TestPage "SV List"; Op: Text)
    begin
        if not TryMove(P, Op) then
            Log.Add(Op + '!' + GetLastErrorCode() + ':' + GetLastErrorText());
    end;

    local procedure After(var P: TestPage "SV List")
    begin
        Log.Add('|');
        Read(P, 'r');
        Move(P, 'next');
        Read(P, 'n');
        Move(P, 'first');
        Read(P, 'f');
        Move(P, 'next');
        Read(P, 'n2');
        Move(P, 'close');
    end;

    [Test]
    procedure T_On_S_C_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_S_C_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_UpdMovedThenTurnOn()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_UpdMovedThenTurnOn.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_SaveThenTurnOn()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_SaveThenTurnOn.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_S_C_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_S_C_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_S_U_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_S_U_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_S_U_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_S_U_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_L_C_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_L_C_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_L_C_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_L_C_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_L_U_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_L_U_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_L_U_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_L_U_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_G_C_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_G_C_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_G_C_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_G_C_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_G_U_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_G_U_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_On_G_U_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        Log.Add('go');
        P.A_On_G_U_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_S_C_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_S_C_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_S_C_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_S_C_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_S_U_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_S_U_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_S_U_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_S_U_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_L_C_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_L_C_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_L_C_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_L_C_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_L_U_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_L_U_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_L_U_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_L_U_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_G_C_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_G_C_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_G_C_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_G_C_UpdT.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_G_U_Save()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_G_U_Save.Invoke();
        After(P);
        Finish();
    end;

    [Test]
    procedure T_Off_G_U_UpdT()
    var
        P: TestPage "SV List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Turn.Invoke();
        Log.Add('go');
        P.A_Off_G_U_UpdT.Invoke();
        After(P);
        Finish();
    end;
}
