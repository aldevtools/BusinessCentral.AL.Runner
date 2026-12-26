codeunit 50303 "SVM Tests P"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SVM Log";
        Seen: Text;

    local procedure Init(Kind: Text)
    var
        R: Record "SVM Row";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 7 do begin
            R.No := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        Commit();
        Log.Reset(Kind);
    end;

    local procedure Finish()
    var
        R: Record "SVM Row";
        T: Text;
    begin
        if R.FindSet() then
            repeat
                T += R.Txt + ',';
            until R.Next() = 0;
        Error('%1 db=%2', Log.Get(), T);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "SVM List")
    begin
        Seen := P.No.Value() + '.' + P.Txt.Value();
    end;

    local procedure Read(var P: TestPage "SVM List"; Tag: Text)
    begin
        if TryRead(P) then
            Log.Add(Tag + '=' + Seen)
        else
            Log.Add(Tag + '!' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryMove(var P: TestPage "SVM List"; Op: Text)
    var
        R: Record "SVM Row";
    begin
        case Op of
            'first':
                Log.Add('F' + Format(P.First(), 0, 2));
            'next':
                Log.Add('N' + Format(P.Next(), 0, 2));
            'goto':
                begin
                    R.Get(6);
                    Log.Add('G' + Format(P.GoToRecord(R), 0, 2));
                end;
            'filter':
                P.Filter.SetFilter(No, '1..5');
            'look':
                P.Look.Invoke();
            'close':
                P.Close();
        end;
    end;

    local procedure Move(var P: TestPage "SVM List"; Op: Text)
    begin
        if not TryMove(P, Op) then
            Log.Add(Op + '!' + GetLastErrorText());
    end;

    local procedure Start(var P: TestPage "SVM List"; Kind: Text)
    begin
        Init(Kind);
        P.OpenEdit();
        if Kind = 'V' then begin
            P.Turn.Invoke();
            P.First();
            P.Next();
        end else begin
            P.First();
            P.Next();
            P.Next();
            P.Next();
        end;
        Read(P, 's');
        Log.Add('go');
    end;

    local procedure After(var P: TestPage "SVM List"; Later: Text)
    begin
        Log.Add('|');
        case Later of
            'Nx':
                begin
                    Read(P, 'r');
                    Move(P, 'next');
                    Read(P, 'n');
                    Move(P, 'first');
                    Read(P, 'f');
                    Move(P, 'next');
                    Read(P, 'n2');
                end;
            'Go':
                begin
                    Move(P, 'goto');
                    Read(P, 'g');
                    Move(P, 'next');
                    Read(P, 'n');
                end;
            'Fl':
                begin
                    Move(P, 'filter');
                    Read(P, 'r');
                    Move(P, 'first');
                    Read(P, 'f');
                    Move(P, 'next');
                    Read(P, 'n');
                end;
            'Ac':
                begin
                    Move(P, 'look');
                    Read(P, 'r');
                    Move(P, 'next');
                    Read(P, 'n');
                end;
        end;
        Move(P, 'close');
    end;

    [Test]
    procedure P_SR_None_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_None.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_SR_None_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_None.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_SR_None_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_None.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_SR_None_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_None.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_SR_Asg_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Asg.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_SR_Asg_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Asg.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_SR_Asg_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Asg.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_SR_Asg_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Asg.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_SR_Mod_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Mod.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_SR_Mod_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Mod.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_SR_Mod_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Mod.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_SR_Mod_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Mod.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_SR_All_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_All.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_SR_All_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_All.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_SR_All_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_All.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_SR_All_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_All.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_SR_Del_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Del.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_SR_Del_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Del.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_SR_Del_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Del.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_SR_Del_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.SR_Del.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UT_None_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_None.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UT_None_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_None.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UT_None_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_None.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UT_None_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_None.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UT_Asg_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Asg.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UT_Asg_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Asg.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UT_Asg_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Asg.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UT_Asg_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Asg.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UT_Mod_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Mod.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UT_Mod_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Mod.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UT_Mod_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Mod.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UT_Mod_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Mod.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UT_All_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_All.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UT_All_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_All.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UT_All_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_All.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UT_All_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_All.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UT_Del_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Del.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UT_Del_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Del.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UT_Del_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Del.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UT_Del_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UT_Del.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UF_None_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_None.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UF_None_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_None.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UF_None_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_None.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UF_None_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_None.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UF_Asg_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Asg.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UF_Asg_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Asg.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UF_Asg_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Asg.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UF_Asg_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Asg.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UF_Mod_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Mod.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UF_Mod_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Mod.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UF_Mod_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Mod.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UF_Mod_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Mod.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UF_All_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_All.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UF_All_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_All.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UF_All_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_All.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UF_All_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_All.Invoke();
        After(P, 'Ac');
        Finish();
    end;

    [Test]
    procedure P_UF_Del_Nx()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Del.Invoke();
        After(P, 'Nx');
        Finish();
    end;

    [Test]
    procedure P_UF_Del_Go()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Del.Invoke();
        After(P, 'Go');
        Finish();
    end;

    [Test]
    procedure P_UF_Del_Fl()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Del.Invoke();
        After(P, 'Fl');
        Finish();
    end;

    [Test]
    procedure P_UF_Del_Ac()
    var
        P: TestPage "SVM List";
    begin
        Start(P, 'P');
        P.UF_Del.Invoke();
        After(P, 'Ac');
        Finish();
    end;
}
